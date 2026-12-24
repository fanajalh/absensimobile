import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../core/api_service.dart';
import '../core/avatar_store.dart';
import '../core/notification_service.dart';
import '../core/theme.dart';
import '../core/widgets.dart';
import 'attendance_history_screen.dart';
import 'journal_screen.dart';
import 'projects_screen.dart';
import 'selfie_camera_screen.dart';
import 'student_modules_screens.dart';

/// Polished Sporty Editorial Blue + Acid-Lime + Jet-Black Mobile Dashboard.
class DashboardScreen extends StatefulWidget {
  final void Function(int tabIndex) onSelectTab;
  final bool isAlumni;
  const DashboardScreen({super.key, required this.onSelectTab, this.isAlumni = false});

  @override
  State<DashboardScreen> createState() => DashboardScreenState();
}

class DashboardScreenState extends State<DashboardScreen> {
  Map<String, dynamic>? _user;
  Map<String, dynamic>? _todayData;
  int _journalsCount = 0;
  int _unpaidCount = 0;
  int _unreadNotifs = 0;
  List<dynamic> _notifications = [];
  bool _hasTodayJournal = false;
  Position? _position;
  bool _loading = true;
  bool _refreshingLocation = false;
  bool _submitting = false;
  DateTime _now = DateTime.now();
  Duration _serverOffset = Duration.zero;
  Timer? _minuteTimer;
  Timer? _notifTimer;

  DateTime get _serverNow => DateTime.now().add(_serverOffset);

  @override
  void initState() {
    super.initState();
    AvatarStore.instance.load();
    CharacterIllustration.precache(const [
      'assets/characters/journal_notes.svg',
      'assets/characters/testimonial.svg',
    ]);
    // Only refresh dashboard once per minute for greeting/schedule unlock (live clock is isolated).
    _minuteTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() => _now = _serverNow);
    });
    _notifTimer = Timer.periodic(const Duration(seconds: 60), (_) {
      if (mounted) _pollNotifications();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future.delayed(const Duration(milliseconds: 800), () {
        if (mounted) NotificationService.instance.requestPermissionSafely();
      });
    });
    _loadAll();
  }

  @override
  void dispose() {
    _minuteTimer?.cancel();
    _notifTimer?.cancel();
    super.dispose();
  }

  Future<void> _pollNotifications() async {
    try {
      final res = await ApiService.instance.getNotifications();
      if (!mounted) return;
      final items = ApiService.asList(res['data']);
      final unread = ApiService.asInt(res['unread_count']);
      setState(() {
        _notifications = items;
        _unreadNotifs = unread;
      });
      await NotificationService.instance.processIncomingServerNotifications(items);
    } catch (_) {}
  }

  Future<void> _loadAll({bool showFullLoader = true}) async {
    if (showFullLoader && mounted) setState(() => _loading = true);
    try {
      final results = await Future.wait([
        ApiService.instance.me(),
        ApiService.instance.getTodayAttendance(),
        ApiService.instance.getJournals().catchError((_) => <dynamic>[]),
        ApiService.instance.getPayments().catchError((_) => <String, dynamic>{}),
        ApiService.instance.getNotifications().catchError((_) => <String, dynamic>{}),
      ]);
      if (!mounted) return;
      final meRes = ApiService.asMap(results[0]);
      final todayRes = ApiService.asMap(results[1]);
      final journals = ApiService.asList(results[2]);
      final paymentsRes = ApiService.asMap(results[3]);
      final notifRes = ApiService.asMap(results[4]);
      final paymentItems = ApiService.asList(paymentsRes?['data']);
      final notifItems = ApiService.asList(notifRes?['data']);
      final unreadNotifs = ApiService.asInt(notifRes?['unread_count']);
      final unpaidCount = paymentItems.where((p) {
        final item = ApiService.asMap(p);
        final st = item?['status']?.toString() ?? '';
        return st == 'BELUM' || st == 'PENDING';
      }).length;
      final rawServerTime = todayRes?['server_time']?.toString();
      if (rawServerTime != null && rawServerTime.isNotEmpty) {
        final parsed = DateTime.tryParse(rawServerTime);
        if (parsed != null) {
          _serverOffset = parsed.toLocal().difference(DateTime.now());
        }
      }
      final syncedNow = _serverNow;
      final todayStr = '${syncedNow.year}-${syncedNow.month.toString().padLeft(2, '0')}-${syncedNow.day.toString().padLeft(2, '0')}';
      final hasTodayJournal = journals.any((j) => ApiService.asMap(j)?['date']?.toString() == todayStr);

      setState(() {
        _now = syncedNow;
        _user = ApiService.asMap(meRes?['user']);
        _todayData = todayRes;
        _journalsCount = journals.length;
        _unpaidCount = unpaidCount;
        _unreadNotifs = unreadNotifs;
        _notifications = notifItems;
        _hasTodayJournal = hasTodayJournal;
      });

      final schedule = ApiService.asMap(todayRes?['schedule']);
      final hasIn = todayRes?['has_checked_in'] == true;
      final hasOut = todayRes?['has_checked_out'] == true;

      NotificationService.instance.processIncomingServerNotifications(notifItems);
      NotificationService.instance.syncAttendanceReminders(
        schedule: schedule,
        hasCheckedIn: hasIn,
        hasCheckedOut: hasOut,
      );
    } catch (e) {
      if (mounted) AppTopToast.error(context, e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
    if (mounted) _fetchLocation();
  }

  Future<Position?> _fetchLocation({bool showErrors = false}) async {
    if (!mounted) return null;
    setState(() => _refreshingLocation = true);
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (mounted) {
          setState(() => _position = null);
          if (showErrors) {
            AppTopToast.error(context, 'GPS / Lokasi HP tidak aktif. Aktifkan GPS terlebih dahulu.');
          }
        }
        return null;
      }

      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) {
        if (mounted) {
          setState(() => _position = null);
          if (showErrors) {
            AppTopToast.error(
              context,
              perm == LocationPermission.deniedForever
                  ? 'Izin lokasi ditolak permanen. Aktifkan izin lokasi di Pengaturan HP.'
                  : 'Izin lokasi wajib diberikan untuk presensi GPS.',
            );
          }
        }
        return null;
      }

      var pos = await Geolocator.getCurrentPosition(
        locationSettings: LocationSettings(
          accuracy: kIsWeb ? LocationAccuracy.medium : LocationAccuracy.best,
        ),
      ).timeout(Duration(seconds: kIsWeb ? 6 : 12));

      // Refine accuracy if first fix is coarse (> 45m) on mobile devices.
      if (!kIsWeb && pos.accuracy > 45) {
        try {
          final refined = await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(accuracy: LocationAccuracy.bestForNavigation),
          ).timeout(const Duration(seconds: 6));
          if (refined.accuracy < pos.accuracy) {
            pos = refined;
          }
        } catch (_) {}
      }

      if (!kIsWeb && pos.isMocked) {
        if (mounted) {
          setState(() => _position = null);
          if (showErrors) {
            AppTopToast.error(context, 'Fake GPS / Mock Location terdeteksi. Matikan dulu sebelum absen.');
          }
        }
        return null;
      }

      if (!kIsWeb && pos.accuracy > 120) {
        if (mounted) {
          setState(() => _position = null);
          if (showErrors) {
            AppTopToast.error(
              context,
              'Sinyal GPS kurang akurat (±${pos.accuracy.round()}m). Pindah ke area terbuka lalu coba lagi.',
            );
          }
        }
        return null;
      }

      if (mounted) setState(() => _position = pos);
      return pos;
    } on TimeoutException {
      if (mounted && showErrors) {
        AppTopToast.error(context, 'Gagal mengunci sinyal GPS. Pastikan berada di area terbuka lalu coba lagi.');
      }
      return null;
    } catch (_) {
      if (mounted && showErrors) {
        AppTopToast.error(context, 'Gagal membaca lokasi GPS. Periksa pengaturan lokasi HP.');
      }
      return null;
    } finally {
      if (mounted) setState(() => _refreshingLocation = false);
    }
  }

  DateTime? _parseTodayScheduleTime(String? raw, DateTime base) {
    if (raw == null || raw.trim().isEmpty) return null;
    final parts = raw.trim().split(':');
    if (parts.length < 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return null;
    return DateTime(base.year, base.month, base.day, h.clamp(0, 23), m.clamp(0, 59));
  }

  String _shortTime(String? raw, String fallback) {
    final s = (raw ?? '').trim();
    if (s.length >= 5) return s.substring(0, 5);
    return fallback;
  }

  /// Validates schedule window using server-synced clock (immune to client clock tampering).
  String? _scheduleWindowError({
    required bool isCheckOut,
    required Map<String, dynamic>? schedule,
  }) {
    if (schedule == null) return null;
    final now = _serverNow;
    if (isCheckOut) {
      final outStart = _parseTodayScheduleTime(schedule['check_out_start']?.toString(), now);
      if (outStart != null && now.isBefore(outStart)) {
        return 'Belum waktunya absen pulang. Dibuka mulai pukul ${_shortTime(schedule['check_out_start']?.toString(), '16:00')} WIB.';
      }
      return null;
    }

    final inStart = _parseTodayScheduleTime(schedule['check_in_start']?.toString(), now);
    final inEnd = _parseTodayScheduleTime(schedule['check_in_end']?.toString(), now);
    if (inStart != null && now.isBefore(inStart)) {
      return 'Absen masuk belum dibuka. Dimulai pukul ${_shortTime(schedule['check_in_start']?.toString(), '07:00')} WIB.';
    }
    if (inStart != null && inEnd != null && inEnd.isAfter(inStart) && now.isAfter(inEnd)) {
      return 'Waktu absen masuk hari ini sudah berakhir (batas ${_shortTime(schedule['check_in_end']?.toString(), '09:00')} WIB).';
    }
    return null;
  }

  Future<void> triggerCheckAction() async {
    if (widget.isAlumni) {
      AppTopToast.info(context, 'Kamu sudah berstatus Alumni. Fitur absen sudah ditutup.');
      return;
    }
    final hasIn = _todayData?['has_checked_in'] == true;
    final hasOut = _todayData?['has_checked_out'] == true;
    if (hasIn && hasOut) {
      AppTopToast.info(context, 'Presensi hari ini sudah selesai (Masuk & Pulang).');
      return;
    }

    final schedule = ApiService.asMap(_todayData?['schedule']);
    final windowErr = _scheduleWindowError(isCheckOut: hasIn, schedule: schedule);
    if (windowErr != null) {
      AppTopToast.error(context, windowErr);
      return;
    }

    final gpsRequired = schedule?['gps_required'] != false;
    final livePos = gpsRequired
        ? await _fetchLocation(showErrors: true)
        : await _fetchLocation(showErrors: false);
    if (!mounted) return;
    if (gpsRequired && livePos == null) return;

    final officeLat = ApiService.asDouble(schedule?['latitude']);
    final officeLng = ApiService.asDouble(schedule?['longitude']);
    final radiusMeters = ApiService.asDouble(schedule?['radius_meters']) ?? 100.0;

    String statusLabel = gpsRequired
        ? 'GPS akurat (±${(livePos?.accuracy ?? 0).round()} m)'
        : 'Mode Shift / WFH (GPS tidak wajib)';
    var statusOk = true;
    if (gpsRequired && livePos != null && officeLat != null && officeLng != null) {
      final dist = Geolocator.distanceBetween(livePos.latitude, livePos.longitude, officeLat, officeLng);
      statusOk = dist <= radiusMeters;
      if (!statusOk) {
        AppTopToast.error(
          context,
          'Anda berada di luar radius kantor (${dist.round()}m dari batas ${radiusMeters.round()}m).',
        );
        return;
      }
      statusLabel = 'GPS ±${livePos.accuracy.round()}m · Jarak ${_formatDistance(dist)}';
    }

    final photo = await Navigator.of(context).push<XFile?>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => SelfieCameraScreen(
          title: hasIn ? 'Absen Pulang' : 'Absen Masuk',
          statusLabel: statusLabel,
          statusOk: statusOk,
        ),
      ),
    );
    if (photo == null || !mounted) return;

    setState(() => _submitting = true);
    try {
      final res = await ApiService.instance.submitAttendance(
        isCheckOut: hasIn,
        latitude: livePos?.latitude ?? 0.0,
        longitude: livePos?.longitude ?? 0.0,
        photo: photo,
        gpsAccuracy: livePos?.accuracy ?? 0.0,
        isMocked: gpsRequired ? (livePos?.isMocked ?? false) : false,
      );
      if (!mounted) return;
      final att = ApiService.asMap(res['attendance']) ?? ApiService.asMap(res['data']);
      final statusStr = att?['status']?.toString().toUpperCase() ?? '';
      final msgStr = res['message']?.toString() ?? '';
      final isLate = statusStr == 'LATE' || statusStr == 'TERLAMBAT' || msgStr.toLowerCase().contains('terlambat');
      final synced = _serverNow;
      final nowTime = '${synced.hour.toString().padLeft(2, '0')}:${synced.minute.toString().padLeft(2, '0')} WIB';
      NotificationService.instance.showServerNotification(
        id: hasIn ? 3002 : 3001,
        title: hasIn ? 'Absen Pulang Berhasil ✓' : 'Absen Masuk Berhasil ✓',
        body: msgStr.isNotEmpty ? msgStr : 'Presensi tercatat pukul $nowTime.',
      );
      await Future.wait([
        showAttendanceSuccessDialog(
          context,
          isCheckOut: hasIn,
          subtitle: msgStr,
          isLate: isLate,
        ),
        _loadAll(showFullLoader: false),
      ]);
    } catch (e) {
      if (!mounted) return;
      AppTopToast.error(context, e.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _openMapScreen() {
    final schedule = ApiService.asMap(_todayData?['schedule']);
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AttendanceMapScreen(schedule: schedule, position: _position, onCheckAction: triggerCheckAction),
      ),
    );
  }

  Future<void> _openNotificationsSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) {
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(ctx).height * 0.72),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Notifikasi',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.charcoal),
                        ),
                      ),
                      if (_unreadNotifs > 0)
                        TextButton(
                          onPressed: () async {
                            await ApiService.instance.markNotificationsRead();
                            if (mounted) setState(() => _unreadNotifs = 0);
                            if (ctx.mounted) Navigator.pop(ctx);
                          },
                          child: const Text('Tandai dibaca', style: TextStyle(fontWeight: FontWeight.w800)),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (_notifications.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 28),
                      child: Center(
                        child: Text(
                          'Belum ada notifikasi verifikasi atau pengingat.',
                          style: TextStyle(fontSize: 13, color: AppColors.textMuted),
                        ),
                      ),
                    )
                  else
                    Flexible(
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: _notifications.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (_, idx) {
                          final n = ApiService.asMap(_notifications[idx]) ?? const <String, dynamic>{};
                          final unread = n['is_read'] != true;
                          return Container(
                            padding: const EdgeInsets.all(13),
                            decoration: BoxDecoration(
                              color: unread ? AppColors.surfaceSoft : AppColors.surfaceInput,
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 34,
                                  height: 34,
                                  decoration: BoxDecoration(
                                    color: unread ? AppColors.primary : Colors.white,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Icons.notifications_rounded,
                                    size: 17,
                                    color: unread ? AppColors.lime : AppColors.textMuted,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        n['title']?.toString() ?? '-',
                                        style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: AppColors.charcoal),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        n['body']?.toString() ?? '-',
                                        style: const TextStyle(fontSize: 12, color: AppColors.textMuted, height: 1.35),
                                      ),
                                      if (n['time_ago'] != null) ...[
                                        const SizedBox(height: 4),
                                        Text(
                                          n['time_ago'].toString(),
                                          style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: AppColors.primary),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _pushScreen(Widget screen) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
  }

  void _showPhotoPreview({
    required String title,
    required String time,
    required String distance,
    String? photoUrl,
  }) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: AppColors.lime, borderRadius: BorderRadius.circular(999)),
                  child: Text('$time WIB', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.charcoal)),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(distance, style: const TextStyle(fontSize: 12.5, color: AppColors.textMuted)),
            const SizedBox(height: 14),
            GestureDetector(
              onTap: (photoUrl != null && photoUrl.isNotEmpty)
                  ? () => showFullScreenImageViewer(
                        context,
                        imageUrl: photoUrl,
                        title: title,
                        subtitle: '$time WIB · $distance',
                      )
                  : null,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  height: 240,
                  width: double.infinity,
                  color: AppColors.canvas,
                  alignment: Alignment.center,
                  child: (photoUrl != null && photoUrl.isNotEmpty)
                      ? Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.network(
                              photoUrl,
                              width: double.infinity,
                              height: 240,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => const Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.verified_user_rounded, size: 42, color: AppColors.emerald),
                                  SizedBox(height: 8),
                                  Text('Presensi terverifikasi', style: TextStyle(fontWeight: FontWeight.w700)),
                                ],
                              ),
                            ),
                            Positioned(
                              right: 10,
                              bottom: 10,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                decoration: BoxDecoration(
                                  color: AppColors.charcoal.withValues(alpha: 0.82),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.fullscreen_rounded, size: 14, color: AppColors.lime),
                                    SizedBox(width: 4),
                                    Text('Layar Penuh', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        )
                      : const Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.verified_user_rounded, size: 42, color: AppColors.emerald),
                            SizedBox(height: 8),
                            Text('Presensi tercatat tanpa foto lampiran', style: TextStyle(fontSize: 12.5, color: AppColors.textMuted)),
                          ],
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _greeting() {
    final h = _now.hour;
    if (h < 11) return 'Selamat Pagi';
    if (h < 15) return 'Selamat Siang';
    if (h < 18) return 'Selamat Sore';
    return 'Selamat Malam';
  }

  String _formatDistance(double? meters) {
    if (meters == null) return 'GPS...';
    if (meters >= 1000) return '${(meters / 1000).toStringAsFixed(1)} km';
    return '${meters.round()} m';
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: AppLoadingIndicator());

    final student = ApiService.asMap(_user?['student']);
    final schedule = ApiService.asMap(_todayData?['schedule']);
    final attendance = ApiService.asMap(_todayData?['attendance']);
    final hasIn = _todayData?['has_checked_in'] == true;
    final hasOut = _todayData?['has_checked_out'] == true;
    final isDone = hasIn && hasOut;

    final userName = (_user?['name']?.toString() ?? '').trim().isEmpty ? 'Siswa PKL' : _user!['name'].toString().trim();
    final studentGender = student?['gender']?.toString();

    final officeLat = ApiService.asDouble(schedule?['latitude']);
    final officeLng = ApiService.asDouble(schedule?['longitude']);
    final radiusMeters = ApiService.asDouble(schedule?['radius_meters']) ?? 100.0;
    double? dist;
    if (_position != null && officeLat != null && officeLng != null) {
      dist = Geolocator.distanceBetween(_position!.latitude, _position!.longitude, officeLat, officeLng);
    }
    final isWithin = dist != null && dist <= radiusMeters;

    const dayNames = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
    const monthNames = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
    final stripDays = List.generate(7, (i) => _now.subtract(Duration(days: 3 - i)));
    final windowErr = isDone ? null : _scheduleWindowError(isCheckOut: hasIn, schedule: schedule);
    final checkOutTimeLabel = _shortTime(schedule?['check_out_start']?.toString(), '16:00');
    final checkInTimeLabel = _shortTime(schedule?['check_in_start']?.toString(), '07:00');

    return CharacterRefreshIndicator(
      onRefresh: () => _loadAll(showFullLoader: false),
      child: MobileMaxWidth(
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 32),
          children: [
            // ================================================================
            // 1. ELECTRIC ROYAL BLUE HEADER + 7-DAY STRIP
            // ================================================================
            AppBlueHeader(
              borderRadius: 30,
              padding: EdgeInsets.fromLTRB(16, MediaQuery.paddingOf(context).top + 14, 16, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            UserAvatarView(
                              size: 46,
                              gender: studentGender,
                              borderColor: AppColors.lime,
                              borderWidth: 2.2,
                              onTap: () => showAvatarPickerSheet(context, gender: studentGender),
                            ),
                            const SizedBox(width: 11),
                            Expanded(
                              child: BouncyTap(
                                onTap: () => _pushScreen(const ProfileScreen()),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _greeting(),
                                      style: const TextStyle(color: AppColors.lime, fontSize: 10.5, fontWeight: FontWeight.w800, letterSpacing: 0.2),
                                    ),
                                    Text(
                                      userName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 15, letterSpacing: -0.2),
                                    ),
                                    Text(
                                      student?['school']?.toString() ?? 'Peserta PKL',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(color: AppColors.surfaceSoft, fontSize: 11.5, fontWeight: FontWeight.w500),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: AppColors.primaryChip,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _BlueHeaderIcon(
                              onTap: _refreshingLocation ? null : () => _fetchLocation(showErrors: true),
                              child: _refreshingLocation
                                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                                  : const Icon(Icons.refresh_rounded, color: Colors.white, size: 18),
                            ),
                            const SizedBox(width: 4),
                            _BlueHeaderIcon(
                              onTap: _openMapScreen,
                              child: const Icon(Icons.location_on_rounded, color: AppColors.lime, size: 18),
                            ),
                            const SizedBox(width: 4),
                            _BlueHeaderIcon(
                              onTap: _openNotificationsSheet,
                              child: Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  const Icon(Icons.notifications_rounded, color: Colors.white, size: 18),
                                  if (_unreadNotifs > 0)
                                    Positioned(
                                      right: -2,
                                      top: -2,
                                      child: Container(
                                        width: 8,
                                        height: 8,
                                        decoration: const BoxDecoration(
                                          color: AppColors.rose,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Kalender PKL',
                        style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800, letterSpacing: -0.3),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                        decoration: BoxDecoration(
                          color: AppColors.primaryChip,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '${monthNames[_now.month - 1]} ${_now.year}',
                          style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 11),

                  // 7-Day Vertical Pill Calendar Strip
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: stripDays.map((d) {
                      final isToday = d.day == _now.day && d.month == _now.month;
                      return Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 3),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 7),
                            decoration: BoxDecoration(
                              color: isToday ? AppColors.lime : AppColors.primaryTile,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Column(
                              children: [
                                Text(
                                  dayNames[d.weekday - 1],
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: isToday ? AppColors.charcoal : Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 5),
                                Container(
                                  width: 26,
                                  height: 26,
                                  decoration: BoxDecoration(
                                    color: isToday ? AppColors.limeSoft : Colors.transparent,
                                    shape: BoxShape.circle,
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    '${d.day}',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w800,
                                      color: isToday ? AppColors.charcoal : Colors.white,
                                      fontFeatures: const [FontFeature.tabularFigures()],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // ================================================================
            // 2. HORIZONTAL WHITE PILL MENU STRIP
            // ================================================================
            SizedBox(
              height: 42,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  BouncyTap(
                    onTap: _openMapScreen,
                    child: Container(
                      width: 42,
                      height: 42,
                      decoration: const BoxDecoration(
                        color: AppColors.lime,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.my_location_rounded, color: AppColors.charcoal, size: 19),
                    ),
                  ),
                  const SizedBox(width: 8),
                  _QuickPill(label: 'Riwayat', icon: Icons.bar_chart_rounded, onTap: () => _pushScreen(const AttendanceHistoryScreen(asPushedPage: true))),
                  const SizedBox(width: 8),
                  _QuickPill(label: 'Jurnal', icon: Icons.menu_book_rounded, onTap: () => widget.onSelectTab(1)),
                  const SizedBox(width: 8),
                  _QuickPill(label: 'Izin', icon: Icons.event_note_rounded, onTap: () => _pushScreen(const LeaveScreen())),
                  const SizedBox(width: 8),
                  _QuickPill(label: 'Tagihan', icon: Icons.payments_outlined, onTap: () => _pushScreen(const PaymentsScreen())),
                  const SizedBox(width: 8),
                  _QuickPill(label: 'Testimoni', icon: Icons.star_outline_rounded, onTap: () => _pushScreen(const TestimonialScreen())),
                  const SizedBox(width: 8),
                  _QuickPill(label: 'Proyek', icon: Icons.folder_outlined, onTap: () => _pushScreen(ProjectsScreen(readOnly: widget.isAlumni))),
                  const SizedBox(width: 8),
                  _QuickPill(label: 'Profil', icon: Icons.person_outline_rounded, onTap: () => _pushScreen(const ProfileScreen())),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // ================================================================
            // 3. ACID-LIME FRAMED HERO ATTENDANCE SCOREBOARD CARD
            // ================================================================
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: FadeSlideIn(
                delayMs: 30,
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.lime,
                    borderRadius: BorderRadius.circular(28),
                  ),
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(6, 2, 6, 12),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Presensi Hari Ini',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900, color: AppColors.charcoal, letterSpacing: -0.3),
                                  ),
                                  const SizedBox(height: 1),
                                  Text(
                                    'Shift ${schedule?['check_in_start'] ?? '07:00'} – ${schedule?['check_out_start'] ?? '16:00'} WIB',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.charcoal),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                              decoration: BoxDecoration(
                                color: AppColors.charcoal,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    isDone ? 'Selesai' : (hasIn ? 'Aktif' : 'Belum Absen'),
                                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Colors.white),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(22),
                        ),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Flexible(
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 28,
                                        height: 28,
                                        decoration: const BoxDecoration(color: AppColors.surfaceSoft, shape: BoxShape.circle),
                                        child: const Icon(Icons.business_rounded, color: AppColors.primary, size: 15),
                                      ),
                                      const SizedBox(width: 8),
                                      Flexible(
                                        child: Text(
                                          schedule?['name']?.toString() ?? 'Griyasoft HQ',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: AppColors.charcoal),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                BouncyTap(
                                  onTap: _openMapScreen,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                    decoration: BoxDecoration(
                                      color: dist == null
                                          ? AppColors.surfaceSecondary
                                          : (isWithin ? AppColors.emeraldSoft : AppColors.roseSoft),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      dist == null ? 'GPS...' : '${isWithin ? "Valid" : "Di Luar"} · ${_formatDistance(dist)}',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                        color: dist == null ? AppColors.textMuted : (isWithin ? AppColors.emerald : AppColors.rose),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 16),

                            // Isolated live clock widget (rebuilds only digits every 1s, never the full Dashboard)
                            _LiveScoreboardClock(serverOffset: _serverOffset),

                            const SizedBox(height: 16),
                            const Divider(height: 1),
                            const SizedBox(height: 14),

                            Row(
                              children: [
                                Expanded(
                                  child: _AttendancePreviewTile(
                                    label: 'Masuk',
                                    tag: 'IN',
                                    time: attendance?['check_in_time']?.toString() ?? '--:--',
                                    distance: attendance?['check_in_distance'] != null ? '${attendance!['check_in_distance']} m' : null,
                                    photoUrl: attendance?['check_in_photo_url']?.toString(),
                                    done: hasIn,
                                    accent: AppColors.emerald,
                                    onTap: hasIn
                                        ? () => _showPhotoPreview(
                                              title: 'Preview Absen Masuk',
                                              time: attendance?['check_in_time']?.toString() ?? '-',
                                              distance: attendance?['check_in_distance'] != null ? '${attendance!['check_in_distance']} m dari kantor' : 'Tercatat di sistem',
                                              photoUrl: attendance?['check_in_photo_url']?.toString(),
                                            )
                                        : triggerCheckAction,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: _AttendancePreviewTile(
                                    label: 'Pulang',
                                    tag: 'OUT',
                                    time: attendance?['check_out_time']?.toString() ?? '--:--',
                                    distance: attendance?['check_out_distance'] != null ? '${attendance!['check_out_distance']} m' : null,
                                    photoUrl: attendance?['check_out_photo_url']?.toString(),
                                    done: hasOut,
                                    accent: AppColors.primary,
                                    onTap: hasOut
                                        ? () => _showPhotoPreview(
                                              title: 'Preview Absen Pulang',
                                              time: attendance?['check_out_time']?.toString() ?? '-',
                                              distance: attendance?['check_out_distance'] != null ? '${attendance!['check_out_distance']} m dari kantor' : 'Tercatat di sistem',
                                              photoUrl: attendance?['check_out_photo_url']?.toString(),
                                            )
                                        : (hasIn ? triggerCheckAction : null),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 12),

                      if (widget.isAlumni) ...[
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceSoft,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: const Row(
                            children: [
                              Icon(Icons.school_rounded, color: AppColors.primary, size: 20),
                              SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Kamu sudah berstatus Alumni PKL. Akses absen ditutup, namun Riwayat, Jurnal, Tagihan & Testimoni tetap bisa dibuka.',
                                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.charcoal, height: 1.35),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],

                      AppPrimaryPillButton(
                        height: 52,
                        label: widget.isAlumni
                            ? 'Status Alumni · Absen Ditutup'
                            : (_submitting
                                ? 'Mengirim presensi...'
                                : (isDone
                                    ? 'Presensi Hari Ini Selesai'
                                    : (windowErr != null
                                        ? (hasIn
                                            ? 'Pulang Dibuka $checkOutTimeLabel WIB'
                                            : (windowErr.contains('berakhir')
                                                ? 'Absen Masuk Ditutup'
                                                : 'Masuk Dibuka $checkInTimeLabel WIB'))
                                        : (hasIn ? 'Absen Pulang Sekarang' : 'Absen Masuk Sekarang')))),
                        icon: widget.isAlumni
                            ? Icons.school_rounded
                            : (isDone
                                ? Icons.check_rounded
                                : (windowErr != null ? Icons.schedule_rounded : Icons.camera_alt_rounded)),
                        loading: _submitting,
                        disabled: widget.isAlumni || isDone,
                        onTap: triggerCheckAction,
                      ),
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(height: 16),

            // ================================================================
            // 4. CONDITIONAL UNPAID BILLING ALERT BANNER
            // ================================================================
            if (_unpaidCount > 0) ...[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: FadeSlideIn(
                  delayMs: 60,
                  child: BouncyTap(
                    onTap: () => _pushScreen(const PaymentsScreen()),
                    scaleDown: 0.98,
                    child: Container(
                      padding: const EdgeInsets.all(15),
                      decoration: BoxDecoration(
                        color: AppColors.roseSoft,
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(color: AppColors.rose, borderRadius: BorderRadius.circular(13)),
                            child: const Icon(Icons.receipt_long_rounded, color: Colors.white, size: 21),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Tagihan Belum Lunas',
                                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: AppColors.rose),
                                ),
                                Text(
                                  'Anda memiliki $_unpaidCount tagihan yang belum dikonfirmasi.',
                                  style: const TextStyle(fontSize: 11.5, color: AppColors.charcoal),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                            decoration: BoxDecoration(color: AppColors.rose, borderRadius: BorderRadius.circular(999)),
                            child: const Text('Lihat', style: TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w800)),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],

            // ================================================================
            // 5. DAILY JOURNAL + TESTIMONIAL CARDS WITH MINI HUMAN CHARACTERS
            // ================================================================
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: FadeSlideIn(
                delayMs: 100,
                child: Column(
                  children: [
                    BouncyTap(
                      onTap: () => _pushScreen(const JournalScreen()),
                      scaleDown: 0.98,
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 54,
                              height: 54,
                              padding: const EdgeInsets.all(5),
                              decoration: BoxDecoration(
                                color: _hasTodayJournal ? AppColors.limeSoft : AppColors.surfaceSoft,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: const CharacterIllustration(
                                assetPath: 'assets/characters/journal_notes.svg',
                                onBlueSurface: false,
                                fallbackIcon: Icons.edit_note_rounded,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      if (_hasTodayJournal) ...[
                                        const Icon(Icons.check_circle_rounded, size: 15, color: AppColors.emerald),
                                        const SizedBox(width: 4),
                                      ],
                                      Flexible(
                                        child: Text(
                                          _hasTodayJournal ? 'Jurnal Hari Ini Tercatat' : 'Tulis Jurnal PKL Hari Ini',
                                          style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: AppColors.charcoal),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '$_journalsCount catatan logbook tersimpan',
                                    style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              width: 36,
                              height: 36,
                              decoration: const BoxDecoration(color: AppColors.charcoal, shape: BoxShape.circle),
                              child: const Icon(Icons.arrow_forward_rounded, color: AppColors.lime, size: 18),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    BouncyTap(
                      onTap: () => _pushScreen(const TestimonialScreen()),
                      scaleDown: 0.98,
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 54,
                              height: 54,
                              padding: const EdgeInsets.all(5),
                              decoration: BoxDecoration(
                                color: AppColors.amberSoft,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: const CharacterIllustration(
                                assetPath: 'assets/characters/testimonial.svg',
                                onBlueSurface: false,
                                fallbackIcon: Icons.star_rounded,
                              ),
                            ),
                            const SizedBox(width: 12),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Bagikan Pengalaman Anda!',
                                    style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: AppColors.charcoal),
                                  ),
                                  SizedBox(height: 2),
                                  Text(
                                    'Kesan PKL sangat berharga bagi adik kelas',
                                    style: TextStyle(fontSize: 11.5, color: AppColors.textMuted),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              decoration: BoxDecoration(color: AppColors.charcoal, borderRadius: BorderRadius.circular(999)),
                              child: const Text('Testimoni', style: TextStyle(color: AppColors.lime, fontSize: 11.5, fontWeight: FontWeight.w800)),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BlueHeaderIcon extends StatelessWidget {
  const _BlueHeaderIcon({required this.onTap, required this.child});
  final VoidCallback? onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return BouncyTap(
      onTap: onTap,
      child: Container(
        width: 34,
        height: 34,
        decoration: const BoxDecoration(color: AppColors.primaryTile, shape: BoxShape.circle),
        alignment: Alignment.center,
        child: child,
      ),
    );
  }
}

class _QuickPill extends StatelessWidget {
  const _QuickPill({required this.label, required this.icon, required this.onTap});
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return BouncyTap(
      onTap: onTap,
      scaleDown: 0.94,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: AppColors.primary),
            const SizedBox(width: 6),
            Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.charcoal)),
          ],
        ),
      ),
    );
  }
}

class _ScoreDigitBox extends StatelessWidget {
  const _ScoreDigitBox({required this.digits, this.muted = false});
  final String digits;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 18),
      decoration: BoxDecoration(
        color: muted ? AppColors.canvas : AppColors.lime,
        borderRadius: BorderRadius.circular(20),
      ),
      alignment: Alignment.center,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          digits,
          style: const TextStyle(
            fontSize: 34,
            height: 1.05,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.0,
            color: AppColors.charcoal,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
      ),
    );
  }
}

class _AttendancePreviewTile extends StatelessWidget {
  const _AttendancePreviewTile({
    required this.label,
    required this.tag,
    required this.time,
    this.distance,
    this.photoUrl,
    required this.done,
    required this.accent,
    this.onTap,
  });

  final String label;
  final String tag;
  final String time;
  final String? distance;
  final String? photoUrl;
  final bool done;
  final Color accent;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final hasPhoto = photoUrl != null && photoUrl!.isNotEmpty;
    return BouncyTap(
      onTap: onTap,
      scaleDown: 0.96,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppColors.canvas,
          borderRadius: BorderRadius.circular(15),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Container(
                width: 38,
                height: 38,
                color: done ? AppColors.emeraldSoft : Colors.white,
                alignment: Alignment.center,
                child: hasPhoto
                    ? Image.network(
                        photoUrl!,
                        width: 38,
                        height: 38,
                        cacheWidth: 120,
                        gaplessPlayback: true,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Icon(Icons.verified_rounded, color: accent, size: 20),
                      )
                    : Icon(
                        done ? Icons.verified_rounded : Icons.camera_alt_outlined,
                        color: done ? accent : AppColors.textMuted,
                        size: 18,
                      ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.textMuted),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                        decoration: BoxDecoration(
                          color: done ? accent : AppColors.surfaceSecondary,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          tag,
                          style: TextStyle(fontSize: 8.5, fontWeight: FontWeight.w800, color: done ? Colors.white : AppColors.textMuted),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 1),
                  Text(
                    time,
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w900,
                      color: AppColors.charcoal,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                  Text(
                    done ? (distance ?? 'Lihat foto') : 'Belum absen',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: done ? accent : AppColors.textMuted),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Isolated 1-second server-synced digital clock so DashboardScreen doesn't rebuild 60x/min.
class _LiveScoreboardClock extends StatefulWidget {
  const _LiveScoreboardClock({required this.serverOffset});
  final Duration serverOffset;

  @override
  State<_LiveScoreboardClock> createState() => _LiveScoreboardClockState();
}

class _LiveScoreboardClockState extends State<_LiveScoreboardClock> {
  late DateTime _tick;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _tick = DateTime.now().add(widget.serverOffset);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() => _tick = DateTime.now().add(widget.serverOffset));
      }
    });
  }

  @override
  void didUpdateWidget(covariant _LiveScoreboardClock oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.serverOffset != widget.serverOffset) {
      _tick = DateTime.now().add(widget.serverOffset);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hh = _tick.hour.toString().padLeft(2, '0');
    final mm = _tick.minute.toString().padLeft(2, '0');
    final ss = _tick.second.toString().padLeft(2, '0');

    return RepaintBoundary(
      child: Row(
        children: [
          Expanded(child: _ScoreDigitBox(digits: hh)),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 6),
            child: Text(':', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: AppColors.charcoal)),
          ),
          Expanded(child: _ScoreDigitBox(digits: mm)),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 6),
            child: Text(':', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: AppColors.charcoal)),
          ),
          Expanded(child: _ScoreDigitBox(digits: ss, muted: true)),
        ],
      ),
    );
  }
}
