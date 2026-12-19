import 'dart:ui' show Color;

import 'package:flutter/foundation.dart' show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import 'api_service.dart';

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  // Dedicated high-importance channel so Android shows GoPay-style heads-up banners at the top.
  static const _channelId = 'griyasoft_pkl_alerts_v2';
  static const _channelName = 'Notifikasi Griyasoft';
  static const _channelDesc = 'Notifikasi penting presensi, verifikasi jurnal, & pembayaran';
  static const _lastNotifKey = 'gs_last_seen_notif_id';
  static const _smallIcon = 'ic_stat_griyasoft';

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  final FlutterSecureStorage _storage = const FlutterSecureStorage();
  bool _initialized = false;
  bool _permissionRequested = false;

  bool get _isAndroid => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<void> init() async {
    if (_initialized || kIsWeb) return;
    _initialized = true;
    try {
      tz.initializeTimeZones();
      tz.setLocalLocation(tz.getLocation('Asia/Jakarta'));

      const androidInit = AndroidInitializationSettings(_smallIcon);
      const initSettings = InitializationSettings(android: androidInit);
      await _plugin.initialize(initSettings);

      if (_isAndroid) {
        final androidImpl = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
        await androidImpl?.createNotificationChannel(
          const AndroidNotificationChannel(
            _channelId,
            _channelName,
            description: _channelDesc,
            importance: Importance.max,
            playSound: true,
            enableVibration: true,
            showBadge: true,
          ),
        );
      }
    } catch (_) {
      _initialized = false;
    }
  }

  /// Requests Android 13+ POST_NOTIFICATIONS permission safely AFTER first Flutter frame.
  Future<void> requestPermissionSafely() async {
    if (_permissionRequested || !_isAndroid) return;
    _permissionRequested = true;
    try {
      await init();
      final androidImpl = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      final enabled = await androidImpl?.areNotificationsEnabled();
      if (enabled != true) {
        await androidImpl?.requestNotificationsPermission();
      }
    } catch (_) {
      _permissionRequested = false;
    }
  }

  NotificationDetails _details({required String title, required String body}) {
    return NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: _channelDesc,
        importance: Importance.max,
        priority: Priority.max,
        playSound: true,
        enableVibration: true,
        visibility: NotificationVisibility.public,
        category: AndroidNotificationCategory.status,
        color: const Color(0xFF0A74FF),
        icon: _smallIcon,
        ticker: title,
        styleInformation: BigTextStyleInformation(body, contentTitle: title),
      ),
    );
  }

  Future<void> showServerNotification({
    required int id,
    required String title,
    required String body,
  }) async {
    if (kIsWeb) return;
    await init();
    try {
      await _plugin.show(
        id,
        title,
        body,
        _details(title: title, body: body),
      );
    } catch (_) {}
  }

  /// Syncs unread server notifications and triggers heads-up system banners for unseen items.
  Future<void> processIncomingServerNotifications(List<dynamic> items) async {
    if (kIsWeb || items.isEmpty) return;
    int lastSeenId = 0;
    try {
      final rawLast = await _storage.read(key: _lastNotifKey);
      lastSeenId = int.tryParse(rawLast ?? '') ?? 0;
    } catch (_) {}

    var maxId = lastSeenId;
    final toPop = <Map<String, dynamic>>[];

    for (final raw in items) {
      final map = ApiService.asMap(raw);
      if (map == null) continue;
      final id = ApiService.asInt(map['id']);
      if (id > maxId) maxId = id;
      if (id > lastSeenId && map['is_read'] != true) {
        toPop.add(map);
      }
    }

    if (maxId > lastSeenId) {
      try {
        await _storage.write(key: _lastNotifKey, value: maxId.toString());
      } catch (_) {}
    }

    for (final n in toPop.take(3)) {
      await showServerNotification(
        id: 2000 + (ApiService.asInt(n['id']) % 50000),
        title: n['title']?.toString() ?? 'Griyasoft',
        body: n['body']?.toString() ?? '',
      );
    }
  }

  /// Schedules daily reminders 10 minutes before check-in late cutoff & check-out start.
  Future<void> syncAttendanceReminders({
    required Map<String, dynamic>? schedule,
    required bool hasCheckedIn,
    required bool hasCheckedOut,
  }) async {
    if (kIsWeb) return;
    await init();

    try {
      await _plugin.cancel(1001);
      await _plugin.cancel(1002);

      final lateAfter = _parseHourMinute(schedule?['late_after']?.toString()) ?? (8, 0);
      final checkOutStart = _parseHourMinute(schedule?['check_out_start']?.toString()) ?? (17, 0);

      final inReminder = _minusMinutes(lateAfter.$1, lateAfter.$2, 10);
      final outReminder = _minusMinutes(checkOutStart.$1, checkOutStart.$2, 10);

      final nextIn = _nextOccurrence(inReminder.$1, inReminder.$2, skipToday: hasCheckedIn);
      const inTitle = '10 Menit Lagi Batas Absen Masuk!';
      const inBody = 'Segera buka Griyasoft dan lakukan absen masuk sebelum terlambat.';
      await _plugin.zonedSchedule(
        1001,
        inTitle,
        inBody,
        nextIn,
        _details(title: inTitle, body: inBody),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time,
      );

      final nextOut = _nextOccurrence(outReminder.$1, outReminder.$2, skipToday: hasCheckedOut);
      const outTitle = '10 Menit Lagi Jam Pulang PKL!';
      const outBody = 'Jangan lupa absen pulang & isi jurnal harian kamu sebelum pulang.';
      await _plugin.zonedSchedule(
        1002,
        outTitle,
        outBody,
        nextOut,
        _details(title: outTitle, body: outBody),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    } catch (_) {}
  }

  (int, int)? _parseHourMinute(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final parts = raw.trim().split(':');
    if (parts.length < 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return null;
    return (h.clamp(0, 23), m.clamp(0, 59));
  }

  (int, int) _minusMinutes(int hour, int minute, int minus) {
    var total = hour * 60 + minute - minus;
    if (total < 0) total += 24 * 60;
    return (total ~/ 60, total % 60);
  }

  tz.TZDateTime _nextOccurrence(int hour, int minute, {bool skipToday = false}) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (skipToday || !scheduled.isAfter(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }
}
