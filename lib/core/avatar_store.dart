import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AvatarPreset {
  const AvatarPreset({
    required this.id,
    required this.name,
    required this.assetPath,
    required this.isFemale,
  });

  final String id;
  final String name;
  final String assetPath;
  final bool isFemale;
}

class AvatarSelection {
  const AvatarSelection({
    this.presetId,
    this.customPhotoBytes,
    this.userGender,
  });

  final String? presetId;
  final Uint8List? customPhotoBytes;
  final String? userGender;

  bool get isFemaleDefault => (userGender ?? '').toUpperCase().contains('PEREMPUAN');

  AvatarPreset get effectivePreset {
    if (presetId != null) {
      for (final p in AvatarStore.presets) {
        if (p.id == presetId) return p;
      }
    }
    return isFemaleDefault ? AvatarStore.defaultFemale : AvatarStore.defaultMale;
  }

  bool get isCustomized => presetId != null || customPhotoBytes != null;

  AvatarSelection copyWith({
    String? presetId,
    bool clearPreset = false,
    Uint8List? customPhotoBytes,
    bool clearCustomPhoto = false,
    String? userGender,
  }) {
    return AvatarSelection(
      presetId: clearPreset ? null : (presetId ?? this.presetId),
      customPhotoBytes: clearCustomPhoto ? null : (customPhotoBytes ?? this.customPhotoBytes),
      userGender: userGender ?? this.userGender,
    );
  }
}

/// Manages open-source male/female SVG face avatars (Adventurer CC BY 4.0)
/// and optional user-uploaded profile photo, synced across Profile, Dashboard,
/// Settings, and the spinning pull-to-refresh character head.
class AvatarStore {
  AvatarStore._();
  static final AvatarStore instance = AvatarStore._();

  static const _presetKey = 'gs_avatar_preset';
  static const _photoKey = 'gs_avatar_photo_b64';
  static const _genderKey = 'gs_user_gender';

  static const AvatarPreset defaultMale = AvatarPreset(
    id: 'male_1',
    name: 'Rafi',
    assetPath: 'assets/avatars/male_1.svg',
    isFemale: false,
  );

  static const AvatarPreset defaultFemale = AvatarPreset(
    id: 'female_1',
    name: 'Aisyah',
    assetPath: 'assets/avatars/female_1.svg',
    isFemale: true,
  );

  static const List<AvatarPreset> presets = [
    defaultMale,
    AvatarPreset(id: 'male_2', name: 'Raka', assetPath: 'assets/avatars/male_2.svg', isFemale: false),
    AvatarPreset(id: 'male_3', name: 'Bagas', assetPath: 'assets/avatars/male_3.svg', isFemale: false),
    AvatarPreset(id: 'male_4', name: 'Dimas', assetPath: 'assets/avatars/male_4.svg', isFemale: false),
    defaultFemale,
    AvatarPreset(id: 'female_2', name: 'Nadia', assetPath: 'assets/avatars/female_2.svg', isFemale: true),
    AvatarPreset(id: 'female_3', name: 'Salsa', assetPath: 'assets/avatars/female_3.svg', isFemale: true),
    AvatarPreset(id: 'female_4', name: 'Tari', assetPath: 'assets/avatars/female_4.svg', isFemale: true),
  ];

  final FlutterSecureStorage _storage = const FlutterSecureStorage();
  final ValueNotifier<AvatarSelection> notifier = ValueNotifier(const AvatarSelection());

  final Map<String, String> _fullSvgCache = {};
  final Map<String, String> _headSvgCache = {};
  final Map<String, Future<String?>> _inFlightLoads = {};
  bool _loaded = false;

  Future<void> load() async {
    if (!_loaded) {
      _loaded = true;
      try {
        final values = await Future.wait([
          _storage.read(key: _presetKey),
          _storage.read(key: _photoKey),
          _storage.read(key: _genderKey),
        ]);
        final presetId = values[0];
        final photoB64 = values[1];
        final gender = values[2];
        Uint8List? bytes;
        if (photoB64 != null && photoB64.isNotEmpty) {
          try {
            bytes = base64Decode(photoB64);
          } catch (_) {}
        }
        notifier.value = AvatarSelection(
          presetId: (presetId != null && presetId.isNotEmpty) ? presetId : null,
          customPhotoBytes: bytes,
          userGender: gender,
        );
      } catch (_) {}
    }
    await precacheAll();
  }

  Future<void> precacheAll() async {
    await Future.wait(presets.map((p) => getFullSvg(p.assetPath)));
  }

  Future<String?> getFullSvg(String assetPath) {
    final cached = _fullSvgCache[assetPath];
    if (cached != null) return Future.value(cached);
    final pending = _inFlightLoads[assetPath];
    if (pending != null) return pending;

    final future = () async {
      try {
        final raw = await rootBundle.loadString(assetPath);
        final cleaned = _sanitizeSvg(raw);
        _fullSvgCache[assetPath] = cleaned;
        _headSvgCache[assetPath] = _extractHeadOnly(cleaned);
        return cleaned;
      } catch (_) {
        return null;
      } finally {
        _inFlightLoads.remove(assetPath);
      }
    }();
    _inFlightLoads[assetPath] = future;
    return future;
  }

  String? getCachedFullSvg(String assetPath) => _fullSvgCache[assetPath];

  String? getCachedHeadSvg(String assetPath) {
    final cached = _headSvgCache[assetPath];
    if (cached != null) return cached;
    final full = _fullSvgCache[assetPath];
    if (full != null) {
      final head = _extractHeadOnly(full);
      _headSvgCache[assetPath] = head;
      return head;
    }
    return null;
  }

  static String _sanitizeSvg(String raw) {
    return raw
        .replaceAll(RegExp(r'<metadata[\s\S]*?</metadata>', caseSensitive: false), '')
        .replaceAll(RegExp(r'<mask[^>]*>[\s\S]*?</mask>', caseSensitive: false), '')
        .replaceAll(RegExp(r'\s*mask="url\(#viewboxMask\)"', caseSensitive: false), '');
  }

  static String _extractHeadOnly(String raw) {
    var out = _sanitizeSvg(raw)
        .replaceAll(RegExp(r'<rect[^>]*width="762"[^>]*height="762"[^>]*/?>', caseSensitive: false), '')
        .replaceAll('viewBox="0 0 762 762"', 'viewBox="60 75 642 665"');
    return out;
  }

  Future<void> setGender(String? gender) async {
    if (gender == null || gender.trim().isEmpty) return;
    final normalized = gender.trim().toUpperCase();
    if (notifier.value.userGender == normalized) return;
    notifier.value = notifier.value.copyWith(userGender: normalized);
    try {
      await _storage.write(key: _genderKey, value: normalized);
    } catch (_) {}
  }

  Future<void> selectPreset(String presetId) async {
    notifier.value = notifier.value.copyWith(
      presetId: presetId,
      clearCustomPhoto: true,
    );
    try {
      await _storage.write(key: _presetKey, value: presetId);
      await _storage.delete(key: _photoKey);
    } catch (_) {}
  }

  Future<void> setCustomPhoto(Uint8List bytes) async {
    notifier.value = notifier.value.copyWith(
      customPhotoBytes: bytes,
      clearPreset: true,
    );
    try {
      await _storage.write(key: _photoKey, value: base64Encode(bytes));
      await _storage.delete(key: _presetKey);
    } catch (_) {}
  }

  Future<void> resetToDefault() async {
    notifier.value = notifier.value.copyWith(
      clearPreset: true,
      clearCustomPhoto: true,
    );
    try {
      await _storage.delete(key: _presetKey);
      await _storage.delete(key: _photoKey);
    } catch (_) {}
  }

  Future<void> clearSession() async {
    notifier.value = const AvatarSelection();
    try {
      await _storage.delete(key: _presetKey);
      await _storage.delete(key: _photoKey);
      await _storage.delete(key: _genderKey);
    } catch (_) {}
  }
}
