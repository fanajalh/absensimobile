import 'package:flutter/material.dart';

import '../core/api_service.dart';
import '../core/theme.dart';
import '../core/widgets.dart';

/// Polished Electric Blue + Acid Lime + Jet Black Riwayat Presensi Screen.
class AttendanceHistoryScreen extends StatefulWidget {
  final bool asPushedPage;
  const AttendanceHistoryScreen({super.key, this.asPushedPage = false});

  @override
  State<AttendanceHistoryScreen> createState() => _AttendanceHistoryScreenState();
}

class _AttendanceHistoryScreenState extends State<AttendanceHistoryScreen> {
  Map<String, dynamic>? _summary;
  List<dynamic> _items = [];
  String _filter = 'ALL';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    CharacterIllustration.precache(const ['assets/characters/selfie.svg']);
    _load();
  }

  Future<void> _load({bool showFullLoader = true}) async {
    if (showFullLoader && mounted) setState(() => _loading = true);
    try {
      final res = await ApiService.instance.getAttendanceHistory();
      if (!mounted) return;
      setState(() {
        _summary = ApiService.asMap(res['summary']);
        _items = ApiService.asList(res['data']);
      });
    } catch (e) {
      if (mounted) AppTopToast.error(context, e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _currentMonthLabel() {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
    final now = DateTime.now();
    return '${months[now.month - 1]} ${now.year}';
  }

  (IconData, Color, Color) _statusVisual(String status) {
    switch (status) {
      case 'HADIR':
        return (Icons.check_circle_rounded, AppColors.charcoal, AppColors.lime);
      case 'TERLAMBAT':
        return (Icons.schedule_rounded, const Color(0xFFB45309), AppColors.amberSoft);
      case 'IZIN':
      case 'SAKIT':
        return (Icons.event_available_rounded, AppColors.primary, AppColors.surfaceSoft);
      default:
        return (Icons.cancel_rounded, AppColors.rose, AppColors.roseSoft);
    }
  }

  String _fmtHumanDate(String? raw) {
    final dt = DateTime.tryParse(raw ?? '');
    if (dt == null) return raw ?? '-';
    const days = ['', 'Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
    const months = ['', 'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
    return '${days[dt.weekday]}, ${dt.day} ${months[dt.month]} ${dt.year}';
  }

  void _openDetail(Map<String, dynamic> item) {
    final inUrl = item['check_in_photo_url']?.toString();
    final outUrl = item['check_out_photo_url']?.toString();
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (_) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_fmtHumanDate(item['date']?.toString()), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
            const SizedBox(height: 14),
            if (inUrl != null || outUrl != null) ...[
              Row(
                children: [
                  if (inUrl != null)
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Selfie Masuk', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.textMuted)),
                          const SizedBox(height: 6),
                          GestureDetector(
                            onTap: () => showFullScreenImageViewer(
                              context,
                              imageUrl: inUrl,
                              title: 'Selfie Masuk',
                              subtitle: _fmtHumanDate(item['date']?.toString()),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(16),
                              child: AspectRatio(
                                aspectRatio: 1.2,
                                child: Image.network(inUrl, fit: BoxFit.cover, errorBuilder: (_, _, _) => const Center(child: Icon(Icons.broken_image_outlined))),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (inUrl != null && outUrl != null) const SizedBox(width: 10),
                  if (outUrl != null)
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Selfie Pulang', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.textMuted)),
                          const SizedBox(height: 6),
                          GestureDetector(
                            onTap: () => showFullScreenImageViewer(
                              context,
                              imageUrl: outUrl,
                              title: 'Selfie Pulang',
                              subtitle: _fmtHumanDate(item['date']?.toString()),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(16),
                              child: AspectRatio(
                                aspectRatio: 1.2,
                                child: Image.network(outUrl, fit: BoxFit.cover, errorBuilder: (_, _, _) => const Center(child: Icon(Icons.broken_image_outlined))),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),
            ],
            IosInsetGroupedList(
              children: [
                IosGroupedActionRow(title: 'Status', trailingText: item['status']?.toString() ?? '-'),
                IosGroupedActionRow(title: 'Check-In', trailingText: item['check_in_time']?.toString() ?? '--:--'),
                IosGroupedActionRow(title: 'Jarak Masuk', trailingText: item['check_in_distance'] != null ? '${item['check_in_distance']} m' : '-'),
                IosGroupedActionRow(title: 'Check-Out', trailingText: item['check_out_time']?.toString() ?? 'Belum pulang'),
                if (item['notes'] != null && item['notes'].toString().isNotEmpty)
                  IosGroupedActionRow(title: 'Catatan', subtitle: item['notes'].toString()),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hadir = ApiService.asInt(_summary?['hadir']);
    final telat = ApiService.asInt(_summary?['terlambat']);
    final izin = ApiService.asInt(_summary?['izin']) + ApiService.asInt(_summary?['sakit']);
    final total = hadir + telat + izin;
    final rate = total > 0 ? (((hadir + telat) / total) * 100).round() : 0;

    final filtered = _items.where((it) {
      final item = ApiService.asMap(it);
      if (item == null) return false;
      final st = item['status']?.toString() ?? '';
      if (_filter == 'ALL') return true;
      if (_filter == 'IZIN') return st == 'IZIN' || st == 'SAKIT';
      return st == _filter;
    }).toList();

    final body = _loading
        ? const Center(child: AppLoadingIndicator())
        : CharacterRefreshIndicator(
            onRefresh: () => _load(showFullLoader: false),
            child: MobileMaxWidth(
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.only(bottom: 28),
                children: [
                  // Electric Blue Gradient Header + Lime & White KPI Cards
                  AppBlueHeader(
                    borderRadius: 32,
                    padding: EdgeInsets.fromLTRB(18, widget.asPushedPage ? 8 : (MediaQuery.paddingOf(context).top + 16), 18, 22),
                    child: Column(
                      children: [
                        if (!widget.asPushedPage) ...[
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Expanded(
                                child: Text(
                                  'Riwayat Presensi',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900, letterSpacing: -0.5),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(color: AppColors.primaryChip, borderRadius: BorderRadius.circular(999)),
                                child: Text(_currentMonthLabel(), style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                        ],
                        Row(
                          children: [
                            Expanded(
                              child: Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(color: AppColors.lime, borderRadius: BorderRadius.circular(22)),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Icon(Icons.verified_rounded, size: 17, color: AppColors.charcoal),
                                    const SizedBox(height: 6),
                                    Text('$hadir', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: AppColors.charcoal, fontFeatures: [FontFeature.tabularFigures()])),
                                    const Text('Tepat Waktu', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.charcoal)),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22)),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Icon(Icons.schedule_rounded, size: 17, color: AppColors.rose),
                                    const SizedBox(height: 6),
                                    Text('$telat', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: AppColors.rose, fontFeatures: [FontFeature.tabularFigures()])),
                                    const Text('Terlambat', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.textMuted)),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22)),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Icon(Icons.insights_rounded, size: 17, color: AppColors.primary),
                                    const SizedBox(height: 6),
                                    Text('$rate%', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: AppColors.primary, fontFeatures: [FontFeature.tabularFigures()])),
                                    Text('$total Total Hari', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.textMuted)),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        AppSegmentedFilter<String>(
                          value: _filter,
                          options: const [
                            AppSelectOption(value: 'ALL', label: 'Semua'),
                            AppSelectOption(value: 'HADIR', label: 'Hadir'),
                            AppSelectOption(value: 'TERLAMBAT', label: 'Telat'),
                            AppSelectOption(value: 'IZIN', label: 'Izin'),
                          ],
                          onChanged: (v) => setState(() => _filter = v),
                        ),
                        const SizedBox(height: 14),
                        if (filtered.isEmpty)
                          const AppEmptyStateCard(
                            assetPath: 'assets/characters/selfie.svg',
                            title: 'Belum ada catatan presensi',
                            subtitle: 'Riwayat absen masuk, pulang, dan izin kamu akan muncul rapi di sini.',
                          )
                        else
                          IosInsetGroupedList(
                            children: filtered.map((raw) {
                              final item = ApiService.asMap(raw) ?? const <String, dynamic>{};
                              final status = item['status']?.toString() ?? '-';
                              final (icon, fg, bg) = _statusVisual(status);
                              final inTime = item['check_in_time']?.toString();
                              final outTime = item['check_out_time']?.toString();
                              final inPhotoUrl = (item['check_in_photo_url']?.toString() ?? '').trim();
                              final outPhotoUrl = (item['check_out_photo_url']?.toString() ?? '').trim();
                              final primaryPhotoUrl = inPhotoUrl.isNotEmpty ? inPhotoUrl : outPhotoUrl;
                              final isLeave = status == 'IZIN' || status == 'SAKIT';

                              Widget faceThumb() {
                                if (isLeave) {
                                  return Container(
                                    width: 46,
                                    height: 46,
                                    color: bg,
                                    child: Icon(icon, size: 20, color: fg),
                                  );
                                }
                                if (primaryPhotoUrl.isNotEmpty) {
                                  return Image.network(
                                    primaryPhotoUrl,
                                    width: 46,
                                    height: 46,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) => const UserAvatarView(size: 46, borderWidth: 0),
                                  );
                                }
                                return const UserAvatarView(size: 46, borderWidth: 0);
                              }

                              return BouncyTap(
                                onTap: () => _openDetail(item),
                                scaleDown: 0.985,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                                  child: Row(
                                    children: [
                                      Stack(
                                        clipBehavior: Clip.none,
                                        children: [
                                          ClipRRect(
                                            borderRadius: BorderRadius.circular(14),
                                            child: SizedBox(width: 46, height: 46, child: faceThumb()),
                                          ),
                                          if (inPhotoUrl.isNotEmpty && outPhotoUrl.isNotEmpty)
                                            Positioned(
                                              right: -5,
                                              bottom: -4,
                                              child: ClipOval(
                                                child: Container(
                                                  width: 22,
                                                  height: 22,
                                                  color: Colors.white,
                                                  padding: const EdgeInsets.all(1.5),
                                                  child: ClipOval(
                                                    child: Image.network(
                                                      outPhotoUrl,
                                                      fit: BoxFit.cover,
                                                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(_fmtHumanDate(item['date']?.toString()), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5, color: AppColors.charcoal)),
                                            const SizedBox(height: 3),
                                            if (isLeave)
                                              Text(item['notes']?.toString() ?? 'Tanpa catatan', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted))
                                            else
                                              Row(
                                                children: [
                                                  Text('In: ${inTime ?? '--:--'}', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.primary)),
                                                  const Text(' · ', style: TextStyle(color: AppColors.textMuted)),
                                                  Text(
                                                    outTime != null ? 'Out: $outTime' : 'Belum pulang',
                                                    style: TextStyle(
                                                      fontSize: 11.5,
                                                      fontWeight: FontWeight.w700,
                                                      color: outTime != null ? AppColors.charcoal : AppColors.amber,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
                                        child: Text(
                                          status == 'HADIR' ? 'Tepat Waktu' : status,
                                          style: TextStyle(color: fg, fontSize: 10.5, fontWeight: FontWeight.w800),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );

    if (widget.asPushedPage) {
      return Scaffold(
        appBar: AppBar(title: Text('Riwayat (${_currentMonthLabel()})')),
        body: body,
      );
    }
    return body;
  }
}
