import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

import 'avatar_store.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;

  ApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

class ApiService {
  static final ApiService instance = ApiService._();
  ApiService._();

  static const _tokenKey = 'gs_sanctum_token';
  static const _baseUrlKey = 'gs_base_url';
  static const _pendingProfileKey = 'gs_pending_profile';
  static const _onboardingSeenKey = 'gs_onboarding_seen';
  static const _envBaseUrl = String.fromEnvironment('API_BASE_URL', defaultValue: '');

  static String get defaultBaseUrl {
    final configured = _envBaseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    if (configured.isNotEmpty) {
      return configured;
    }
    if (kIsWeb) {
      final host = Uri.base.host;
      if (host.isNotEmpty &&
          (host == 'localhost' ||
              host == '127.0.0.1' ||
              host.startsWith('192.168.') ||
              host.startsWith('10.') ||
              RegExp(r'^172\.(1[6-9]|2\d|3[0-1])\.').hasMatch(host))) {
        return '${Uri.base.replace(port: 8000).origin}/api/v1';
      }
      return Uri.base.resolve('/api/v1').toString();
    }
    // Production API fallback (override locally via --dart-define=API_BASE_URL=...).
    return 'https://absensi.allfanajalh.web.id/api/v1';
  }

  final FlutterSecureStorage _storage = const FlutterSecureStorage();
  final http.Client _client = http.Client();
  static const Duration _timeout = Duration(seconds: 20);
  static const Duration _uploadTimeout = Duration(seconds: 45);
  String? _cachedToken;
  String? _cachedBaseUrl;
  bool? _cachedOnboardingSeen;
  Map<String, dynamic>? _cachedPendingProfile;
  String? _inMemoryPendingEmail;
  String? _inMemoryPendingPassword;

  Future<http.Response> _runRequest(Future<http.Response> Function() fn, Duration timeout) async {
    try {
      return await fn().timeout(timeout);
    } on TimeoutException {
      throw ApiException('Koneksi ke server lambat (timeout). Periksa jaringan Anda lalu coba lagi.');
    } on http.ClientException {
      throw ApiException('Tidak dapat terhubung ke server. Periksa koneksi internet Anda.');
    }
  }

  Future<http.Response> _get(Uri uri, {Map<String, String>? headers}) =>
      _runRequest(() => _client.get(uri, headers: headers), _timeout);

  Future<http.Response> _post(Uri uri, {Map<String, String>? headers, Object? body}) =>
      _runRequest(() => _client.post(uri, headers: headers, body: body), _timeout);

  Future<http.Response> _delete(Uri uri, {Map<String, String>? headers}) =>
      _runRequest(() => _client.delete(uri, headers: headers), _timeout);

  Future<http.Response> _sendMultipart(http.MultipartRequest req) async {
    try {
      final streamed = await _client.send(req).timeout(_uploadTimeout);
      return await http.Response.fromStream(streamed).timeout(_uploadTimeout);
    } on TimeoutException {
      throw ApiException('Upload ke server melebihi batas waktu. Pastikan jaringan stabil sebelum mencoba lagi.');
    } on http.ClientException {
      throw ApiException('Koneksi terputus saat mengunggah data. Periksa jaringan Anda.');
    }
  }

  static String newIdempotencyKey() {
    final rng = Random.secure();
    final randHex = List.generate(8, (_) => rng.nextInt(16).toRadixString(16)).join();
    return '${DateTime.now().microsecondsSinceEpoch}-$randHex';
  }

  /// Defensive JSON helpers preventing runtime type-cast crashes (e.g. PHP `[]` vs `{}` or numeric strings).
  static Map<String, dynamic>? asMap(dynamic v) {
    if (v is Map<String, dynamic>) return v;
    if (v is Map) return Map<String, dynamic>.from(v);
    return null;
  }

  static List<dynamic> asList(dynamic v) => v is List<dynamic> ? v : const [];

  static int asInt(dynamic v, [int fallback = 0]) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    if (v is String) {
      final parsed = num.tryParse(v.trim());
      if (parsed != null) return parsed.toInt();
    }
    return fallback;
  }

  static double? asDouble(dynamic v) {
    if (v is double) return v;
    if (v is num) return v.toDouble();
    if (v is String) return double.tryParse(v.trim());
    return null;
  }

  Future<String?> _safeRead(String key) async {
    try {
      return await _storage.read(key: key);
    } catch (_) {
      return null;
    }
  }

  Future<void> _safeWrite(String key, String value) async {
    try {
      await _storage.write(key: key, value: value);
    } catch (_) {}
  }

  Future<void> _safeDelete(String key) async {
    try {
      await _storage.delete(key: key);
    } catch (_) {}
  }

  Future<bool> hasSeenOnboarding() async {
    if (_cachedOnboardingSeen != null) return _cachedOnboardingSeen!;
    final v = await _safeRead(_onboardingSeenKey);
    _cachedOnboardingSeen = v == '1';
    return _cachedOnboardingSeen!;
  }

  Future<void> markOnboardingSeen() async {
    _cachedOnboardingSeen = true;
    await _safeWrite(_onboardingSeenKey, '1');
  }

  Future<String> getBaseUrl() async {
    if (_cachedBaseUrl != null) return _cachedBaseUrl!;
    final configured = _envBaseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    if (configured.isNotEmpty) {
      _cachedBaseUrl = configured;
      return _cachedBaseUrl!;
    }
    final saved = await _safeRead(_baseUrlKey);
    if (kIsWeb && saved != null) {
      final currentHost = Uri.base.host;
      const loopback = {'127.0.0.1', 'localhost', '::1'};
      if (!loopback.contains(currentHost) && loopback.contains(Uri.tryParse(saved)?.host)) {
        _cachedBaseUrl = defaultBaseUrl;
        return _cachedBaseUrl!;
      }
    }
    _cachedBaseUrl = (saved != null && saved.isNotEmpty) ? saved : defaultBaseUrl;
    return _cachedBaseUrl!;
  }

  Future<void> setBaseUrl(String url) async {
    final cleaned = url.trim().replaceAll(RegExp(r'/+$'), '');
    _cachedBaseUrl = cleaned;
    await _safeWrite(_baseUrlKey, cleaned);
  }

  /// Normalizes backend media URLs so local dev `localhost`/`127.0.0.1` URLs
  /// resolve against the active API host (e.g. `192.168.x.x:8000` or prod domain).
  String resolveMediaUrl(String rawUrl) {
    final trimmed = rawUrl.trim();
    if (trimmed.isEmpty) return trimmed;
    final activeBase = _cachedBaseUrl ?? defaultBaseUrl;
    final baseUri = Uri.tryParse(activeBase);
    if (baseUri == null || baseUri.host.isEmpty) return trimmed;
    final origin = '${baseUri.scheme}://${baseUri.host}${baseUri.hasPort ? ':${baseUri.port}' : ''}';

    if (trimmed.startsWith('/')) {
      return '$origin$trimmed';
    }

    final mediaUri = Uri.tryParse(trimmed);
    if (mediaUri == null || !mediaUri.hasScheme) {
      return '$origin/${trimmed.replaceFirst(RegExp(r'^/+'), '')}';
    }

    final isLocalHost = mediaUri.host == 'localhost' ||
        mediaUri.host == '127.0.0.1' ||
        mediaUri.host == '10.0.2.2';
    if (isLocalHost && baseUri.host != mediaUri.host) {
      return mediaUri.replace(
        scheme: baseUri.scheme,
        host: baseUri.host,
        port: baseUri.hasPort ? baseUri.port : null,
      ).toString();
    }

    return trimmed;
  }

  Future<String?> getToken() async {
    _cachedToken ??= await _safeRead(_tokenKey);
    return _cachedToken;
  }

  Future<void> saveToken(String token) async {
    _cachedToken = token;
    await _safeWrite(_tokenKey, token);
  }

  Future<void> clearToken() async {
    _cachedToken = null;
    await _safeDelete(_tokenKey);
  }

  Future<void> savePendingProfile(
    Map<String, dynamic> profile, {
    String? emailForRecheck,
    String? passwordForRecheck,
  }) async {
    _cachedPendingProfile = Map<String, dynamic>.from(profile);
    if (emailForRecheck != null && passwordForRecheck != null) {
      _inMemoryPendingEmail = emailForRecheck;
      _inMemoryPendingPassword = passwordForRecheck;
    }
    final g = profile['gender']?.toString();
    if (g != null && g.isNotEmpty) {
      await AvatarStore.instance.setGender(g);
    }
    await _safeWrite(_pendingProfileKey, jsonEncode(_cachedPendingProfile));
  }

  Future<Map<String, dynamic>?> getPendingProfile() async {
    if (_cachedPendingProfile != null) return _cachedPendingProfile;
    final raw = await _safeRead(_pendingProfileKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      final map = asMap(decoded);
      if (map != null) {
        _cachedPendingProfile = map;
        return _cachedPendingProfile;
      }
    } catch (_) {}
    return null;
  }

  Future<void> clearPendingProfile() async {
    _cachedPendingProfile = null;
    _inMemoryPendingEmail = null;
    _inMemoryPendingPassword = null;
    await _safeDelete(_pendingProfileKey);
  }

  Future<bool> hasAnySession() async {
    final token = await getToken();
    if (token != null && token.isNotEmpty) return true;
    final pending = await getPendingProfile();
    return pending != null;
  }

  /// Checks whether a pending student account has now been approved by Admin.
  /// Returns true when the account is APPROVED and ready to use all features.
  Future<bool> recheckApproval() async {
    final token = await getToken();
    if (token != null && token.isNotEmpty) {
      try {
        final res = await me();
        final user = asMap(res['user']);
        final student = asMap(user?['student']);
        final status = (student?['status']?.toString() ?? 'APPROVED').toUpperCase();
        if (status == 'APPROVED') {
          await clearPendingProfile();
          return true;
        }
        await savePendingProfile({
          'name': user?['name']?.toString() ?? '',
          'email': user?['email']?.toString() ?? '',
          'school': student?['school']?.toString() ?? '',
          'major': student?['major']?.toString() ?? '',
          'gender': student?['gender']?.toString() ?? '',
          'start_date': student?['start_date']?.toString() ?? '',
          'end_date': student?['end_date']?.toString() ?? '',
          'has_laptop': student?['has_laptop'],
          'is_boarding': student?['is_boarding'],
          'status': status,
        });
        return false;
      } on ApiException catch (e) {
        if (e.statusCode == 403 && e.message.toUpperCase().contains('PENDING')) {
          return false;
        }
        rethrow;
      }
    }

    if (_inMemoryPendingEmail != null && _inMemoryPendingPassword != null) {
      try {
        final data = await login(_inMemoryPendingEmail!, _inMemoryPendingPassword!);
        final user = asMap(data['user']);
        final student = asMap(user?['student']);
        final status = (student?['status']?.toString() ?? 'APPROVED').toUpperCase();
        if (status == 'APPROVED') {
          await clearPendingProfile();
          return true;
        }
        return false;
      } on ApiException catch (e) {
        if (e.statusCode == 403 && e.message.toUpperCase().contains('PENDING')) {
          return false;
        }
        rethrow;
      }
    }

    return false;
  }

  Future<Map<String, String>> _headers({bool auth = true}) async {
    final headers = <String, String>{
      'Accept': 'application/json',
    };
    if (auth) {
      final token = await getToken();
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }
    }
    return headers;
  }

  Map<String, dynamic> _parseResponse(http.Response res) {
    Map<String, dynamic> body = {};
    try {
      final decoded = jsonDecode(res.body);
      if (decoded is Map<String, dynamic>) body = decoded;
    } catch (_) {}

    if (res.statusCode >= 200 && res.statusCode < 300) {
      return body;
    }

    String message = body['message']?.toString() ?? '';
    if (body['errors'] is Map<String, dynamic>) {
      final errors = body['errors'] as Map<String, dynamic>;
      for (final val in errors.values) {
        if (val is List && val.isNotEmpty) {
          message = val.first.toString();
          break;
        }
      }
    }

    final lower = message.toLowerCase();
    if (lower.contains('sqlstate') ||
        lower.contains('integrity constraint') ||
        lower.contains('unique constraint') ||
        lower.contains('duplicate entry') ||
        lower.contains('queryexception')) {
      if (lower.contains('attendances')) {
        message = 'Sudah ada catatan presensi atau izin pada tanggal tersebut. Gunakan tombol Edit untuk mengubah.';
      } else {
        message = 'Data tersebut sudah tercatat atau terjadi kendala di server. Silakan periksa kembali.';
      }
    } else if (lower.contains('<!doctype') || lower.contains('<html')) {
      message = 'Terjadi gangguan pada server (${res.statusCode}). Silakan coba lagi.';
    } else if (res.statusCode == 404) {
      if (message.isEmpty || lower.contains('no query results')) {
        message = 'Data tidak ditemukan atau sudah dihapus.';
      }
    } else if (message.isEmpty || lower.contains('no query results')) {
      message = res.statusCode == 429
          ? 'Permintaan masih diproses. Tunggu sebentar sebelum mencoba lagi.'
          : 'Terjadi kesalahan (${res.statusCode}).';
    }
    throw ApiException(message, statusCode: res.statusCode);
  }

  Future<Map<String, dynamic>> login(String email, String password) async {
    final base = await getBaseUrl();
    final res = await _post(
      Uri.parse('$base/auth/login'),
      headers: {'Accept': 'application/json', 'Content-Type': 'application/json'},
      body: jsonEncode({
        'email': email,
        'password': password,
        'device_name': kIsWeb ? 'griyasoft-web' : 'griyasoft-flutter',
      }),
    );
    final data = _parseResponse(res);
    final token = data['token']?.toString();
    if (token != null && token.isNotEmpty) {
      await saveToken(token);
    }
    final user = asMap(data['user']);
    final student = asMap(user?['student']);
    final gender = student?['gender']?.toString();
    if (gender != null && gender.isNotEmpty) {
      await AvatarStore.instance.setGender(gender);
    }
    return data;
  }

  Future<Map<String, dynamic>> getRegisterOptions() async {
    final base = await getBaseUrl();
    final res = await _get(
      Uri.parse('$base/auth/register-options'),
      headers: {'Accept': 'application/json'},
    );
    return _parseResponse(res);
  }

  Future<Map<String, dynamic>> registerStudent(Map<String, dynamic> payload) async {
    final base = await getBaseUrl();
    final res = await _post(
      Uri.parse('$base/auth/register'),
      headers: {'Accept': 'application/json', 'Content-Type': 'application/json'},
      body: jsonEncode(payload),
    );
    final data = _parseResponse(res);
    final token = data['token']?.toString();
    if (token != null && token.isNotEmpty) {
      await saveToken(token);
    }
    final user = asMap(data['user']);
    final student = asMap(user?['student']);
    final gender = student?['gender']?.toString();
    if (gender != null && gender.isNotEmpty) {
      await AvatarStore.instance.setGender(gender);
    }
    final serverAvatar = user?['avatar']?.toString();
    if (serverAvatar != null &&
        AvatarStore.presets.any((p) => p.id == serverAvatar)) {
      await AvatarStore.instance.selectPreset(serverAvatar);
    }
    return data;
  }

  Future<Map<String, dynamic>> me() async {
    final base = await getBaseUrl();
    final res = await _get(Uri.parse('$base/auth/me'), headers: await _headers());
    final data = _parseResponse(res);
    final user = asMap(data['user']);
    final student = asMap(user?['student']);
    final gender = student?['gender']?.toString();
    if (gender != null && gender.isNotEmpty) {
      await AvatarStore.instance.setGender(gender);
    }
    final serverAvatar = user?['avatar']?.toString();
    if (serverAvatar != null &&
        AvatarStore.presets.any((p) => p.id == serverAvatar)) {
      await AvatarStore.instance.selectPreset(serverAvatar);
    }
    return data;
  }

  Future<void> updateAvatar({String? preset, XFile? photo}) async {
    final token = await getToken();
    if (token == null || token.isEmpty) return;
    final base = await getBaseUrl();
    if (photo != null) {
      final req = http.MultipartRequest('POST', Uri.parse('$base/student/avatar'))
        ..headers.addAll(await _headers());
      final bytes = await photo.readAsBytes();
      req.files.add(http.MultipartFile.fromBytes(
        'photo',
        bytes,
        filename: photo.name.isEmpty ? 'avatar.jpg' : photo.name,
      ));
      final streamed = await _client.send(req).timeout(const Duration(seconds: 25));
      final res = await http.Response.fromStream(streamed);
      _parseResponse(res);
      return;
    }
    if (preset != null && preset.isNotEmpty) {
      final res = await _post(
        Uri.parse('$base/student/avatar'),
        headers: await _headers(),
        body: jsonEncode({'preset': preset}),
      );
      _parseResponse(res);
    }
  }

  Future<void> logout() async {
    try {
      final token = await getToken();
      if (token != null && token.isNotEmpty) {
        final base = await getBaseUrl();
        await _post(Uri.parse('$base/auth/logout'), headers: await _headers());
      }
    } catch (_) {}
    await clearToken();
    await clearPendingProfile();
    await AvatarStore.instance.clearSession();
  }

  Future<Map<String, dynamic>> getTodayAttendance() async {
    final base = await getBaseUrl();
    final res = await _get(Uri.parse('$base/attendance/today'), headers: await _headers());
    return _parseResponse(res);
  }

  Future<Map<String, dynamic>> submitAttendance({
    required bool isCheckOut,
    required double latitude,
    required double longitude,
    required XFile photo,
    double? gpsAccuracy,
    bool isMocked = false,
    String? notes,
  }) async {
    final base = await getBaseUrl();
    final endpoint = isCheckOut ? 'check-out' : 'check-in';
    final req = http.MultipartRequest('POST', Uri.parse('$base/attendance/$endpoint'));
    req.headers.addAll(await _headers());
    req.fields['latitude'] = latitude.toString();
    req.fields['longitude'] = longitude.toString();
    if (gpsAccuracy != null && gpsAccuracy.isFinite) {
      req.fields['gps_accuracy'] = gpsAccuracy.toStringAsFixed(1);
    }
    req.fields['is_mocked'] = isMocked ? '1' : '0';
    if (notes != null && notes.isNotEmpty) req.fields['notes'] = notes;
    final bytes = await photo.readAsBytes();
    req.files.add(http.MultipartFile.fromBytes('photo', bytes, filename: photo.name.isEmpty ? 'selfie.jpg' : photo.name));

    final res = await _sendMultipart(req);
    return _parseResponse(res);
  }

  Future<Map<String, dynamic>> getAttendanceHistory({String? month}) async {
    final base = await getBaseUrl();
    final query = month != null ? '?month=$month' : '';
    final res = await _get(Uri.parse('$base/attendance/history$query'), headers: await _headers());
    return _parseResponse(res);
  }

  Future<Map<String, dynamic>> getLeaves({
    String? period,
    String? status,
    String? search,
  }) async {
    final base = await getBaseUrl();
    final params = <String, String>{};
    if (period != null && period.isNotEmpty && period != 'all') params['period'] = period;
    if (status != null && status.isNotEmpty && status != 'ALL') params['status'] = status;
    if (search != null && search.trim().isNotEmpty) params['search'] = search.trim();
    final uri = Uri.parse('$base/attendance/leaves').replace(queryParameters: params.isEmpty ? null : params);
    final res = await _get(uri, headers: await _headers());
    return _parseResponse(res);
  }

  Future<Map<String, dynamic>> submitLeave({
    required String status,
    required String notes,
    String? startDate,
    String? endDate,
    XFile? attachment,
    String? idempotencyKey,
  }) async {
    final base = await getBaseUrl();
    final req = http.MultipartRequest('POST', Uri.parse('$base/attendance/leave'));
    req.headers.addAll(await _headers());
    if (idempotencyKey != null && idempotencyKey.isNotEmpty) {
      req.headers['X-Idempotency-Key'] = idempotencyKey;
      req.fields['idempotency_key'] = idempotencyKey;
    }
    req.fields['status'] = status;
    req.fields['notes'] = notes;
    if (startDate != null && startDate.isNotEmpty) {
      req.fields['start_date'] = startDate;
      req.fields['date'] = startDate;
    }
    if (endDate != null && endDate.isNotEmpty) {
      req.fields['end_date'] = endDate;
    }
    if (attachment != null) {
      final bytes = await attachment.readAsBytes();
      req.files.add(http.MultipartFile.fromBytes('attachment', bytes, filename: attachment.name.isEmpty ? 'lampiran.jpg' : attachment.name));
    }

    final res = await _sendMultipart(req);
    return _parseResponse(res);
  }

  Future<Map<String, dynamic>> updateLeave({
    required int id,
    required String status,
    required String notes,
    String? date,
    XFile? attachment,
  }) async {
    final base = await getBaseUrl();
    final req = http.MultipartRequest('POST', Uri.parse('$base/attendance/leave/$id'));
    req.headers.addAll(await _headers());
    req.fields['status'] = status;
    req.fields['notes'] = notes;
    if (date != null && date.isNotEmpty) req.fields['date'] = date;
    if (attachment != null) {
      final bytes = await attachment.readAsBytes();
      req.files.add(http.MultipartFile.fromBytes('attachment', bytes, filename: attachment.name.isEmpty ? 'lampiran.jpg' : attachment.name));
    }
    final res = await _sendMultipart(req);
    return _parseResponse(res);
  }

  Future<Map<String, dynamic>> deleteLeave(int id) async {
    final base = await getBaseUrl();
    final res = await _delete(Uri.parse('$base/attendance/leave/$id'), headers: await _headers());
    return _parseResponse(res);
  }

  Future<List<dynamic>> getJournals({
    String? period,
    String? status,
    String? search,
  }) async {
    final base = await getBaseUrl();
    final params = <String, String>{};
    if (period != null && period.isNotEmpty && period != 'all') params['period'] = period;
    if (status != null && status.isNotEmpty && status != 'ALL') params['status'] = status;
    if (search != null && search.trim().isNotEmpty) params['search'] = search.trim();
    final uri = Uri.parse('$base/student/journals').replace(queryParameters: params.isEmpty ? null : params);
    final res = await _get(uri, headers: await _headers());
    return asList(_parseResponse(res)['data']);
  }

  Future<Map<String, dynamic>> submitJournal({
    String? title,
    required String activity,
    String? obstacles,
    String? progress,
    String? date,
    XFile? photo,
    String? idempotencyKey,
  }) async {
    final base = await getBaseUrl();
    final req = http.MultipartRequest('POST', Uri.parse('$base/student/journals'));
    req.headers.addAll(await _headers());
    if (idempotencyKey != null && idempotencyKey.isNotEmpty) {
      req.headers['X-Idempotency-Key'] = idempotencyKey;
      req.fields['idempotency_key'] = idempotencyKey;
    }
    if (title != null && title.trim().isNotEmpty) req.fields['title'] = title.trim();
    req.fields['activity'] = activity;
    if (obstacles != null && obstacles.trim().isNotEmpty) req.fields['obstacles'] = obstacles.trim();
    if (progress != null && progress.trim().isNotEmpty) req.fields['progress'] = progress.trim();
    if (date != null && date.isNotEmpty) req.fields['date'] = date;
    if (photo != null) {
      final bytes = await photo.readAsBytes();
      req.files.add(http.MultipartFile.fromBytes('photo', bytes, filename: photo.name.isEmpty ? 'jurnal.jpg' : photo.name));
    }
    final res = await _sendMultipart(req);
    return _parseResponse(res);
  }

  Future<Map<String, dynamic>> updateJournal({
    required int id,
    String? title,
    required String activity,
    String? obstacles,
    String? progress,
    String? date,
    XFile? photo,
  }) async {
    final base = await getBaseUrl();
    final req = http.MultipartRequest('POST', Uri.parse('$base/student/journals/$id'));
    req.headers.addAll(await _headers());
    if (title != null && title.trim().isNotEmpty) req.fields['title'] = title.trim();
    req.fields['activity'] = activity;
    if (obstacles != null) req.fields['obstacles'] = obstacles.trim();
    if (progress != null) req.fields['progress'] = progress.trim();
    if (date != null && date.isNotEmpty) req.fields['date'] = date;
    if (photo != null) {
      final bytes = await photo.readAsBytes();
      req.files.add(http.MultipartFile.fromBytes('photo', bytes, filename: photo.name.isEmpty ? 'jurnal.jpg' : photo.name));
    }
    final res = await _sendMultipart(req);
    return _parseResponse(res);
  }

  Future<Map<String, dynamic>> deleteJournal(int id) async {
    final base = await getBaseUrl();
    final res = await _delete(Uri.parse('$base/student/journals/$id'), headers: await _headers());
    return _parseResponse(res);
  }

  Future<Map<String, dynamic>> getNotifications() async {
    final base = await getBaseUrl();
    final res = await _get(Uri.parse('$base/student/notifications'), headers: await _headers());
    return _parseResponse(res);
  }

  Future<List<dynamic>> getProjects() async {
    final base = await getBaseUrl();
    final response = await _get(Uri.parse('$base/student/projects'), headers: await _headers());
    return asList(_parseResponse(response)['data']);
  }

  Future<void> createProject(String name, String description) async {
    final base = await getBaseUrl();
    final response = await _post(Uri.parse('$base/student/projects'), headers: await _headers(),
        body: {'name': name, 'description': description});
    _parseResponse(response);
  }

  Future<void> markNotificationsRead() async {
    final base = await getBaseUrl();
    final response = await _post(Uri.parse('$base/student/notifications/read-all'), headers: await _headers());
    _parseResponse(response);
  }

  Future<Map<String, dynamic>> getPayments() async {
    final base = await getBaseUrl();
    final res = await _get(Uri.parse('$base/student/payments'), headers: await _headers());
    return _parseResponse(res);
  }

  Future<Map<String, dynamic>> uploadPaymentProof({
    required int paymentId,
    required XFile proof,
    String? notes,
  }) async {
    final base = await getBaseUrl();
    final req = http.MultipartRequest('POST', Uri.parse('$base/student/payments/$paymentId/proof'));
    req.headers.addAll(await _headers());
    if (notes != null && notes.trim().isNotEmpty) req.fields['notes'] = notes.trim();
    final bytes = await proof.readAsBytes();
    req.files.add(http.MultipartFile.fromBytes('proof', bytes, filename: proof.name.isEmpty ? 'bukti.jpg' : proof.name));

    final res = await _sendMultipart(req);
    return _parseResponse(res);
  }

  Future<Map<String, dynamic>> payAllPayments({
    required XFile proof,
    String? notes,
  }) async {
    final base = await getBaseUrl();
    final req = http.MultipartRequest('POST', Uri.parse('$base/student/payments/pay-all'));
    req.headers.addAll(await _headers());
    if (notes != null && notes.trim().isNotEmpty) req.fields['notes'] = notes.trim();
    final bytes = await proof.readAsBytes();
    req.files.add(http.MultipartFile.fromBytes('proof', bytes, filename: proof.name.isEmpty ? 'bukti-lunas.jpg' : proof.name));

    final res = await _sendMultipart(req);
    return _parseResponse(res);
  }

  Future<Map<String, dynamic>> getTestimonials() async {
    final base = await getBaseUrl();
    final res = await _get(Uri.parse('$base/student/testimonials'), headers: await _headers());
    return _parseResponse(res);
  }

  Future<Map<String, dynamic>> submitTestimonial({
    required String quote,
    required int rating,
    XFile? photo,
  }) async {
    final base = await getBaseUrl();
    final req = http.MultipartRequest('POST', Uri.parse('$base/student/testimonials'));
    req.headers.addAll(await _headers());
    req.fields['quote'] = quote;
    req.fields['rating'] = rating.toString();
    if (photo != null) {
      final bytes = await photo.readAsBytes();
      final lower = photo.name.toLowerCase();
      final hasExt = lower.endsWith('.jpg') || lower.endsWith('.jpeg') || lower.endsWith('.png') || lower.endsWith('.webp');
      final safeName = hasExt ? photo.name : 'foto.jpg';
      req.files.add(http.MultipartFile.fromBytes('photo', bytes, filename: safeName));
    }
    final res = await _sendMultipart(req);
    return _parseResponse(res);
  }

  Future<Map<String, dynamic>> updateTestimonial({
    required int id,
    required String quote,
    required int rating,
    XFile? photo,
  }) async {
    final base = await getBaseUrl();
    final req = http.MultipartRequest('POST', Uri.parse('$base/student/testimonials/$id'));
    req.headers.addAll(await _headers());
    req.fields['quote'] = quote;
    req.fields['rating'] = rating.toString();
    if (photo != null) {
      final bytes = await photo.readAsBytes();
      final lower = photo.name.toLowerCase();
      final hasExt = lower.endsWith('.jpg') || lower.endsWith('.jpeg') || lower.endsWith('.png') || lower.endsWith('.webp');
      final safeName = hasExt ? photo.name : 'foto.jpg';
      req.files.add(http.MultipartFile.fromBytes('photo', bytes, filename: safeName));
    }
    final res = await _sendMultipart(req);
    return _parseResponse(res);
  }
}
