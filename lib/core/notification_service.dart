import 'dart:typed_data' show Int64List;
import 'dart:ui' show Color;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart' show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/services.dart' show HapticFeedback;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import 'api_service.dart';

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  // Versioned Android channels so custom sound & vibration take effect cleanly
  // (Android locks channel sound/vibration after first creation).
  static const _channelSuccessId = 'griyasoft_success_v3';
  static const _channelSuccessName = 'Notifikasi Griyasoft';
  static const _channelSuccessDesc = 'Notifikasi sukses presensi, verifikasi jurnal, & pembayaran';

  static const _channelReminderId = 'griyasoft_reminder_v3';
  static const _channelReminderName = 'Pengingat Presensi';
  static const _channelReminderDesc = 'Pengingat 10 menit sebelum batas absen masuk & jam pulang';

  static const _channelMissedId = 'griyasoft_missed_v3';
  static const _channelMissedName = 'Pengingat Lupa Absen';
  static const _channelMissedDesc = 'Pengingat jika belum absen masuk atau absen pulang';

  static const _lastNotifKey = 'gs_last_seen_notif_id';
  static const _soundEnabledKey = 'gs_notif_sound_enabled';
  static const _smallIcon = 'ic_stat_griyasoft';

  static final Int64List _vibSuccess = Int64List.fromList([0, 180, 90, 180]);
  static final Int64List _vibReminder = Int64List.fromList([0, 250, 120, 250]);
  static final Int64List _vibMissed = Int64List.fromList([0, 300, 100, 300, 100, 300]);

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  final FlutterSecureStorage _storage = const FlutterSecureStorage();
  AudioPlayer? _audioPlayer;
  bool _initialized = false;
  bool _permissionRequested = false;
  bool? _soundEnabledCache;

  bool get _isAndroid => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<bool> isSoundEnabled() async {
    if (_soundEnabledCache != null) return _soundEnabledCache!;
    try {
      final raw = await _storage.read(key: _soundEnabledKey);
      _soundEnabledCache = raw == null ? true : raw == '1';
    } catch (_) {
      _soundEnabledCache = true;
    }
    return _soundEnabledCache!;
  }

  Future<void> setSoundEnabled(bool enabled) async {
    _soundEnabledCache = enabled;
    try {
      await _storage.write(key: _soundEnabledKey, value: enabled ? '1' : '0');
    } catch (_) {}
  }

  Future<void> _playAsset(String fileName) async {
    final enabled = await isSoundEnabled();
    if (!enabled) return;
    try {
      _audioPlayer ??= AudioPlayer()..setReleaseMode(ReleaseMode.stop);
      await _audioPlayer!.stop();
      await _audioPlayer!.play(AssetSource('audio/$fileName'));
    } catch (_) {}
  }

  Future<void> playAbsenOnTime() async {
    HapticFeedback.mediumImpact();
    await _playAsset('absen_ontime.mp3');
  }

  Future<void> playAbsenLate() async {
    HapticFeedback.heavyImpact();
    await _playAsset('absen_late.mp3');
  }

  Future<void> playSuccess() async {
    HapticFeedback.lightImpact();
    await _playAsset('notif_success.mp3');
  }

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
          AndroidNotificationChannel(
            _channelSuccessId,
            _channelSuccessName,
            description: _channelSuccessDesc,
            importance: Importance.max,
            playSound: true,
            sound: const RawResourceAndroidNotificationSound('notif_success'),
            enableVibration: true,
            vibrationPattern: _vibSuccess,
            showBadge: true,
          ),
        );
        await androidImpl?.createNotificationChannel(
          AndroidNotificationChannel(
            _channelReminderId,
            _channelReminderName,
            description: _channelReminderDesc,
            importance: Importance.max,
            playSound: true,
            sound: const RawResourceAndroidNotificationSound('reminder_absen'),
            enableVibration: true,
            vibrationPattern: _vibReminder,
            showBadge: true,
          ),
        );
        await androidImpl?.createNotificationChannel(
          AndroidNotificationChannel(
            _channelMissedId,
            _channelMissedName,
            description: _channelMissedDesc,
            importance: Importance.max,
            playSound: true,
            sound: const RawResourceAndroidNotificationSound('reminder_missed'),
            enableVibration: true,
            vibrationPattern: _vibMissed,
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

  NotificationDetails _details({
    required String title,
    required String body,
    String channelId = _channelSuccessId,
    String channelName = _channelSuccessName,
    String channelDesc = _channelSuccessDesc,
    String soundName = 'notif_success',
    Int64List? vibrationPattern,
    bool playSound = true,
  }) {
    return NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        channelName,
        channelDescription: channelDesc,
        importance: Importance.max,
        priority: Priority.max,
        playSound: playSound,
        sound: playSound ? RawResourceAndroidNotificationSound(soundName) : null,
        enableVibration: true,
        vibrationPattern: vibrationPattern ?? _vibSuccess,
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
    final soundOn = await isSoundEnabled();
    try {
      await _plugin.show(
        id,
        title,
        body,
        _details(
          title: title,
          body: body,
          playSound: soundOn,
        ),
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
      await _plugin.cancel(1003);
      await _plugin.cancel(1004);

      final soundOn = await isSoundEnabled();
      final lateAfter = _parseHourMinute(schedule?['late_after']?.toString()) ?? (8, 0);
      final checkOutStart = _parseHourMinute(schedule?['check_out_start']?.toString()) ?? (17, 0);

      final inReminder = _minusMinutes(lateAfter.$1, lateAfter.$2, 10);
      final outReminder = _minusMinutes(checkOutStart.$1, checkOutStart.$2, 10);
      final inMissed = _plusMinutes(lateAfter.$1, lateAfter.$2, 15);
      final outMissed = _plusMinutes(checkOutStart.$1, checkOutStart.$2, 30);

      final nextIn = _nextOccurrence(inReminder.$1, inReminder.$2, skipToday: hasCheckedIn);
      const inTitle = '10 Menit Lagi Batas Absen Masuk!';
      const inBody = 'Segera buka Griyasoft dan lakukan absen masuk sebelum terlambat.';
      await _plugin.zonedSchedule(
        1001,
        inTitle,
        inBody,
        nextIn,
        _details(
          title: inTitle,
          body: inBody,
          channelId: _channelReminderId,
          channelName: _channelReminderName,
          channelDesc: _channelReminderDesc,
          soundName: 'reminder_absen',
          vibrationPattern: _vibReminder,
          playSound: soundOn,
        ),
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
        _details(
          title: outTitle,
          body: outBody,
          channelId: _channelReminderId,
          channelName: _channelReminderName,
          channelDesc: _channelReminderDesc,
          soundName: 'reminder_absen',
          vibrationPattern: _vibReminder,
          playSound: soundOn,
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time,
      );

      final nextInMissed = _nextOccurrence(inMissed.$1, inMissed.$2, skipToday: hasCheckedIn);
      const inMissedTitle = 'Kamu Belum Absen Masuk!';
      const inMissedBody = 'Batas jam masuk sudah lewat. Segera lakukan absen masuk di Griyasoft.';
      await _plugin.zonedSchedule(
        1003,
        inMissedTitle,
        inMissedBody,
        nextInMissed,
        _details(
          title: inMissedTitle,
          body: inMissedBody,
          channelId: _channelMissedId,
          channelName: _channelMissedName,
          channelDesc: _channelMissedDesc,
          soundName: 'reminder_missed',
          vibrationPattern: _vibMissed,
          playSound: soundOn,
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time,
      );

      final nextOutMissed = _nextOccurrence(outMissed.$1, outMissed.$2, skipToday: hasCheckedOut);
      const outMissedTitle = 'Jangan Lupa Absen Pulang!';
      const outMissedBody = 'Jam pulang sudah lewat dan kamu belum tercatat absen pulang hari ini.';
      await _plugin.zonedSchedule(
        1004,
        outMissedTitle,
        outMissedBody,
        nextOutMissed,
        _details(
          title: outMissedTitle,
          body: outMissedBody,
          channelId: _channelMissedId,
          channelName: _channelMissedName,
          channelDesc: _channelMissedDesc,
          soundName: 'reminder_missed',
          vibrationPattern: _vibMissed,
          playSound: soundOn,
        ),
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

  (int, int) _plusMinutes(int hour, int minute, int plus) {
    var total = hour * 60 + minute + plus;
    total %= 24 * 60;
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
