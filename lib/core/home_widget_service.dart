import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:home_widget/home_widget.dart';

import 'theme.dart';
import 'widgets.dart';

class HomeWidgetSnapshot {
  const HomeWidgetSnapshot({
    required this.hasCheckedIn,
    required this.hasCheckedOut,
    required this.hasTodayJournal,
    this.checkInTime,
    this.checkOutTime,
    this.journalsCount = 0,
  });

  final bool hasCheckedIn;
  final bool hasCheckedOut;
  final bool hasTodayJournal;
  final String? checkInTime;
  final String? checkOutTime;
  final int journalsCount;
}

class HomeWidgetService {
  HomeWidgetService._();
  static final HomeWidgetService instance = HomeWidgetService._();

  static const androidMainProvider = 'GriyasoftWidgetProvider';
  static const androidSmallProvider = 'GriyasoftSmallWidgetProvider';
  static const androidJournalProvider = 'GriyasoftJournalWidgetProvider';

  static const _size4x2 = Size(320, 152);
  static const _size2x2 = Size(152, 152);
  // 2.0x keeps 4x2 PNG at 640x304 (~760 KB ARGB_8888), strictly under Android's 1 MB Binder limit.
  static const double _renderPixelRatio = 2.0;

  HomeWidgetSnapshot? _lastSnapshot;
  bool _updating = false;

  Future<ui.Image?> _rasterizeSvg(
    String assetPath, {
    required bool onBlueSurface,
    int maxDim = 220,
  }) async {
    try {
      final raw = await CharacterIllustration.loadRawSvg(assetPath);
      if (raw == null || raw.isEmpty) return null;
      final tinted = CharacterIllustration.applyBrandTint(
        raw,
        onBlueSurface: onBlueSurface,
      );
      final pictureInfo = await vg.loadPicture(SvgStringLoader(tinted), null);
      try {
        final srcSize = pictureInfo.size;
        final srcW = srcSize.width > 0 ? srcSize.width : maxDim.toDouble();
        final srcH = srcSize.height > 0 ? srcSize.height : maxDim.toDouble();
        final scale = (maxDim / (srcW > srcH ? srcW : srcH)).clamp(0.1, 4.0);
        final outW = (srcW * scale).round().clamp(1, maxDim);
        final outH = (srcH * scale).round().clamp(1, maxDim);

        final recorder = ui.PictureRecorder();
        final canvas = Canvas(recorder);
        canvas.scale(outW / srcW, outH / srcH);
        canvas.drawPicture(pictureInfo.picture);
        final scaledPic = recorder.endRecording();
        try {
          return await scaledPic.toImage(outW, outH);
        } finally {
          scaledPic.dispose();
        }
      } finally {
        pictureInfo.picture.dispose();
      }
    } catch (e) {
      debugPrint('[HomeWidget] SVG rasterize failed ($assetPath): $e');
      return null;
    }
  }

  Future<bool> _renderAndSave({
    required Widget widget,
    required String key,
    required Size logicalSize,
  }) async {
    try {
      final wrapped = MediaQuery(
        data: MediaQueryData(
          size: logicalSize,
          devicePixelRatio: _renderPixelRatio,
          textScaler: TextScaler.noScaling,
        ),
        child: Theme(
          data: buildGriyasoftTheme(),
          child: SizedBox(
            width: logicalSize.width,
            height: logicalSize.height,
            child: widget,
          ),
        ),
      );
      final path = await HomeWidget.renderFlutterWidget(
        wrapped,
        key: key,
        logicalSize: logicalSize,
        pixelRatio: _renderPixelRatio,
      );
      // home_widget 0.7.0 does not await saveWidgetData internally; await it explicitly
      // so SharedPreferences is committed BEFORE AppWidgetProvider.onUpdate reads it.
      if (path is String && path.isNotEmpty) {
        await HomeWidget.saveWidgetData<String>(key, path);
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('[HomeWidget] Render/save failed ($key): $e');
      return false;
    }
  }

  Future<bool> refreshLastWidget() async {
    final snap = _lastSnapshot;
    if (snap == null) return false;
    return updateAttendanceWidget(
      hasCheckedIn: snap.hasCheckedIn,
      hasCheckedOut: snap.hasCheckedOut,
      hasTodayJournal: snap.hasTodayJournal,
      checkInTime: snap.checkInTime,
      checkOutTime: snap.checkOutTime,
      journalsCount: snap.journalsCount,
    );
  }

  Future<bool> requestPinWidget(String androidProviderName) async {
    if (kIsWeb) return false;
    try {
      final supported = await HomeWidget.isRequestPinWidgetSupported();
      if (supported != true) return false;
      await refreshLastWidget();
      await HomeWidget.requestPinWidget(androidName: androidProviderName);
      return true;
    } catch (e) {
      debugPrint('[HomeWidget] requestPinWidget failed: $e');
      return false;
    }
  }

  Future<bool> updateAttendanceWidget({
    required bool hasCheckedIn,
    required bool hasCheckedOut,
    required bool hasTodayJournal,
    String? checkInTime,
    String? checkOutTime,
    int journalsCount = 0,
  }) async {
    _lastSnapshot = HomeWidgetSnapshot(
      hasCheckedIn: hasCheckedIn,
      hasCheckedOut: hasCheckedOut,
      hasTodayJournal: hasTodayJournal,
      checkInTime: checkInTime,
      checkOutTime: checkOutTime,
      journalsCount: journalsCount,
    );
    if (kIsWeb || _updating) return false;
    _updating = true;

    ui.Image? mainCharImg;
    ui.Image? smallCharImg;
    ui.Image? journalCharImg;

    try {
      final stateAsset = _widgetAssetForState(hasCheckedIn, hasCheckedOut);
      mainCharImg = await _rasterizeSvg(stateAsset, onBlueSurface: false, maxDim: 200);
      smallCharImg = await _rasterizeSvg(stateAsset, onBlueSurface: true, maxDim: 200);
      journalCharImg = await _rasterizeSvg(
        'assets/characters/journal_notes.svg',
        onBlueSurface: false,
        maxDim: 200,
      );

      final okMain = await _renderAndSave(
        widget: GriyasoftHomeWidgetCard(
          hasCheckedIn: hasCheckedIn,
          hasCheckedOut: hasCheckedOut,
          hasTodayJournal: hasTodayJournal,
          checkInTime: checkInTime,
          checkOutTime: checkOutTime,
          preRenderedImage: mainCharImg,
        ),
        key: 'widget_image',
        logicalSize: _size4x2,
      );
      final okSmall = await _renderAndSave(
        widget: GriyasoftHomeWidgetSmallCard(
          hasCheckedIn: hasCheckedIn,
          hasCheckedOut: hasCheckedOut,
          checkInTime: checkInTime,
          preRenderedImage: smallCharImg,
        ),
        key: 'widget_image_small',
        logicalSize: _size2x2,
      );
      final okJournal = await _renderAndSave(
        widget: GriyasoftJournalWidgetCard(
          hasTodayJournal: hasTodayJournal,
          journalsCount: journalsCount,
          preRenderedImage: journalCharImg,
        ),
        key: 'widget_image_journal',
        logicalSize: _size4x2,
      );

      if (okMain) {
        await HomeWidget.updateWidget(androidName: androidMainProvider);
      }
      if (okSmall) {
        await HomeWidget.updateWidget(androidName: androidSmallProvider);
      }
      if (okJournal) {
        await HomeWidget.updateWidget(androidName: androidJournalProvider);
      }
      return okMain || okSmall || okJournal;
    } catch (e) {
      debugPrint('[HomeWidget] updateAttendanceWidget failed: $e');
      return false;
    } finally {
      mainCharImg?.dispose();
      smallCharImg?.dispose();
      journalCharImg?.dispose();
      _updating = false;
    }
  }
}

String _widgetAssetForState(bool hasCheckedIn, bool hasCheckedOut) {
  if (hasCheckedIn && hasCheckedOut) return 'assets/characters/welcome.svg';
  if (hasCheckedIn) return 'assets/characters/journal.svg';
  return 'assets/characters/ready.svg';
}

Widget _buildWidgetCharacter({
  required String assetPath,
  required bool onBlueSurface,
  required IconData fallbackIcon,
  ui.Image? preRenderedImage,
  double? height,
}) {
  if (preRenderedImage != null) {
    return RawImage(
      image: preRenderedImage,
      height: height,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
    );
  }
  return CharacterIllustration(
    assetPath: assetPath,
    height: height,
    onBlueSurface: onBlueSurface,
    fallbackIcon: fallbackIcon,
  );
}

/// 4x2 Android Home Screen Reminder Widget with SVG character illustration.
class GriyasoftHomeWidgetCard extends StatelessWidget {
  const GriyasoftHomeWidgetCard({
    super.key,
    required this.hasCheckedIn,
    required this.hasCheckedOut,
    required this.hasTodayJournal,
    this.checkInTime,
    this.checkOutTime,
    this.preRenderedImage,
  });

  final bool hasCheckedIn;
  final bool hasCheckedOut;
  final bool hasTodayJournal;
  final String? checkInTime;
  final String? checkOutTime;
  final ui.Image? preRenderedImage;

  @override
  Widget build(BuildContext context) {
    final isDone = hasCheckedIn && hasCheckedOut;
    final asset = _widgetAssetForState(hasCheckedIn, hasCheckedOut);
    final statusBadge = isDone
        ? 'SELESAI'
        : (hasCheckedIn ? 'AKTIF · ${checkInTime ?? '-'}' : 'BELUM ABSEN');
    final title = isDone
        ? 'Presensi Selesai!'
        : (hasCheckedIn ? 'Jangan Lupa Pulang' : 'Waktunya Absen!');
    final sub = isDone
        ? 'Masuk ${checkInTime ?? '-'} · Pulang ${checkOutTime ?? '-'}'
        : (hasCheckedIn ? 'Ketuk untuk absen pulang' : 'Ketuk untuk absen selfie');

    return Material(
      color: Colors.transparent,
      child: Container(
        width: 320,
        height: 152,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(26),
        ),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AppColors.lime,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            children: [
              Container(
                width: 78,
                height: double.infinity,
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: _buildWidgetCharacter(
                  assetPath: asset,
                  onBlueSurface: false,
                  fallbackIcon: Icons.face_rounded,
                  preRenderedImage: preRenderedImage,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: isDone ? AppColors.emerald : AppColors.charcoal,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              statusBadge,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: isDone ? Colors.white : AppColors.lime,
                                fontSize: 9,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.2,
                                height: 1.1,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 5),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            hasTodayJournal ? 'Jurnal ✓' : 'Jurnal -',
                            maxLines: 1,
                            style: TextStyle(
                              color: hasTodayJournal ? AppColors.emerald : AppColors.textMuted,
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                              height: 1.1,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.charcoal,
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.3,
                            height: 1.15,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          sub,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xCC121316),
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            height: 1.2,
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Griyasoft',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: AppColors.charcoalSoft,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: AppColors.charcoal,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                isDone ? Icons.check_rounded : Icons.camera_alt_rounded,
                                size: 12,
                                color: AppColors.lime,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                isDone ? 'Aman' : 'Absen',
                                style: const TextStyle(
                                  color: AppColors.lime,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w900,
                                  height: 1.1,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 2x2 Compact Android Home Screen Reminder Widget with SVG character illustration.
class GriyasoftHomeWidgetSmallCard extends StatelessWidget {
  const GriyasoftHomeWidgetSmallCard({
    super.key,
    required this.hasCheckedIn,
    required this.hasCheckedOut,
    this.checkInTime,
    this.preRenderedImage,
  });

  final bool hasCheckedIn;
  final bool hasCheckedOut;
  final String? checkInTime;
  final ui.Image? preRenderedImage;

  @override
  Widget build(BuildContext context) {
    final isDone = hasCheckedIn && hasCheckedOut;
    final asset = _widgetAssetForState(hasCheckedIn, hasCheckedOut);
    final title = isDone ? 'Selesai' : (hasCheckedIn ? 'Pulang' : 'Masuk');
    final sub = isDone
        ? 'Presensi aman ✓'
        : (hasCheckedIn ? 'In ${checkInTime ?? '-'}' : 'Belum absen');

    return Material(
      color: Colors.transparent,
      child: Container(
        width: 152,
        height: 152,
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(28),
        ),
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: _buildWidgetCharacter(
                  assetPath: asset,
                  height: 76,
                  onBlueSurface: true,
                  fallbackIcon: Icons.face_rounded,
                  preRenderedImage: preRenderedImage,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.fromLTRB(10, 7, 7, 7),
              decoration: BoxDecoration(
                color: AppColors.lime,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.charcoal,
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                            height: 1.1,
                            letterSpacing: -0.2,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          sub,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xCC121316),
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            height: 1.15,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: isDone ? AppColors.emerald : AppColors.charcoal,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      isDone ? Icons.check_rounded : Icons.camera_alt_rounded,
                      size: 14,
                      color: isDone ? Colors.white : AppColors.lime,
                    ),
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

/// 4x2 Android Home Screen Journal Reminder Widget.
class GriyasoftJournalWidgetCard extends StatelessWidget {
  const GriyasoftJournalWidgetCard({
    super.key,
    required this.hasTodayJournal,
    required this.journalsCount,
    this.preRenderedImage,
  });

  final bool hasTodayJournal;
  final int journalsCount;
  final ui.Image? preRenderedImage;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Container(
        width: 320,
        height: 152,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(26),
        ),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            children: [
              Container(
                width: 78,
                height: double.infinity,
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppColors.surfaceSoft,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: _buildWidgetCharacter(
                  assetPath: 'assets/characters/journal_notes.svg',
                  onBlueSurface: false,
                  fallbackIcon: Icons.menu_book_rounded,
                  preRenderedImage: preRenderedImage,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: hasTodayJournal ? AppColors.emeraldSoft : AppColors.amberSoft,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              hasTodayJournal ? 'HARI INI SUDAH ✓' : 'BELUM ISI JURNAL',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: hasTodayJournal ? AppColors.emerald : AppColors.amber,
                                fontSize: 9,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.2,
                                height: 1.1,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          hasTodayJournal ? 'Jurnal Hari Ini Aman' : 'Isi Jurnal Harian!',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.charcoal,
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.3,
                            height: 1.15,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Total $journalsCount jurnal tercatat',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            height: 1.2,
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Jurnal PKL',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: AppColors.primary,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: AppColors.charcoal,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                hasTodayJournal ? Icons.menu_book_rounded : Icons.edit_rounded,
                                size: 12,
                                color: AppColors.lime,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                hasTodayJournal ? 'Lihat' : 'Tulis',
                                style: const TextStyle(
                                  color: AppColors.lime,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w900,
                                  height: 1.1,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
