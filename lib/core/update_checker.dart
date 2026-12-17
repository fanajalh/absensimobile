import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import 'api_service.dart';
import 'theme.dart';
import 'widgets.dart';

class AppVersionInfo {
  const AppVersionInfo({required this.versionName, required this.buildNumber});

  final String versionName;
  final int buildNumber;

  String get displayLabel => 'v$versionName (Build $buildNumber)';
}

/// Checks GitHub Releases `version.json` for newer Android APKs and opens the
/// direct `.apk` download URL in the external browser (Chrome) so installation
/// never gets stuck inside in-app permission/loading flows.
class UpdateChecker {
  UpdateChecker._();
  static final UpdateChecker instance = UpdateChecker._();

  static const MethodChannel _channel = MethodChannel('id.griyasoft.griyasoft_absensi/updater');
  static const String _envVersionUrl = String.fromEnvironment(
    'UPDATE_VERSION_URL',
    defaultValue: 'https://github.com/fanajalh/absensimobile/releases/latest/download/version.json',
  );
  static const String _envAppVersion = String.fromEnvironment('APP_VERSION', defaultValue: '1.0.0');
  static const int _envAppBuild = int.fromEnvironment('APP_BUILD', defaultValue: 1);

  bool _checkedThisSession = false;
  bool _checking = false;
  AppVersionInfo? _cachedLocalVersion;

  bool get isAndroidDevice => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  bool get isConfigured => _envVersionUrl.trim().isNotEmpty;

  Future<AppVersionInfo> getLocalVersion() async {
    if (_cachedLocalVersion != null) return _cachedLocalVersion!;
    if (isAndroidDevice) {
      try {
        final raw = await _channel.invokeMethod<dynamic>('getAppVersion');
        final map = ApiService.asMap(raw);
        if (map != null) {
          final name = (map['versionName']?.toString() ?? '').trim();
          final build = ApiService.asInt(map['buildNumber'], _envAppBuild);
          _cachedLocalVersion = AppVersionInfo(
            versionName: name.isEmpty ? _envAppVersion : name,
            buildNumber: build,
          );
          return _cachedLocalVersion!;
        }
      } catch (_) {}
    }
    _cachedLocalVersion = const AppVersionInfo(
      versionName: _envAppVersion,
      buildNumber: _envAppBuild,
    );
    return _cachedLocalVersion!;
  }

  static bool _isRemoteNewer({
    required AppVersionInfo local,
    required String remoteVersion,
    required int remoteBuild,
  }) {
    if (remoteBuild > local.buildNumber) return true;
    if (remoteBuild < local.buildNumber) return false;
    final lParts = local.versionName.split('.').map((s) => int.tryParse(s) ?? 0).toList();
    final rParts = remoteVersion.split('.').map((s) => int.tryParse(s) ?? 0).toList();
    final len = lParts.length > rParts.length ? lParts.length : rParts.length;
    for (var i = 0; i < len; i++) {
      final l = i < lParts.length ? lParts[i] : 0;
      final r = i < rParts.length ? rParts[i] : 0;
      if (r > l) return true;
      if (r < l) return false;
    }
    return false;
  }

  Future<bool> _openExternalUrl(String url) async {
    if (!isAndroidDevice) return false;
    try {
      final ok = await _channel.invokeMethod<bool>('openExternalUrl', {'url': url});
      return ok == true;
    } catch (_) {
      return false;
    }
  }

  Future<void> checkIfAvailable(BuildContext context, {bool silent = true}) async {
    if (_checking) return;
    if (silent && _checkedThisSession) return;

    if (!isAndroidDevice) {
      if (!silent && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Cek update APK hanya tersedia di aplikasi Android.')),
        );
      }
      return;
    }

    final versionUrl = _envVersionUrl.trim();
    if (versionUrl.isEmpty) {
      if (!silent && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('URL update belum diatur. Gunakan APK hasil build GitHub Actions.')),
        );
      }
      return;
    }

    _checking = true;
    if (silent) _checkedThisSession = true;

    try {
      final local = await getLocalVersion();
      final res = await http
          .get(
            Uri.parse(versionUrl),
            headers: const {
              'Accept': 'application/json',
              'Cache-Control': 'no-cache',
            },
          )
          .timeout(const Duration(seconds: 6));

      if (res.statusCode < 200 || res.statusCode >= 300) {
        if (!silent && context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Gagal mengecek update (HTTP ${res.statusCode}).')),
          );
        }
        return;
      }

      final data = ApiService.asMap(jsonDecode(res.body));
      if (data == null) return;

      final remoteVersion = (data['version']?.toString() ?? '').trim();
      final remoteBuild = ApiService.asInt(data['build_number']);
      final downloadUrl = (data['download_url']?.toString() ?? '').trim();
      final notes = (data['release_notes']?.toString() ?? '').trim();
      final sizeMb = (data['apk_size_mb']?.toString() ?? '').trim();

      if (remoteVersion.isEmpty || downloadUrl.isEmpty) return;

      final hasUpdate = _isRemoteNewer(
        local: local,
        remoteVersion: remoteVersion,
        remoteBuild: remoteBuild,
      );

      if (!context.mounted) return;
      if (!hasUpdate) {
        if (!silent) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Aplikasi sudah versi terbaru (${local.displayLabel}).'),
              backgroundColor: AppColors.emerald,
            ),
          );
        }
        return;
      }

      await _showUpdateSheet(
        context,
        local: local,
        remoteVersion: remoteVersion,
        remoteBuild: remoteBuild,
        downloadUrl: downloadUrl,
        notes: notes,
        sizeMb: sizeMb,
      );
    } catch (_) {
      if (!silent && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Tidak dapat terhubung ke server update. Periksa koneksi internet.')),
        );
      }
    } finally {
      _checking = false;
    }
  }

  Future<void> _showUpdateSheet(
    BuildContext context, {
    required AppVersionInfo local,
    required String remoteVersion,
    required int remoteBuild,
    required String downloadUrl,
    required String notes,
    required String sizeMb,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final bottomPad = MediaQuery.paddingOf(ctx).bottom;
        return Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: AppSpacing.maxContentWidth),
            child: Container(
              padding: EdgeInsets.fromLTRB(18, 12, 18, bottomPad > 0 ? bottomPad + 14 : 20),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 42,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.hairline,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration: const BoxDecoration(
                          color: AppColors.lime,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.system_update_rounded, color: AppColors.charcoal, size: 24),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Update APK Tersedia',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w900,
                                color: AppColors.charcoal,
                                letterSpacing: -0.3,
                              ),
                            ),
                            Text(
                              '${local.displayLabel} → v$remoteVersion ($remoteBuild)${sizeMb.isNotEmpty ? ' · $sizeMb MB' : ''}',
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceInput,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppColors.hairline),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'CATATAN PEMBARUAN',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textMuted,
                            letterSpacing: 0.4,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          notes.isEmpty
                              ? 'Versi terbaru Griyasoft PKL siap diunduh. Unduhan akan dibuka di browser HP agar instalasi lebih lancar.'
                              : notes,
                          maxLines: 6,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.charcoal,
                            height: 1.45,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  AppPrimaryPillButton(
                    label: 'Download APK di Browser',
                    icon: Icons.download_rounded,
                    onTap: () async {
                      final opened = await _openExternalUrl(downloadUrl);
                      if (!ctx.mounted) return;
                      Navigator.pop(ctx);
                      if (!opened && context.mounted) {
                        await Clipboard.setData(ClipboardData(text: downloadUrl));
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Browser tidak terbuka otomatis. Link APK sudah disalin!')),
                          );
                        }
                      }
                    },
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: BouncyTap(
                          onTap: () async {
                            await Clipboard.setData(ClipboardData(text: downloadUrl));
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Link download APK disalin.')),
                              );
                            }
                          },
                          child: Container(
                            height: 44,
                            decoration: BoxDecoration(
                              color: AppColors.surfaceSoft,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            alignment: Alignment.center,
                            child: const Text(
                              'Salin Link',
                              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: AppColors.primary),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: BouncyTap(
                          onTap: () => Navigator.pop(ctx),
                          child: Container(
                            height: 44,
                            decoration: BoxDecoration(
                              color: AppColors.surfaceSecondary,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            alignment: Alignment.center,
                            child: const Text(
                              'Nanti Saja',
                              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: AppColors.charcoal),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
