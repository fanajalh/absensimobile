import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:home_widget/home_widget.dart';

import 'theme.dart';
import 'widgets.dart';

class HomeWidgetService {
  HomeWidgetService._();
  static final HomeWidgetService instance = HomeWidgetService._();

  static const _widgetAssets = [
    'assets/characters/ready.svg',
    'assets/characters/journal.svg',
    'assets/characters/welcome.svg',
    'assets/characters/journal_notes.svg',
  ];

  Future<void> updateAttendanceWidget({
    required bool hasCheckedIn,
    required bool hasCheckedOut,
    required bool hasTodayJournal,
    String? checkInTime,
    String? checkOutTime,
    int journalsCount = 0,
  }) async {
    if (kIsWeb) return;
    try {
      await CharacterIllustration.precache(_widgetAssets);
      await HomeWidget.renderFlutterWidget(
        GriyasoftHomeWidgetCard(
          hasCheckedIn: hasCheckedIn,
          hasCheckedOut: hasCheckedOut,
          hasTodayJournal: hasTodayJournal,
          checkInTime: checkInTime,
          checkOutTime: checkOutTime,
        ),
        key: 'widget_image',
        logicalSize: const Size(320, 152),
        pixelRatio: 2.5,
      );
      await HomeWidget.renderFlutterWidget(
        GriyasoftHomeWidgetSmallCard(
          hasCheckedIn: hasCheckedIn,
          hasCheckedOut: hasCheckedOut,
          checkInTime: checkInTime,
        ),
        key: 'widget_image_small',
        logicalSize: const Size(152, 152),
        pixelRatio: 2.5,
      );
      await HomeWidget.renderFlutterWidget(
        GriyasoftJournalWidgetCard(
          hasTodayJournal: hasTodayJournal,
          journalsCount: journalsCount,
        ),
        key: 'widget_image_journal',
        logicalSize: const Size(320, 152),
        pixelRatio: 2.5,
      );
      await HomeWidget.updateWidget(androidName: 'GriyasoftWidgetProvider');
      await HomeWidget.updateWidget(androidName: 'GriyasoftSmallWidgetProvider');
      await HomeWidget.updateWidget(androidName: 'GriyasoftJournalWidgetProvider');
    } catch (_) {}
  }
}

String _widgetAssetForState(bool hasCheckedIn, bool hasCheckedOut) {
  if (hasCheckedIn && hasCheckedOut) return 'assets/characters/welcome.svg';
  if (hasCheckedIn) return 'assets/characters/journal.svg';
  return 'assets/characters/ready.svg';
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
  });

  final bool hasCheckedIn;
  final bool hasCheckedOut;
  final bool hasTodayJournal;
  final String? checkInTime;
  final String? checkOutTime;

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
        : (hasCheckedIn
            ? 'Ketuk untuk absen pulang'
            : 'Ketuk untuk absen selfie');

    return Material(
      color: Colors.transparent,
      child: Container(
        width: 320,
        height: 152,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(26),
        ),
        child: Container(
          padding: const EdgeInsets.all(11),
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
                  borderRadius: BorderRadius.circular(16),
                ),
                child: CharacterIllustration(
                  assetPath: asset,
                  onBlueSurface: false,
                  fallbackIcon: Icons.face_rounded,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: isDone ? AppColors.emerald : AppColors.charcoal,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            statusBadge,
                            style: TextStyle(
                              color: isDone ? Colors.white : AppColors.lime,
                              fontSize: 9,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.3,
                            ),
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            hasTodayJournal ? 'Jurnal ✓' : 'Jurnal -',
                            style: TextStyle(
                              color: hasTodayJournal ? AppColors.emerald : AppColors.textMuted,
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.charcoal,
                            fontSize: 15.5,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.3,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          sub,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xCC121316),
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        const Text(
                          'Griyasoft PKL',
                          style: TextStyle(
                            color: AppColors.charcoalSoft,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const Spacer(),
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
  });

  final bool hasCheckedIn;
  final bool hasCheckedOut;
  final String? checkInTime;

  @override
  Widget build(BuildContext context) {
    final isDone = hasCheckedIn && hasCheckedOut;
    final asset = _widgetAssetForState(hasCheckedIn, hasCheckedOut);
    final title = isDone
        ? 'Selesai'
        : (hasCheckedIn ? 'Pulang' : 'Masuk');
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
                child: CharacterIllustration(
                  assetPath: asset,
                  height: 74,
                  onBlueSurface: true,
                  fallbackIcon: Icons.face_rounded,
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
                            height: 1.05,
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
  });

  final bool hasTodayJournal;
  final int journalsCount;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Container(
        width: 320,
        height: 152,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(26),
        ),
        child: Container(
          padding: const EdgeInsets.all(11),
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
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const CharacterIllustration(
                  assetPath: 'assets/characters/journal_notes.svg',
                  onBlueSurface: false,
                  fallbackIcon: Icons.menu_book_rounded,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: hasTodayJournal ? AppColors.emeraldSoft : AppColors.amberSoft,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            hasTodayJournal ? 'HARI INI SUDAH ✓' : 'BELUM ISI JURNAL',
                            style: TextStyle(
                              color: hasTodayJournal ? AppColors.emerald : AppColors.amber,
                              fontSize: 9,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.2,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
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
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Total $journalsCount jurnal tercatat',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        const Text(
                          'Jurnal PKL',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const Spacer(),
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
