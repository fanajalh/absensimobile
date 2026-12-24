import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';

import '../core/api_service.dart';
import '../core/avatar_store.dart';
import '../core/image_cache.dart';
import '../core/notification_service.dart';
import '../core/theme.dart';
import '../core/update_checker.dart';
import '../core/widgets.dart';
import 'app_guide_screen.dart';
import 'attendance_history_screen.dart';
import 'journal_screen.dart';
import 'login_screen.dart';

// ============================================================================
// 0. PETA LOKASI KANTOR (Sama persis dengan Web: Google Maps + Radius transparan)
// ============================================================================
class AttendanceMapScreen extends StatefulWidget {
  const AttendanceMapScreen({
    super.key,
    required this.schedule,
    required this.position,
    required this.onCheckAction,
  });

  final Map<String, dynamic>? schedule;
  final Position? position;
  final VoidCallback onCheckAction;

  @override
  State<AttendanceMapScreen> createState() => _AttendanceMapScreenState();
}

class _AttendanceMapScreenState extends State<AttendanceMapScreen> {
  final MapController _mapCtrl = MapController();
  Position? _position;
  bool _satellite = false;
  bool _locating = false;

  @override
  void initState() {
    super.initState();
    _position = widget.position;
    if (_position == null) {
      _refreshGps();
    }
  }

  Future<void> _refreshGps() async {
    if (_locating) return;
    setState(() => _locating = true);
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) {
        if (mounted) AppTopToast.error(context, 'GPS HP tidak aktif. Aktifkan lokasi terlebih dahulu.');
        return;
      }
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) {
        if (mounted) AppTopToast.error(context, 'Izin lokasi belum diaktifkan.');
        return;
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.best),
      ).timeout(const Duration(seconds: 12));
      if (!mounted) return;
      if (pos.isMocked) {
        setState(() => _position = null);
        AppTopToast.error(context, 'Fake GPS terdeteksi. Matikan aplikasi mock location.');
        return;
      }
      setState(() => _position = pos);
    } catch (_) {
      if (mounted) AppTopToast.error(context, 'Gagal mendapatkan lokasi GPS yang akurat.');
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final officeLat = ApiService.asDouble(widget.schedule?['latitude']);
    final officeLng = ApiService.asDouble(widget.schedule?['longitude']);
    final hasOffice = officeLat != null && officeLng != null;
    final radiusMeters = ApiService.asDouble(widget.schedule?['radius_meters']) ?? 100.0;
    final officePoint = hasOffice
        ? LatLng(officeLat, officeLng)
        : (_position != null ? LatLng(_position!.latitude, _position!.longitude) : const LatLng(-7.4, 109.7));

    double? dist;
    if (_position != null && hasOffice) {
      dist = Geolocator.distanceBetween(
        _position!.latitude,
        _position!.longitude,
        officeLat,
        officeLng,
      );
    }
    final hasGps = dist != null;
    final inRadius = hasGps && dist <= radiusMeters;
    final distLabel = !hasOffice
        ? 'Lokasi kantor belum diatur'
        : (!hasGps
            ? (_locating ? 'Mencari GPS...' : 'GPS Off')
            : (dist >= 1000 ? '${(dist / 1000).toStringAsFixed(1)} km' : '${dist.round()} m'));

    return Scaffold(
      appBar: AppBar(title: const Text('Peta Lokasi Kantor')),
      body: MobileMaxWidth(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(28),
                  child: Stack(
                    children: [
                      FlutterMap(
                        mapController: _mapCtrl,
                        options: MapOptions(
                          initialCenter: officePoint,
                          initialZoom: 17,
                          maxZoom: 20,
                        ),
                        children: [
                          TileLayer(
                            urlTemplate: _satellite
                                ? 'https://mt{s}.google.com/vt/lyrs=y&x={x}&y={y}&z={z}'
                                : 'https://mt{s}.google.com/vt/lyrs=m&x={x}&y={y}&z={z}',
                            subdomains: const ['0', '1', '2', '3'],
                            userAgentPackageName: 'id.griyasoft.absensi',
                          ),
                          CircleLayer(
                            circles: [
                              CircleMarker(
                                point: officePoint,
                                radius: radiusMeters,
                                useRadiusInMeter: true,
                                color: AppColors.primary.withValues(alpha: 0.14),
                                borderColor: AppColors.primary,
                                borderStrokeWidth: 2.0,
                              ),
                            ],
                          ),
                          MarkerLayer(
                            markers: [
                              Marker(
                                point: officePoint,
                                width: 42,
                                height: 42,
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: AppColors.primary,
                                    shape: BoxShape.circle,
                                    border: Border.all(color: Colors.white, width: 3),
                                  ),
                                  child: const Icon(Icons.location_on_rounded, color: AppColors.lime, size: 20),
                                ),
                              ),
                              if (_position != null)
                                Marker(
                                  point: LatLng(_position!.latitude, _position!.longitude),
                                  width: 38,
                                  height: 38,
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: inRadius ? AppColors.emerald : AppColors.rose,
                                      shape: BoxShape.circle,
                                      border: Border.all(color: Colors.white, width: 3),
                                    ),
                                    child: const Icon(Icons.person_rounded, color: Colors.white, size: 18),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                      Positioned(
                        top: 12,
                        left: 12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                          decoration: BoxDecoration(
                            color: AppColors.charcoal,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            inRadius ? 'Dalam Radius · $distLabel' : 'Jarak Anda · $distLabel',
                            style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w800),
                          ),
                        ),
                      ),
                      Positioned(
                        top: 12,
                        right: 12,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            BouncyTap(
                              onTap: () {
                                HapticFeedback.selectionClick();
                                setState(() => _satellite = !_satellite);
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                                decoration: BoxDecoration(
                                  color: _satellite ? AppColors.lime : Colors.white,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      _satellite ? Icons.map_rounded : Icons.satellite_alt_rounded,
                                      size: 14,
                                      color: AppColors.charcoal,
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      _satellite ? 'Peta' : 'Satelit',
                                      style: const TextStyle(
                                        color: AppColors.charcoal,
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            BouncyTap(
                              onTap: () {
                                _mapCtrl.move(officePoint, 17);
                                _refreshGps();
                              },
                              child: Container(
                                width: 32,
                                height: 32,
                                decoration: const BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                ),
                                child: _locating
                                    ? const Padding(
                                        padding: EdgeInsets.all(7),
                                        child: AppLoadingIndicator(size: 18, strokeWidth: 2),
                                      )
                                    : const Icon(Icons.my_location_rounded, size: 17, color: AppColors.primary),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.lime,
                  borderRadius: BorderRadius.circular(28),
                ),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: const BoxDecoration(color: AppColors.surfaceSoft, shape: BoxShape.circle),
                            child: const Icon(Icons.location_on_rounded, color: AppColors.primary, size: 20),
                          ),
                          const SizedBox(width: 11),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(widget.schedule?['name']?.toString() ?? 'Kantor Utama Griyasoft', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14.5)),
                                Text('Batas radius: ${radiusMeters.round()} meter', style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: !hasGps
                                  ? AppColors.surfaceSecondary
                                  : (inRadius ? AppColors.emeraldSoft : AppColors.roseSoft),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              !hasGps
                                  ? distLabel
                                  : (inRadius ? 'Valid · $distLabel' : 'Di Luar · $distLabel'),
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: !hasGps
                                    ? AppColors.textMuted
                                    : (inRadius ? AppColors.emerald : AppColors.rose),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    AppPrimaryPillButton(
                      height: 52,
                      label: 'Absen Selfie Sekarang',
                      icon: Icons.camera_alt_rounded,
                      onTap: () {
                        Navigator.pop(context);
                        widget.onCheckAction();
                      },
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

// ============================================================================
// 1. IZIN & SAKIT (Electric Blue Gradient Header + Open-Source Character + Cupertino Segment)
// ============================================================================
class LeaveScreen extends StatefulWidget {
  final bool asPushedPage;
  const LeaveScreen({super.key, this.asPushedPage = true});

  @override
  State<LeaveScreen> createState() => _LeaveScreenState();
}

class _LeaveScreenState extends State<LeaveScreen> {
  bool _loading = true;
  List<dynamic> _leaves = [];
  String _period = 'all'; // all | week | month
  String _statusFilter = 'ALL'; // ALL | IZIN | SAKIT
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    CharacterIllustration.precache(const ['assets/characters/leave.svg']);
    _loadLeaves();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadLeaves({bool showFullLoader = true}) async {
    if (showFullLoader && mounted) setState(() => _loading = true);
    try {
      final res = await ApiService.instance.getLeaves(
        period: _period,
        status: _statusFilter,
        search: _searchCtrl.text.trim(),
      );
      final list = ApiService.asList(res['data']);
      if (mounted) {
        setState(() => _leaves = list);
      }
    } catch (e) {
      if (mounted && !showFullLoader) AppTopToast.error(context, e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openForm({Map<String, dynamic>? initial}) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => _LeaveFormPage(initialLeave: initial)),
    );
    if (saved == true) _loadLeaves(showFullLoader: false);
  }

  Future<void> _deleteLeaveGroup(List<Map<String, dynamic>> group) async {
    if (group.isEmpty) return;
    final first = group.first;
    final last = group.last;
    final rangeText = group.length > 1
        ? '${group.length} hari (${_fmtShortDate(last['date']?.toString())} – ${_fmtShortDate(first['date']?.toString())})'
        : 'tanggal ${_fmtShortDate(first['date']?.toString())}';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Pengajuan?', style: TextStyle(fontWeight: FontWeight.w800)),
        content: Text('Pengajuan ${first['status'] ?? 'izin'} $rangeText akan dihapus.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.rose),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      for (final item in group) {
        final id = ApiService.asInt(item['id']);
        if (id > 0) await ApiService.instance.deleteLeave(id);
      }
      if (!mounted) return;
      AppTopToast.success(context, 'Pengajuan izin/sakit berhasil dihapus.');
      _loadLeaves(showFullLoader: false);
    } catch (e) {
      if (mounted) AppTopToast.error(context, e.toString());
    }
  }

  String _fmtShortDate(String? raw) {
    final dt = DateTime.tryParse(raw ?? '');
    if (dt == null) return raw ?? '-';
    const months = ['', 'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
    return '${dt.day} ${months[dt.month]} ${dt.year}';
  }

  String _attachmentKey(String? rawUrl) {
    if (rawUrl == null || rawUrl.trim().isEmpty) return '';
    final uri = Uri.tryParse(rawUrl.trim());
    return uri?.path ?? rawUrl.trim();
  }

  /// Groups consecutive daily leave rows sharing the same status, notes, and attachment
  /// so a single 3-day leave submission renders as 1 clean card instead of 3 duplicate cards.
  List<List<Map<String, dynamic>>> _groupLeaves(List<dynamic> rawList) {
    final rows = rawList
        .map((e) => ApiService.asMap(e))
        .whereType<Map<String, dynamic>>()
        .toList()
      ..sort((a, b) {
        final da = DateTime.tryParse(a['date']?.toString() ?? '') ?? DateTime(1970);
        final db = DateTime.tryParse(b['date']?.toString() ?? '') ?? DateTime(1970);
        return db.compareTo(da);
      });

    final groups = <List<Map<String, dynamic>>>[];
    for (final row in rows) {
      final rowDate = DateTime.tryParse(row['date']?.toString() ?? '');
      final rowStatus = (row['status']?.toString() ?? '').toUpperCase();
      final rowNotes = (row['notes']?.toString() ?? '').trim();
      final rowAtt = _attachmentKey(row['attachment_url']?.toString());

      if (groups.isNotEmpty && rowDate != null) {
        final lastGroup = groups.last;
        final prev = lastGroup.last;
        final prevDate = DateTime.tryParse(prev['date']?.toString() ?? '');
        final prevStatus = (prev['status']?.toString() ?? '').toUpperCase();
        final prevNotes = (prev['notes']?.toString() ?? '').trim();
        final prevAtt = _attachmentKey(prev['attachment_url']?.toString());

        final diffDays = prevDate != null ? prevDate.difference(rowDate).inDays : 99;
        if (diffDays <= 1 &&
            rowStatus == prevStatus &&
            rowNotes == prevNotes &&
            rowAtt == prevAtt) {
          lastGroup.add(row);
          continue;
        }
      }
      groups.add([row]);
    }
    return groups;
  }

  @override
  Widget build(BuildContext context) {
    final groupedLeaves = _groupLeaves(_leaves);
    final content = MobileMaxWidth(
      child: _loading
          ? const Center(child: AppLoadingIndicator())
          : CharacterRefreshIndicator(
              onRefresh: () => _loadLeaves(showFullLoader: false),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.only(bottom: widget.asPushedPage ? 28 : 104),
                children: [
                  AppBlueHeader(
                    borderRadius: 32,
                    padding: EdgeInsets.fromLTRB(
                      18,
                      widget.asPushedPage ? 6 : (MediaQuery.paddingOf(context).top + 16),
                      18,
                      22,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (!widget.asPushedPage) ...[
                          const Text('Izin & Sakit', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900, letterSpacing: -0.5)),
                          const SizedBox(height: 14),
                        ],
                        Container(
                          padding: const EdgeInsets.all(15),
                          decoration: BoxDecoration(color: AppColors.lime, borderRadius: BorderRadius.circular(24)),
                          child: Row(
                            children: [
                              Container(
                                width: 56,
                                height: 54,
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: const CharacterIllustration(
                                  assetPath: 'assets/characters/leave.svg',
                                  onBlueSurface: false,
                                  fallbackIcon: Icons.event_note_rounded,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('${groupedLeaves.length} Pengajuan', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: AppColors.charcoal, letterSpacing: -0.3)),
                                    Text('${_leaves.length} hari tercatat', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.charcoal)),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              BouncyTap(
                                onTap: () => _openForm(),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                                  decoration: BoxDecoration(color: AppColors.charcoal, borderRadius: BorderRadius.circular(999)),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.add_rounded, color: AppColors.lime, size: 17),
                                      SizedBox(width: 4),
                                      Text('Ajukan', style: TextStyle(color: AppColors.lime, fontSize: 12.5, fontWeight: FontWeight.w800)),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: TextField(
                            controller: _searchCtrl,
                            textInputAction: TextInputAction.search,
                            onSubmitted: (_) => _loadLeaves(showFullLoader: false),
                            onChanged: (_) => setState(() {}),
                            decoration: InputDecoration(
                              hintText: 'Cari alasan atau tanggal izin...',
                              hintStyle: const TextStyle(fontSize: 13, color: AppColors.textMuted),
                              prefixIcon: const Icon(Icons.search_rounded, size: 20, color: AppColors.textMuted),
                              suffixIcon: _searchCtrl.text.isNotEmpty
                                  ? IconButton(
                                      icon: const Icon(Icons.close_rounded, size: 18, color: AppColors.textMuted),
                                      onPressed: () {
                                        _searchCtrl.clear();
                                        _loadLeaves(showFullLoader: false);
                                      },
                                    )
                                  : IconButton(
                                      icon: const Icon(Icons.arrow_forward_rounded, size: 18, color: AppColors.primary),
                                      onPressed: () => _loadLeaves(showFullLoader: false),
                                    ),
                              border: InputBorder.none,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              for (final opt in const [
                                ('all', 'Semua'),
                                ('week', 'Mingguan'),
                                ('month', 'Bulanan'),
                              ]) ...[
                                BouncyTap(
                                  onTap: () {
                                    if (_period == opt.$1) return;
                                    setState(() => _period = opt.$1);
                                    _loadLeaves(showFullLoader: false);
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
                                    decoration: BoxDecoration(
                                      color: _period == opt.$1 ? AppColors.charcoal : Colors.white,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      opt.$2,
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w800,
                                        color: _period == opt.$1 ? AppColors.lime : AppColors.textMuted,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                              ],
                              Container(width: 1, height: 18, color: AppColors.hairline, margin: const EdgeInsets.symmetric(horizontal: 4)),
                              for (final opt in const [
                                ('ALL', 'Semua Jenis'),
                                ('IZIN', 'Izin'),
                                ('SAKIT', 'Sakit'),
                              ]) ...[
                                const SizedBox(width: 6),
                                BouncyTap(
                                  onTap: () {
                                    if (_statusFilter == opt.$1) return;
                                    setState(() => _statusFilter = opt.$1);
                                    _loadLeaves(showFullLoader: false);
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                                    decoration: BoxDecoration(
                                      color: _statusFilter == opt.$1 ? AppColors.primary : Colors.white,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      opt.$2,
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w800,
                                        color: _statusFilter == opt.$1 ? Colors.white : AppColors.textMuted,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: _leaves.isEmpty
                        ? AppEmptyStateCard(
                            assetPath: 'assets/characters/leave.svg',
                            title: _searchCtrl.text.trim().isNotEmpty || _period != 'all' || _statusFilter != 'ALL'
                                ? 'Tidak ada pengajuan yang cocok'
                                : 'Belum ada pengajuan izin',
                            subtitle: _searchCtrl.text.trim().isNotEmpty || _period != 'all' || _statusFilter != 'ALL'
                                ? 'Coba ubah filter periode, jenis, atau kata kunci pencarian.'
                                : 'Ajukan izin atau sakit dengan menyertakan alasan dan surat keterangan jika diperlukan.',
                            actionLabel: _searchCtrl.text.trim().isNotEmpty || _period != 'all' || _statusFilter != 'ALL'
                                ? 'Reset Filter'
                                : 'Buat Pengajuan',
                            onAction: () {
                              if (_searchCtrl.text.trim().isNotEmpty || _period != 'all' || _statusFilter != 'ALL') {
                                setState(() {
                                  _searchCtrl.clear();
                                  _period = 'all';
                                  _statusFilter = 'ALL';
                                });
                                _loadLeaves(showFullLoader: false);
                              } else {
                                _openForm();
                              }
                            },
                          )
                        : Column(
                            children: [
                              for (var i = 0; i < groupedLeaves.length; i++) ...[
                                Builder(builder: (_) {
                                  final group = groupedLeaves[i];
                                  final item = group.first; // newest date
                                  final earliest = group.last; // oldest date
                                  final isMultiDay = group.length > 1;
                                  final isSick = item['status'] == 'SAKIT';
                                  final rawAttUrl = item['attachment_url']?.toString().trim() ?? '';
                                  final attUrl = rawAttUrl.isNotEmpty ? ApiService.instance.resolveMediaUrl(rawAttUrl) : '';
                                  final dateLabel = isMultiDay
                                      ? '${_fmtShortDate(earliest['date']?.toString())} – ${_fmtShortDate(item['date']?.toString())}'
                                      : _fmtShortDate(item['date']?.toString());
                                  return Container(
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(24),
                                    ),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                              decoration: BoxDecoration(
                                                color: isSick ? AppColors.rose : AppColors.primary,
                                                borderRadius: BorderRadius.circular(999),
                                              ),
                                              child: Text(
                                                item['status']?.toString() ?? 'IZIN',
                                                style: const TextStyle(
                                                  fontSize: 10.5,
                                                  fontWeight: FontWeight.w800,
                                                  color: Colors.white,
                                                ),
                                              ),
                                            ),
                                            if (isMultiDay) ...[
                                              const SizedBox(width: 6),
                                              Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                                decoration: BoxDecoration(
                                                  color: AppColors.lime,
                                                  borderRadius: BorderRadius.circular(999),
                                                ),
                                                child: Text(
                                                  '${group.length} Hari',
                                                  style: const TextStyle(
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.w900,
                                                    color: AppColors.charcoal,
                                                  ),
                                                ),
                                              ),
                                            ],
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Text(
                                                dateLabel,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.textMuted),
                                              ),
                                            ),
                                            if (!isMultiDay)
                                              IconButton(
                                                visualDensity: VisualDensity.compact,
                                                icon: const Icon(Icons.edit_outlined, size: 18, color: AppColors.primary),
                                                onPressed: () => _openForm(initial: item),
                                              ),
                                            IconButton(
                                              visualDensity: VisualDensity.compact,
                                              icon: const Icon(Icons.delete_outline_rounded, size: 18, color: AppColors.rose),
                                              onPressed: () => _deleteLeaveGroup(group),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          item['notes']?.toString() ?? '-',
                                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.charcoal, height: 1.4),
                                        ),
                                        if (attUrl.isNotEmpty) ...[
                                          const SizedBox(height: 12),
                                          const Divider(height: 1, color: AppColors.hairline),
                                          const SizedBox(height: 10),
                                          Row(
                                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                            children: [
                                              const Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Icon(Icons.attach_file_rounded, size: 14, color: AppColors.textMuted),
                                                  SizedBox(width: 4),
                                                  Text(
                                                    'Bukti surat / foto',
                                                    style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppColors.textMuted),
                                                  ),
                                                ],
                                              ),
                                              BouncyTap(
                                                onTap: () => showFullScreenImageViewer(
                                                  context,
                                                  imageUrl: attUrl,
                                                  title: 'Lampiran ${item['status'] ?? 'Izin'}',
                                                  subtitle: dateLabel,
                                                ),
                                                child: Container(
                                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                                  decoration: BoxDecoration(
                                                    color: AppColors.charcoal,
                                                    borderRadius: BorderRadius.circular(999),
                                                  ),
                                                  child: const Row(
                                                    mainAxisSize: MainAxisSize.min,
                                                    children: [
                                                      Icon(Icons.photo_outlined, size: 14, color: AppColors.lime),
                                                      SizedBox(width: 6),
                                                      Text(
                                                        'Lihat Lampiran',
                                                        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: AppColors.lime),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ],
                                    ),
                                  );
                                }),
                                if (i < groupedLeaves.length - 1) const SizedBox(height: 10),
                              ],
                            ],
                          ),
                  ),
                ],
              ),
            ),
    );

    if (widget.asPushedPage) {
      return Scaffold(
        appBar: AppBar(title: const Text('Izin & Sakit')),
        body: content,
      );
    }
    return content;
  }
}

class _LeaveFormPage extends StatefulWidget {
  const _LeaveFormPage({this.initialLeave});
  final Map<String, dynamic>? initialLeave;

  @override
  State<_LeaveFormPage> createState() => _LeaveFormPageState();
}

class _LeaveFormPageState extends State<_LeaveFormPage> {
  String _status = 'IZIN';
  DateTime _startDate = DateTime.now();
  DateTime _endDate = DateTime.now();
  final _notesCtrl = TextEditingController();
  XFile? _attachment;
  Uint8List? _attachmentBytes;
  bool _submitting = false;
  late String _idempotencyKey;

  bool get _isEdit => widget.initialLeave != null;

  @override
  void initState() {
    super.initState();
    _idempotencyKey = ApiService.newIdempotencyKey();
    final init = widget.initialLeave;
    if (init != null) {
      _status = init['status']?.toString() == 'SAKIT' ? 'SAKIT' : 'IZIN';
      _notesCtrl.text = init['notes']?.toString() ?? '';
      final parsed = DateTime.tryParse(init['date']?.toString() ?? '');
      if (parsed != null) {
        _startDate = parsed;
        _endDate = parsed;
      }
    }
  }

  @override
  void dispose() {
    _notesCtrl.dispose();
    super.dispose();
  }

  String _fmtDate(DateTime dt) => '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';

  Future<void> _submit() async {
    if (_submitting) return;
    if (_notesCtrl.text.trim().length < 5) {
      AppTopToast.error(context, 'Alasan pengajuan minimal 5 karakter.');
      return;
    }
    setState(() => _submitting = true);
    try {
      final res = _isEdit
          ? await ApiService.instance.updateLeave(
              id: ApiService.asInt(widget.initialLeave!['id']),
              status: _status,
              notes: _notesCtrl.text.trim(),
              date: _fmtDate(_startDate),
              attachment: _attachment,
            )
          : await ApiService.instance.submitLeave(
              status: _status,
              notes: _notesCtrl.text.trim(),
              startDate: _fmtDate(_startDate),
              endDate: _fmtDate(_endDate),
              attachment: _attachment,
              idempotencyKey: _idempotencyKey,
            );
      if (!mounted) return;
      await showActionSuccessDialog(
        context,
        badge: 'PENGAJUAN IZIN',
        title: 'Pengajuan berhasil\ndikirim!',
        subtitle: res['message']?.toString() ?? 'Pengajuan kamu telah dikirim dan menunggu review Admin.',
      );
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) AppTopToast.error(context, e.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Edit Pengajuan' : 'Ajukan Izin / Sakit')),
      body: MobileMaxWidth(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            AppSegmentedFilter<String>(
              value: _status,
              options: const [
                AppSelectOption(value: 'IZIN', label: 'Izin'),
                AppSelectOption(value: 'SAKIT', label: 'Sakit'),
              ],
              onChanged: (v) => setState(() => _status = v),
            ),
            const SizedBox(height: 14),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        Expanded(
                          child: BouncyTap(
                            onTap: () async {
                              final picked = await showDatePicker(
                                context: context,
                                initialDate: _startDate,
                                firstDate: DateTime(_startDate.year - 1),
                                lastDate: DateTime(_startDate.year + 1),
                              );
                              if (picked != null && mounted) {
                                setState(() {
                                  _startDate = picked;
                                  if (_endDate.isBefore(_startDate)) _endDate = _startDate;
                                });
                              }
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                              decoration: BoxDecoration(color: AppColors.surfaceInput, borderRadius: BorderRadius.circular(14)),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(_isEdit ? 'TANGGAL' : 'TANGGAL MULAI', style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: AppColors.textMuted)),
                                  const SizedBox(height: 3),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          _fmtDate(_startDate),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: AppColors.charcoal),
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      const Icon(Icons.calendar_today_rounded, size: 13, color: AppColors.primary),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        if (!_isEdit) ...[
                          const SizedBox(width: 8),
                          Expanded(
                            child: BouncyTap(
                              onTap: () async {
                                final picked = await showDatePicker(
                                  context: context,
                                  initialDate: _endDate,
                                  firstDate: _startDate,
                                  lastDate: DateTime(_startDate.year + 1),
                                );
                                if (picked != null && mounted) setState(() => _endDate = picked);
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                decoration: BoxDecoration(color: AppColors.surfaceInput, borderRadius: BorderRadius.circular(14)),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text('TANGGAL SELESAI', style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: AppColors.textMuted)),
                                    const SizedBox(height: 3),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Expanded(
                                          child: Text(
                                            _fmtDate(_endDate),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: AppColors.charcoal),
                                          ),
                                        ),
                                        const SizedBox(width: 4),
                                        const Icon(Icons.calendar_today_rounded, size: 13, color: AppColors.primary),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: Divider(height: 1)),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                    child: AppTextField(
                      controller: _notesCtrl,
                      label: 'ALASAN PENGAJUAN',
                      requiredMark: true,
                      prefixIcon: Icons.edit_note_rounded,
                      hintText: 'Jelaskan alasan izin / sakit secara singkat...',
                      textCapitalization: TextCapitalization.sentences,
                      minLines: 2,
                      maxLines: 4,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            BouncyTap(
              onTap: () async {
                try {
                  final img = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 75);
                  if (img == null) return;
                  final bytes = await img.readAsBytes();
                  if (mounted) {
                    setState(() {
                      _attachment = img;
                      _attachmentBytes = bytes;
                    });
                  }
                } catch (_) {
                  if (context.mounted) {
                    AppTopToast.error(context, 'Gagal memilih lampiran dari galeri.');
                  }
                }
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        width: 44,
                        height: 44,
                        color: AppColors.surfaceSoft,
                        child: _attachmentBytes != null
                            ? Image.memory(_attachmentBytes!, fit: BoxFit.cover)
                            : const Icon(Icons.attach_file_rounded, color: AppColors.primary, size: 20),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(_attachment == null ? 'Bukti Pendukung (Opsional)' : _attachment!.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                          const Text('Unggah foto surat dokter / bukti (maks. 2MB)', style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
                        ],
                      ),
                    ),
                    if (_attachment != null)
                      IconButton(
                        icon: const Icon(Icons.close_rounded, size: 18, color: AppColors.textMuted),
                        onPressed: () => setState(() {
                          _attachment = null;
                          _attachmentBytes = null;
                        }),
                      )
                    else
                      const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            AppPrimaryPillButton(
              label: _submitting ? 'Menyimpan...' : (_isEdit ? 'Simpan Perubahan' : 'Kirim Pengajuan'),
              icon: Icons.send_rounded,
              loading: _submitting,
              onTap: _submit,
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// 3. KEUANGAN & TAGIHAN (Kos/Boarding, Biaya Bulanan, Pending, Bayar Sekaligus)
// ============================================================================
class PaymentsScreen extends StatefulWidget {
  final bool embeddedInTab;
  const PaymentsScreen({super.key, this.embeddedInTab = false});

  @override
  State<PaymentsScreen> createState() => _PaymentsScreenState();
}

class _PaymentsScreenState extends State<PaymentsScreen> {
  Map<String, dynamic>? _summary;
  List<dynamic> _items = [];
  String _filter = 'ALL';
  bool _loading = true;
  final _rp = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

  @override
  void initState() {
    super.initState();
    CharacterIllustration.precache(const ['assets/characters/payments.svg']);
    _load();
  }

  Future<void> _load({bool showFullLoader = true}) async {
    if (showFullLoader && mounted) setState(() => _loading = true);
    try {
      final res = await ApiService.instance.getPayments();
      if (mounted) {
        setState(() {
          _summary = ApiService.asMap(res['summary']);
          _items = ApiService.asList(res['data']);
        });
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _formatDate(dynamic raw) {
    final s = raw?.toString().trim() ?? '';
    if (s.isEmpty) return '-';
    final dt = DateTime.tryParse(s);
    if (dt == null) return s;
    const months = ['', 'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
    return '${dt.day} ${months[dt.month]} ${dt.year}';
  }

  Future<void> _downloadReceipt(String url) async {
    final cleaned = url.trim();
    if (cleaned.isEmpty) return;
    final opened = await UpdateChecker.instance.openExternalUrl(cleaned);
    if (!opened && mounted) {
      await Clipboard.setData(ClipboardData(text: cleaned));
      if (!mounted) return;
      AppTopToast.info(context, 'Link kwitansi disalin. Buka di browser untuk mengunduh/mencetak PDF.');
    }
  }

  Future<void> _openUploadSheet({int? paymentId, required String title, required int amount}) async {
    XFile? picked;
    Uint8List? previewBytes;
    final notesCtrl = TextEditingController();
    bool uploading = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final bottomInset = MediaQuery.viewInsetsOf(ctx).bottom;
          return Padding(
            padding: EdgeInsets.only(bottom: bottomInset),
            child: Center(
              heightFactor: 1,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: AppSpacing.maxContentWidth),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 22),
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
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(color: AppColors.hairline, borderRadius: BorderRadius.circular(999)),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: const BoxDecoration(color: AppColors.lime, shape: BoxShape.circle),
                            child: const Icon(Icons.upload_file_rounded, color: AppColors.charcoal, size: 21),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  paymentId == null ? 'Bayar Lunas Sekaligus' : 'Upload Bukti Pembayaran',
                                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: AppColors.charcoal),
                                ),
                                Text(
                                  '$title · ${_rp.format(amount)}',
                                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.primary),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      BouncyTap(
                        onTap: uploading
                            ? null
                            : () async {
                                try {
                                  final file = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 85, maxWidth: 1600);
                                  if (file == null) return;
                                  final bytes = await file.readAsBytes();
                                  if (!ctx.mounted) return;
                                  setSheetState(() {
                                    picked = file;
                                    previewBytes = bytes;
                                  });
                                } catch (_) {
                                  if (mounted) {
                                    AppTopToast.error(context, 'Gagal memilih foto bukti transfer.');
                                  }
                                }
                              },
                        child: Container(
                          height: previewBytes == null ? 132 : 190,
                          decoration: BoxDecoration(
                            color: AppColors.surfaceInput,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: previewBytes != null
                              ? Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    Image.memory(previewBytes!, fit: BoxFit.cover),
                                    Positioned(
                                      right: 10,
                                      bottom: 10,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                        decoration: BoxDecoration(color: AppColors.charcoal, borderRadius: BorderRadius.circular(999)),
                                        child: const Text('Ganti Foto', style: TextStyle(color: AppColors.lime, fontSize: 11, fontWeight: FontWeight.w800)),
                                      ),
                                    ),
                                  ],
                                )
                              : const Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.add_photo_alternate_rounded, size: 34, color: AppColors.primary),
                                    SizedBox(height: 8),
                                    Text('Pilih Foto Bukti Transfer', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: AppColors.charcoal)),
                                    SizedBox(height: 2),
                                    Text('Format JPG / PNG maksimal 5MB', style: TextStyle(fontSize: 11.5, color: AppColors.textMuted)),
                                  ],
                                ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      AppTextField(
                        controller: notesCtrl,
                        label: 'CATATAN TRANSFER (OPSIONAL)',
                        prefixIcon: Icons.sticky_note_2_outlined,
                        hintText: 'Contoh: Transfer a.n. Budi via BRI',
                        textCapitalization: TextCapitalization.sentences,
                        textInputAction: TextInputAction.done,
                      ),
                      const SizedBox(height: 16),
                      AppPrimaryPillButton(
                        height: 52,
                        label: uploading ? 'Mengunggah bukti...' : 'Kirim Bukti Pembayaran',
                        icon: Icons.check_rounded,
                        loading: uploading,
                        disabled: picked == null,
                        onTap: () async {
                          setSheetState(() => uploading = true);
                          try {
                            final res = paymentId == null
                                ? await ApiService.instance.payAllPayments(proof: picked!, notes: notesCtrl.text)
                                : await ApiService.instance.uploadPaymentProof(paymentId: paymentId, proof: picked!, notes: notesCtrl.text);
                            if (!ctx.mounted) return;
                            Navigator.pop(ctx);
                            if (!mounted) return;
                            final msg = res['message']?.toString() ?? 'Bukti pembayaran terkirim!';
                            NotificationService.instance.showServerNotification(
                              id: 3003,
                              title: 'Bukti Pembayaran Terkirim ✓',
                              body: '$title · Menunggu verifikasi Admin Griyasoft.',
                            );
                            await Future.wait([
                              showActionSuccessDialog(
                                context,
                                badge: 'BUKTI PEMBAYARAN',
                                title: 'Bukti pembayaran\nberhasil dikirim!',
                                subtitle: msg,
                              ),
                              _load(showFullLoader: false),
                            ]);
                          } catch (e) {
                            if (ctx.mounted) setSheetState(() => uploading = false);
                            if (mounted) {
                              AppTopToast.error(context, e.toString());
                            }
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
    notesCtrl.dispose();
  }

  void _showProofPreview({required String title, required String url}) {
    showFullScreenImageViewer(
      context,
      imageUrl: url,
      title: 'Bukti · $title',
      subtitle: 'Bukti transfer pembayaran',
    );
  }

  @override
  Widget build(BuildContext context) {
    final boardingLabel = _summary?['boarding_label']?.toString() ?? 'Kos / Boarding';
    final monthlyFee = ApiService.asInt(_summary?['monthly_fee']);
    final totalBelum = ApiService.asInt(_summary?['total_belum']);
    final totalLunas = ApiService.asInt(_summary?['total_lunas']);
    final pendingCount = ApiService.asInt(_summary?['pending_count']);

    final filtered = _items.where((p) {
      final item = ApiService.asMap(p);
      if (item == null) return false;
      final st = item['status']?.toString() ?? '';
      if (_filter == 'PENDING') return st == 'BELUM' || st == 'PENDING' || st == 'WAITING';
      if (_filter == 'LUNAS') return st == 'LUNAS';
      return true;
    }).toList();

    final body = MobileMaxWidth(
      child: _loading
          ? const Center(child: AppLoadingIndicator())
          : CharacterRefreshIndicator(
              onRefresh: () => _load(showFullLoader: false),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.only(bottom: widget.embeddedInTab ? 104 : 28),
                children: [
                  AppBlueHeader(
                    borderRadius: 32,
                    padding: EdgeInsets.fromLTRB(
                      18,
                      widget.embeddedInTab ? (MediaQuery.paddingOf(context).top + 16) : 6,
                      18,
                      22,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (widget.embeddedInTab) ...[
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Expanded(
                                child: Text(
                                  'Keuangan & Tagihan',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900, letterSpacing: -0.5),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                decoration: BoxDecoration(color: AppColors.primaryChip, borderRadius: BorderRadius.circular(999)),
                                child: Text('Lunas: ${_rp.format(totalLunas)}', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                        ],
                        Row(
                          children: [
                            Expanded(
                              child: Container(
                                padding: const EdgeInsets.all(15),
                                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22)),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        const Flexible(
                                          child: Text(
                                            'STATUS KOS',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: AppColors.textMuted, letterSpacing: 0.1),
                                          ),
                                        ),
                                        const SizedBox(width: 4),
                                        Container(
                                          width: 28,
                                          height: 28,
                                          decoration: const BoxDecoration(color: AppColors.surfaceSoft, shape: BoxShape.circle),
                                          child: const Icon(Icons.home_outlined, color: AppColors.primary, size: 15),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      alignment: Alignment.centerLeft,
                                      child: Text(boardingLabel, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: AppColors.charcoal)),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Container(
                                padding: const EdgeInsets.all(15),
                                decoration: BoxDecoration(color: AppColors.lime, borderRadius: BorderRadius.circular(22)),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        const Flexible(
                                          child: Text(
                                            'BIAYA BULANAN',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: AppColors.charcoal, letterSpacing: 0.1),
                                          ),
                                        ),
                                        const SizedBox(width: 4),
                                        Container(
                                          width: 28,
                                          height: 28,
                                          decoration: const BoxDecoration(color: AppColors.charcoal, shape: BoxShape.circle),
                                          child: const Icon(Icons.payments_outlined, color: AppColors.lime, size: 15),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      alignment: Alignment.centerLeft,
                                      child: Text(_rp.format(monthlyFee), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: AppColors.charcoal)),
                                    ),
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
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(26),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'TOTAL TAGIHAN PENDING',
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: 0.1,
                                            color: totalBelum > 0 ? AppColors.rose : AppColors.emerald,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          _rp.format(totalBelum),
                                          style: TextStyle(
                                            fontSize: 23,
                                            fontWeight: FontWeight.w900,
                                            letterSpacing: -0.5,
                                            color: totalBelum > 0 ? AppColors.rose : AppColors.emerald,
                                            fontFeatures: const [FontFeature.tabularFigures()],
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          pendingCount > 0 ? '$pendingCount tagihan belum dibayar' : 'Tidak ada tunggakan pending',
                                          style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    width: 54,
                                    height: 54,
                                    padding: const EdgeInsets.all(6),
                                    decoration: BoxDecoration(
                                      color: totalBelum > 0 ? AppColors.roseSoft : AppColors.emeraldSoft,
                                      borderRadius: BorderRadius.circular(18),
                                    ),
                                    child: const CharacterIllustration(
                                      assetPath: 'assets/characters/payments.svg',
                                      onBlueSurface: false,
                                      fallbackIcon: Icons.account_balance_wallet_rounded,
                                    ),
                                  ),
                                ],
                              ),
                              if (pendingCount > 0) ...[
                                const SizedBox(height: 14),
                                BouncyTap(
                                  onTap: () => _openUploadSheet(
                                    paymentId: null,
                                    title: '$pendingCount Tagihan Pending',
                                    amount: totalBelum,
                                  ),
                                  child: Container(
                                    height: 46,
                                    decoration: BoxDecoration(
                                      color: AppColors.rose,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: const Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Icon(Icons.check_circle_outline_rounded, color: Colors.white, size: 18),
                                        SizedBox(width: 8),
                                        Text(
                                          'BAYAR LUNAS SEKALIGUS',
                                          style: TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w800, letterSpacing: 0.1),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),

                        const SizedBox(height: 18),

                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Daftar Tagihan Bulanan', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900, color: AppColors.charcoal, letterSpacing: -0.3)),
                            Text('${filtered.length} item', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.textMuted)),
                          ],
                        ),
                        const SizedBox(height: 10),

                        AppSegmentedFilter<String>(
                          value: _filter,
                          options: const [
                            AppSelectOption(value: 'ALL', label: 'Semua'),
                            AppSelectOption(value: 'PENDING', label: 'Pending'),
                            AppSelectOption(value: 'LUNAS', label: 'Lunas'),
                          ],
                          onChanged: (v) => setState(() => _filter = v),
                        ),
                        const SizedBox(height: 12),

                        if (filtered.isEmpty)
                          const AppEmptyStateCard(
                            assetPath: 'assets/characters/payments.svg',
                            title: 'Tidak ada tagihan di kategori ini',
                            subtitle: 'Semua catatan tagihan kos dan pembinaan bulanan akan tampil di sini.',
                          )
                        else
                          for (var i = 0; i < filtered.length; i++) ...[
                            Builder(builder: (_) {
                              final p = ApiService.asMap(filtered[i]) ?? const <String, dynamic>{};
                              final status = (p['status']?.toString() ?? 'BELUM').toUpperCase();
                              final isLunas = status == 'LUNAS';
                              final isWaiting = status == 'WAITING';
                              final proofUrl = p['proof_url']?.toString();
                              final receiptUrl = p['receipt_url']?.toString();
                              final amountVal = ApiService.asInt(p['amount']);
                              final paymentIdVal = ApiService.asInt(p['id']);
                              final titleText = p['title']?.toString() ?? '-';
                              final periodText = p['period_type']?.toString() ?? 'PERIODE BULANAN';
                              final invoiceCode = paymentIdVal.toString().padLeft(4, '0');
                              final studentName = (_summary?['student_name']?.toString() ?? p['student_name']?.toString() ?? '').trim();

                              final statusBg = isLunas
                                  ? AppColors.lime
                                  : (isWaiting ? AppColors.primary : AppColors.amber);
                              final statusTextColor = isLunas ? AppColors.charcoal : Colors.white;
                              final statusText = isLunas
                                  ? 'LUNAS · ACC'
                                  : (isWaiting ? 'MENUNGGU ACC' : 'BELUM BAYAR');

                              Widget receiptRow(String label, String value, {bool bold = false}) {
                                return Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 4),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        label,
                                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textMuted),
                                      ),
                                      const SizedBox(width: 12),
                                      Flexible(
                                        child: Text(
                                          value,
                                          textAlign: TextAlign.right,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: bold ? FontWeight.w800 : FontWeight.w700,
                                            color: AppColors.charcoal,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }

                              Widget ticketDivider() {
                                return SizedBox(
                                  height: 22,
                                  child: Stack(
                                    alignment: Alignment.center,
                                    children: [
                                      Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 14),
                                        child: LayoutBuilder(
                                          builder: (context, constraints) {
                                            final dashCount = (constraints.maxWidth / 9).floor().clamp(8, 44);
                                            return Row(
                                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                              children: List.generate(
                                                dashCount,
                                                (_) => Container(width: 5, height: 1.5, color: AppColors.hairline),
                                              ),
                                            );
                                          },
                                        ),
                                      ),
                                      Positioned(
                                        left: -10,
                                        child: Container(
                                          width: 20,
                                          height: 20,
                                          decoration: const BoxDecoration(color: AppColors.canvas, shape: BoxShape.circle),
                                        ),
                                      ),
                                      Positioned(
                                        right: -10,
                                        child: Container(
                                          width: 20,
                                          height: 20,
                                          decoration: const BoxDecoration(color: AppColors.canvas, shape: BoxShape.circle),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }

                              return ClipRRect(
                                borderRadius: BorderRadius.circular(24),
                                child: Container(
                                  color: Colors.white,
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [
                                      // Header strip: Kwitansi Resmi (LUNAS) vs Struk Tagihan (BELUM/MENUNGGU)
                                      Container(
                                        padding: const EdgeInsets.fromLTRB(16, 13, 16, 13),
                                        color: isLunas
                                            ? AppColors.charcoal
                                            : (isWaiting ? AppColors.surfaceSoft : AppColors.surfaceInput),
                                        child: Row(
                                          children: [
                                            Container(
                                              width: 34,
                                              height: 34,
                                              decoration: BoxDecoration(
                                                color: isLunas
                                                    ? AppColors.emerald
                                                    : (isWaiting ? AppColors.primary : AppColors.amber),
                                                borderRadius: BorderRadius.circular(10),
                                              ),
                                              child: Icon(
                                                isLunas ? Icons.verified_rounded : Icons.receipt_long_rounded,
                                                size: 18,
                                                color: Colors.white,
                                              ),
                                            ),
                                            const SizedBox(width: 10),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    isLunas ? 'KWITANSI RESMI' : 'STRUK TAGIHAN',
                                                    style: TextStyle(
                                                      fontSize: 10,
                                                      fontWeight: FontWeight.w800,
                                                      letterSpacing: 0.1,
                                                      color: isLunas ? AppColors.lime : AppColors.textMuted,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 1),
                                                  Text(
                                                    isLunas ? 'No. KW-$invoiceCode' : 'No. INV-$invoiceCode',
                                                    style: TextStyle(
                                                      fontSize: 13.5,
                                                      fontWeight: FontWeight.w900,
                                                      color: isLunas ? Colors.white : AppColors.charcoal,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                              decoration: BoxDecoration(color: statusBg, borderRadius: BorderRadius.circular(999)),
                                              child: Text(
                                                statusText,
                                                style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: statusTextColor, letterSpacing: 0.1),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),

                                      // Rincian Struk / Kwitansi
                                      Padding(
                                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
                                        child: Column(
                                          children: [
                                            if (isLunas && studentName.isNotEmpty)
                                              receiptRow('Diterima Dari', studentName, bold: true),
                                            receiptRow(isLunas ? 'Untuk Pembayaran' : 'Periode Tagihan', titleText, bold: true),
                                            receiptRow('Kategori', periodText),
                                            receiptRow('Jatuh Tempo', _formatDate(p['due_date'])),
                                            receiptRow(isLunas ? 'Tanggal Lunas' : 'Tanggal Bayar', _formatDate(p['paid_at'])),
                                          ],
                                        ),
                                      ),

                                      // Garis sobek struk / kwitansi
                                      ticketDivider(),

                                      // Total & Tombol Aksi / Stempel ACC
                                      Padding(
                                        padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
                                        child: Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    isLunas ? 'TOTAL DIBAYAR' : 'TOTAL TAGIHAN',
                                                    style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: AppColors.textMuted, letterSpacing: 0.1),
                                                  ),
                                                  const SizedBox(height: 2),
                                                  Text(
                                                    _rp.format(amountVal),
                                                    maxLines: 1,
                                                    overflow: TextOverflow.ellipsis,
                                                    style: TextStyle(
                                                      fontSize: 18,
                                                      fontWeight: FontWeight.w900,
                                                      color: isLunas ? AppColors.emerald : AppColors.charcoal,
                                                      fontFeatures: const [FontFeature.tabularFigures()],
                                                    ),
                                                  ),
                                                  if (isLunas) ...[
                                                    const SizedBox(height: 4),
                                                    Container(
                                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                                      decoration: BoxDecoration(
                                                        color: AppColors.emerald,
                                                        borderRadius: BorderRadius.circular(6),
                                                      ),
                                                      child: const Row(
                                                        mainAxisSize: MainAxisSize.min,
                                                        children: [
                                                          Icon(Icons.check_circle_rounded, size: 12, color: Colors.white),
                                                          SizedBox(width: 4),
                                                          Text(
                                                            'TERVERIFIKASI ADMIN',
                                                            style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: Colors.white),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                  ],
                                                ],
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            if (!isLunas && !isWaiting)
                                              BouncyTap(
                                                onTap: () => _openUploadSheet(
                                                  paymentId: paymentIdVal,
                                                  title: titleText,
                                                  amount: amountVal,
                                                ),
                                                child: Container(
                                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                                  decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(999)),
                                                  child: const Row(
                                                    mainAxisSize: MainAxisSize.min,
                                                    children: [
                                                      Icon(Icons.upload_rounded, color: Colors.white, size: 15),
                                                      SizedBox(width: 6),
                                                      Text('UPLOAD BUKTI', style: TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w800)),
                                                    ],
                                                  ),
                                                ),
                                              )
                                            else
                                              Wrap(
                                                spacing: 6,
                                                runSpacing: 6,
                                                alignment: WrapAlignment.end,
                                                children: [
                                                  if (isLunas && receiptUrl != null && receiptUrl.isNotEmpty)
                                                    BouncyTap(
                                                      onTap: () => _downloadReceipt(receiptUrl),
                                                      child: Container(
                                                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                                        decoration: BoxDecoration(color: AppColors.charcoal, borderRadius: BorderRadius.circular(999)),
                                                        child: const Row(
                                                          mainAxisSize: MainAxisSize.min,
                                                          children: [
                                                            Icon(Icons.download_rounded, color: AppColors.lime, size: 14),
                                                            SizedBox(width: 5),
                                                            Text('Unduh Kwitansi', style: TextStyle(color: AppColors.lime, fontSize: 11.5, fontWeight: FontWeight.w800)),
                                                          ],
                                                        ),
                                                      ),
                                                    ),
                                                  if (proofUrl != null && proofUrl.isNotEmpty)
                                                    BouncyTap(
                                                      onTap: () => _showProofPreview(title: titleText, url: proofUrl),
                                                      child: Container(
                                                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                                        decoration: BoxDecoration(color: AppColors.surfaceSoft, borderRadius: BorderRadius.circular(999)),
                                                        child: const Text('Lihat Bukti', style: TextStyle(color: AppColors.primary, fontSize: 11.5, fontWeight: FontWeight.w800)),
                                                      ),
                                                    ),
                                                  if (isWaiting)
                                                    BouncyTap(
                                                      onTap: () => _openUploadSheet(
                                                        paymentId: paymentIdVal,
                                                        title: titleText,
                                                        amount: amountVal,
                                                      ),
                                                      child: Container(
                                                        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
                                                        decoration: BoxDecoration(color: AppColors.charcoal, borderRadius: BorderRadius.circular(999)),
                                                        child: const Text('Ganti', style: TextStyle(color: AppColors.lime, fontSize: 11.5, fontWeight: FontWeight.w800)),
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
                              );
                            }),
                            if (i < filtered.length - 1) const SizedBox(height: 12),
                          ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );

    if (widget.embeddedInTab) return body;
    return Scaffold(
      appBar: AppBar(title: const Text('Keuangan & Tagihan')),
      body: body,
    );
  }
}

// ============================================================================
// 4. KIRIM TESTIMONI (Open-Source Human Character Hero)
// ============================================================================
class TestimonialScreen extends StatefulWidget {
  const TestimonialScreen({super.key});

  @override
  State<TestimonialScreen> createState() => _TestimonialScreenState();
}

class _TestimonialScreenState extends State<TestimonialScreen> {
  final _quoteCtrl = TextEditingController();
  int _rating = 5;
  XFile? _photo;
  Uint8List? _photoBytes;
  bool _submitting = false;
  bool _loadingHistory = true;
  List<dynamic> _history = [];
  int? _editingId;

  static const _labels = ['', 'Kurang', 'Cukup', 'Baik', 'Sangat Baik', 'Luar Biasa!'];

  @override
  void initState() {
    super.initState();
    CharacterIllustration.precache(const ['assets/characters/testimonial.svg']);
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    try {
      final res = await ApiService.instance.getTestimonials();
      if (!mounted) return;
      setState(() {
        _history = ApiService.asList(res['data']);
        _loadingHistory = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loadingHistory = false);
    }
  }

  void _startEdit(Map<String, dynamic> item) {
    final id = int.tryParse(item['id']?.toString() ?? '');
    if (id == null) return;
    setState(() {
      _editingId = id;
      _quoteCtrl.text = item['quote']?.toString() ?? '';
      _rating = (int.tryParse(item['rating']?.toString() ?? '5') ?? 5).clamp(1, 5);
      _photo = null;
      _photoBytes = null;
    });
  }

  void _cancelEdit() {
    setState(() {
      _editingId = null;
      _quoteCtrl.clear();
      _rating = 5;
      _photo = null;
      _photoBytes = null;
    });
  }

  @override
  void dispose() {
    _quoteCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_quoteCtrl.text.trim().isEmpty) {
      AppTopToast.error(context, 'Tuliskan kesan pengalaman PKL Anda terlebih dahulu.');
      return;
    }
    setState(() => _submitting = true);
    try {
      final isEdit = _editingId != null;
      final res = isEdit
          ? await ApiService.instance.updateTestimonial(
              id: _editingId!,
              quote: _quoteCtrl.text.trim(),
              rating: _rating,
              photo: _photo,
            )
          : await ApiService.instance.submitTestimonial(
              quote: _quoteCtrl.text.trim(),
              rating: _rating,
              photo: _photo,
            );
      if (!mounted) return;
      _quoteCtrl.clear();
      setState(() {
        _editingId = null;
        _rating = 5;
        _photo = null;
        _photoBytes = null;
      });
      await Future.wait([
        showActionSuccessDialog(
          context,
          badge: 'TESTIMONI PKL',
          title: isEdit ? 'Testimoni kamu\nberhasil diperbarui!' : 'Terima kasih atas\ntestimoni kamu!',
          subtitle: res['message']?.toString() ?? 'Kesan dan pengalaman PKL kamu sudah tersimpan.',
        ),
        _loadHistory(),
      ]);
    } catch (e) {
      if (mounted) AppTopToast.error(context, e.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Testimoni Alumni PKL')),
      body: MobileMaxWidth(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 28),
          children: [
            AppBlueHeader(
              borderRadius: 32,
              padding: const EdgeInsets.fromLTRB(18, 6, 18, 22),
              child: Container(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(color: AppColors.lime, borderRadius: BorderRadius.circular(24)),
                child: Row(
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Bagikan Pengalaman Seru', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: AppColors.charcoal, letterSpacing: -0.2)),
                          SizedBox(height: 2),
                          Text('Ceritamu selama PKL di Griyasoft & tampil di website', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: Color(0xCC121316))),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      width: 68,
                      height: 58,
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const CharacterIllustration(
                        assetPath: 'assets/characters/testimonial.svg',
                        onBlueSurface: false,
                        fallbackIcon: Icons.star_rounded,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(26),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          child: Column(
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: List.generate(5, (i) {
                                  final star = i + 1;
                                  final selected = star <= _rating;
                                  return BouncyTap(
                                    onTap: () {
                                      HapticFeedback.selectionClick();
                                      setState(() => _rating = star);
                                    },
                                    scaleDown: 0.86,
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 4),
                                      child: AnimatedScale(
                                        scale: selected ? 1.08 : 0.94,
                                        duration: const Duration(milliseconds: 180),
                                        child: Icon(
                                          selected ? Icons.star_rounded : Icons.star_outline_rounded,
                                          color: selected ? AppColors.primary : AppColors.textMuted,
                                          size: 36,
                                        ),
                                      ),
                                    ),
                                  );
                                }),
                              ),
                              const SizedBox(height: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                                decoration: BoxDecoration(color: AppColors.lime, borderRadius: BorderRadius.circular(999)),
                                child: Text(_labels[_rating], style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: AppColors.charcoal)),
                              ),
                            ],
                          ),
                        ),
                        const Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: Divider(height: 1)),
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: AppTextField(
                            controller: _quoteCtrl,
                            label: 'APA KESAN ANDA SELAMA PKL?',
                            requiredMark: true,
                            prefixIcon: Icons.format_quote_rounded,
                            hintText: 'Tulis testimoni atau pesan selama PKL di Griyasoft...',
                            textCapitalization: TextCapitalization.sentences,
                            minLines: 3,
                            maxLines: 5,
                            showCounter: true,
                          ),
                        ),
                        const Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: Divider(height: 1)),
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('FOTO PROFIL (OPSIONAL)', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: AppColors.primary)),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  GestureDetector(
                                    onTap: _photoBytes != null
                                        ? () => showFullScreenImageViewer(
                                              context,
                                              imageBytes: _photoBytes,
                                              title: 'Foto Testimoni',
                                            )
                                        : null,
                                    child: Container(
                                      width: 58,
                                      height: 58,
                                      decoration: BoxDecoration(
                                        color: AppColors.surfaceInput,
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                      clipBehavior: Clip.antiAlias,
                                      child: _photoBytes != null
                                          ? Image.memory(_photoBytes!, fit: BoxFit.cover)
                                          : const Icon(Icons.image_outlined, color: AppColors.textMuted),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        BouncyTap(
                                          onTap: () async {
                                            try {
                                              final img = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 80, maxWidth: 800);
                                              if (img == null) return;
                                              final bytes = await img.readAsBytes();
                                              if (!mounted) return;
                                              setState(() {
                                                _photo = img;
                                                _photoBytes = bytes;
                                              });
                                            } catch (_) {
                                              if (context.mounted) {
                                                AppTopToast.error(context, 'Gagal memilih foto dari galeri.');
                                              }
                                            }
                                          },
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                            decoration: BoxDecoration(
                                              color: AppColors.surfaceSoft,
                                              borderRadius: BorderRadius.circular(12),
                                            ),
                                            child: Text(_photo == null ? 'Pilih Foto Baru' : 'Ganti Foto', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.primary)),
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        const Text('Foto formal/semi-formal yang rapi. Max 2MB.', style: TextStyle(fontSize: 10.5, color: AppColors.textMuted)),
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
                  const SizedBox(height: 16),
                  if (_editingId != null) ...[
                    Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.edit_rounded, size: 16, color: AppColors.lime),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Text(
                              'Sedang mengedit testimoni',
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Colors.white),
                            ),
                          ),
                          GestureDetector(
                            onTap: _cancelEdit,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(color: AppColors.lime, borderRadius: BorderRadius.circular(999)),
                              child: const Text('Batal', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: AppColors.charcoal)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  AppPrimaryPillButton(
                    label: _submitting
                        ? 'Menyimpan...'
                        : (_editingId != null ? 'Simpan Perubahan Testimoni' : 'Kirim Testimoni Sekarang'),
                    icon: _editingId != null ? Icons.check_rounded : Icons.send_rounded,
                    loading: _submitting,
                    onTap: _submit,
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'RIWAYAT TESTIMONI KAMU',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 0.4, color: AppColors.textMuted),
                  ),
                  const SizedBox(height: 10),
                  if (_loadingHistory)
                    const Center(child: Padding(padding: EdgeInsets.all(16), child: AppLoadingIndicator()))
                  else if (_history.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
                      child: const Text(
                        'Belum ada testimoni yang dikirim.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.textMuted),
                      ),
                    )
                  else
                    ..._history.map((raw) {
                      final item = ApiService.asMap(raw) ?? const <String, dynamic>{};
                      final ratingVal = (int.tryParse(item['rating']?.toString() ?? '5') ?? 5).clamp(1, 5);
                      final rawUrl = item['photo_url']?.toString().trim() ?? '';
                      final photoUrl = rawUrl.isNotEmpty ? ApiService.instance.resolveMediaUrl(rawUrl) : '';
                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22)),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: List.generate(
                                    5,
                                    (idx) => Icon(
                                      idx < ratingVal ? Icons.star_rounded : Icons.star_border_rounded,
                                      size: 16,
                                      color: AppColors.amber,
                                    ),
                                  ),
                                ),
                                const Spacer(),
                                BouncyTap(
                                  onTap: () => _startEdit(item),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: AppColors.charcoal,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(Icons.edit_rounded, size: 13, color: AppColors.lime),
                                        SizedBox(width: 4),
                                        Text('Edit', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.lime)),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              item['quote']?.toString() ?? '-',
                              style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: AppColors.charcoal, height: 1.45),
                            ),
                            if (photoUrl.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              GestureDetector(
                                onTap: () => showFullScreenImageViewer(
                                  context,
                                  imageUrl: photoUrl,
                                  title: 'Foto Testimoni',
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(14),
                                  child: AppCachedImage(
                                    url: photoUrl,
                                    height: 120,
                                    width: double.infinity,
                                    fit: BoxFit.cover,
                                    errorWidget: const SizedBox.shrink(),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      );
                    }),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// 5. SETTING — PUSAT MENU & PENGATURAN (Tab 4 di Bottom Nav — Tetap Aktif Saat Pending)
// ============================================================================
class SettingsScreen extends StatefulWidget {
  final void Function(int tabIndex) onSelectTab;
  final bool isPending;
  final Map<String, dynamic>? pendingProfile;
  final bool checkingApproval;
  final Future<void> Function({bool showFeedback})? onRecheckApproval;

  const SettingsScreen({
    super.key,
    required this.onSelectTab,
    this.isPending = false,
    this.pendingProfile,
    this.checkingApproval = false,
    this.onRecheckApproval,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  Map<String, dynamic>? _user;
  Map<String, dynamic>? _fallbackProfile;
  int _attendedDays = 0;
  int _journalsCount = 0;
  String _appVersionLabel = '';
  bool _checkingUpdate = false;
  bool _soundEnabled = true;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
    NotificationService.instance.isSoundEnabled().then((enabled) {
      if (mounted) setState(() => _soundEnabled = enabled);
    });
    UpdateChecker.instance.getLocalVersion().then((info) {
      if (mounted) setState(() => _appVersionLabel = info.displayLabel);
    });
  }

  Future<void> _load({bool showFullLoader = true}) async {
    if (showFullLoader && mounted) setState(() => _loading = true);
    _fallbackProfile = widget.pendingProfile ?? await ApiService.instance.getPendingProfile();
    if (!widget.isPending) {
      try {
        final results = await Future.wait([
          ApiService.instance.me().catchError((_) => <String, dynamic>{}),
          ApiService.instance.getAttendanceHistory().catchError((_) => <String, dynamic>{}),
          ApiService.instance.getJournals().catchError((_) => <dynamic>[]),
        ]);
        if (mounted) {
          final meRes = ApiService.asMap(results[0]);
          final histRes = ApiService.asMap(results[1]);
          final histSummary = ApiService.asMap(histRes?['summary']);
          final hadir = ApiService.asInt(histSummary?['hadir']);
          final late = ApiService.asInt(histSummary?['terlambat']);
          final journals = ApiService.asList(results[2]);
          setState(() {
            _user = ApiService.asMap(meRes?['user']) ?? _user;
            _attendedDays = hadir + late;
            _journalsCount = journals.length;
          });
        }
      } catch (_) {}
    }
    if (mounted) setState(() => _loading = false);
  }

  String _formatIndoShortDate(DateTime dt) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
    return '${dt.day.toString().padLeft(2, '0')} ${months[dt.month - 1]} ${dt.year}';
  }

  (String periodLabel, int currentDay, int totalDays, int progressPct) _computePklProgress(Map<String, dynamic>? student) {
    final startRaw = student?['start_date']?.toString() ?? _fallbackProfile?['start_date']?.toString();
    final endRaw = student?['end_date']?.toString() ?? _fallbackProfile?['end_date']?.toString();
    final start = startRaw != null ? DateTime.tryParse(startRaw) : null;
    final end = endRaw != null ? DateTime.tryParse(endRaw) : null;
    if (start == null || end == null || !end.isAfter(start)) {
      return ('Periode PKL Aktif', _attendedDays, 120, 0);
    }
    final totalDays = end.difference(start).inDays + 1;
    final now = DateTime.now();
    final todayDate = DateTime(now.year, now.month, now.day);
    final elapsed = todayDate.difference(DateTime(start.year, start.month, start.day)).inDays + 1;
    final currentDay = elapsed.clamp(0, totalDays);
    final pct = ((currentDay / totalDays) * 100).round().clamp(0, 100);
    return ('${_formatIndoShortDate(start)} – ${_formatIndoShortDate(end)}', currentDay, totalDays, pct);
  }

  void _showPendingLockedToast(String featureName) {
    AppTopToast.info(context, '$featureName belum bisa dipakai sampai akun disetujui (Approved) Admin.');
  }

  Widget _lockedChip() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: AppColors.surfaceSecondary, borderRadius: BorderRadius.circular(999)),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.lock_outline_rounded, size: 12, color: AppColors.textMuted),
          SizedBox(width: 4),
          Text('Pending', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: AppColors.textMuted)),
        ],
      ),
    );
  }

  Future<void> _confirmLogout() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog.adaptive(
        title: const Text('Keluar Akun?'),
        content: const Text('Sesi akun akan diakhiri.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Keluar')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await ApiService.instance.logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const LoginScreen()), (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final student = ApiService.asMap(_user?['student']);
    final profileFallback = widget.pendingProfile ?? _fallbackProfile;
    final rawName = (_user?['name']?.toString() ?? profileFallback?['name']?.toString() ?? '').trim();
    final subInfo = student?['school']?.toString() ??
        profileFallback?['school']?.toString() ??
        _user?['email']?.toString() ??
        profileFallback?['email']?.toString() ??
        '-';
    final genderRaw = student?['gender']?.toString() ?? profileFallback?['gender']?.toString();
    final (periodLabel, currentDay, totalDays, progressPct) = _computePklProgress(student);
    final mentorName = student?['mentor']?.toString() ?? 'Belum ditentukan';

    return MobileMaxWidth(
      child: _loading
          ? const Center(child: AppLoadingIndicator())
          : CharacterRefreshIndicator(
              onRefresh: () => _load(showFullLoader: false),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.only(bottom: 104),
              children: [
                AppBlueHeader(
                  borderRadius: 32,
                  padding: EdgeInsets.fromLTRB(18, MediaQuery.paddingOf(context).top + 16, 18, 22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Pengaturan & Fitur', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900, letterSpacing: -0.5)),
                      const SizedBox(height: 14),
                      BouncyTap(
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => ProfileScreen(pendingProfile: profileFallback)),
                        ),
                        child: Container(
                          padding: const EdgeInsets.all(15),
                          decoration: BoxDecoration(color: AppColors.lime, borderRadius: BorderRadius.circular(24)),
                          child: Row(
                            children: [
                              UserAvatarView(
                                size: 54,
                                gender: genderRaw,
                                borderColor: AppColors.charcoal,
                                borderWidth: 2,
                                showEditBadge: true,
                                onTap: () => showAvatarPickerSheet(context, gender: genderRaw),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(rawName.isEmpty ? 'Siswa PKL' : rawName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.charcoal, fontSize: 16, fontWeight: FontWeight.w900)),
                                    Text(subInfo.isEmpty ? '-' : subInfo, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.charcoalSoft, fontSize: 12, fontWeight: FontWeight.w600)),
                                    if (widget.isPending) ...[
                                      const SizedBox(height: 5),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                        decoration: BoxDecoration(color: AppColors.charcoal, borderRadius: BorderRadius.circular(999)),
                                        child: const Text('MENUNGGU APPROVAL', style: TextStyle(color: AppColors.lime, fontSize: 9.5, fontWeight: FontWeight.w800, letterSpacing: 0.1)),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(color: AppColors.charcoal, borderRadius: BorderRadius.circular(999)),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text('Profil', style: TextStyle(color: AppColors.lime, fontSize: 11.5, fontWeight: FontWeight.w800)),
                                    SizedBox(width: 2),
                                    Icon(Icons.chevron_right_rounded, color: AppColors.lime, size: 15),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (!widget.isPending) ...[
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(26),
                          ),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'PKL · $periodLabel',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.primary),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'Hari ke-$currentDay dari $totalDays hari',
                                          style: const TextStyle(
                                            fontSize: 15.5,
                                            fontWeight: FontWeight.w900,
                                            color: AppColors.charcoal,
                                            letterSpacing: -0.3,
                                            fontFeatures: [FontFeature.tabularFigures()],
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                          decoration: BoxDecoration(
                                            color: AppColors.surfaceSoft,
                                            borderRadius: BorderRadius.circular(10),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              const Icon(Icons.support_agent_rounded, size: 14, color: AppColors.primary),
                                              const SizedBox(width: 6),
                                              Flexible(
                                                child: Text(
                                                  'Mentor: $mentorName',
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                  style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.charcoal),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  SizedBox(
                                    width: 62,
                                    height: 62,
                                    child: Stack(
                                      fit: StackFit.expand,
                                      children: [
                                        CircularProgressIndicator(
                                          value: progressPct / 100.0,
                                          strokeWidth: 6.5,
                                          strokeCap: StrokeCap.round,
                                          backgroundColor: AppColors.surfaceSecondary,
                                          valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primary),
                                        ),
                                        Center(
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(
                                                '$progressPct%',
                                                style: const TextStyle(
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w900,
                                                  color: AppColors.charcoal,
                                                  fontFeatures: [FontFeature.tabularFigures()],
                                                ),
                                              ),
                                              const Text(
                                                'PROGRES',
                                                style: TextStyle(fontSize: 7, fontWeight: FontWeight.w800, color: AppColors.textMuted),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              const Divider(height: 1),
                              const SizedBox(height: 14),
                              IntrinsicHeight(
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: _SettingsStatItem(
                                        value: '$_attendedDays',
                                        label: 'Hadir',
                                        onTap: () => Navigator.of(context).push(
                                          MaterialPageRoute(builder: (_) => const AttendanceHistoryScreen(asPushedPage: true)),
                                        ),
                                      ),
                                    ),
                                    const VerticalDivider(width: 1, thickness: 1, indent: 2, endIndent: 2, color: AppColors.hairline),
                                    Expanded(
                                      child: _SettingsStatItem(
                                        value: '$_journalsCount',
                                        label: 'Jurnal',
                                        onTap: () => Navigator.of(context).push(
                                          MaterialPageRoute(builder: (_) => const JournalScreen()),
                                        ),
                                      ),
                                    ),
                                    const VerticalDivider(width: 1, thickness: 1, indent: 2, endIndent: 2, color: AppColors.hairline),
                                    Expanded(
                                      child: _SettingsStatItem(
                                        value: '#$currentDay',
                                        label: '/$totalDays Hari',
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),
                      ],
                      const Padding(
                        padding: EdgeInsets.only(left: 4, bottom: 8),
                        child: Text('AKUN', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 0.1, color: AppColors.textMuted)),
                      ),
                      IosInsetGroupedList(
                        children: [
                          IosGroupedActionRow(
                            leadingIcon: Icons.person_outline_rounded,
                            title: 'Profil Saya',
                            showChevron: true,
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(builder: (_) => ProfileScreen(pendingProfile: profileFallback)),
                            ),
                          ),
                          IosGroupedActionRow(
                            leadingIcon: Icons.face_retouching_natural_rounded,
                            title: 'Ganti Avatar / Foto Profil',
                            showChevron: true,
                            onTap: () => showAvatarPickerSheet(context, gender: genderRaw),
                          ),
                          if (widget.isPending && widget.onRecheckApproval != null)
                            IosGroupedActionRow(
                              leadingIcon: Icons.verified_user_outlined,
                              title: 'Cek Status Approval',
                              trailingWidget: widget.checkingApproval
                                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                                  : null,
                              showChevron: !widget.checkingApproval,
                              onTap: widget.checkingApproval ? null : () => widget.onRecheckApproval!(showFeedback: true),
                            ),
                          IosGroupedActionRow(
                            leadingIcon: Icons.system_update_rounded,
                            title: 'Cek Update Aplikasi',
                            trailingWidget: _checkingUpdate
                                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                                : (_appVersionLabel.isEmpty
                                    ? null
                                    : Text(
                                        _appVersionLabel,
                                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textMuted),
                                      )),
                            showChevron: !_checkingUpdate,
                            onTap: _checkingUpdate
                                ? null
                                : () async {
                                    setState(() => _checkingUpdate = true);
                                    try {
                                      await UpdateChecker.instance.checkIfAvailable(context, silent: false);
                                    } finally {
                                      if (mounted) setState(() => _checkingUpdate = false);
                                    }
                                  },
                          ),
                          IosGroupedActionRow(
                            leadingIcon: Icons.notifications_active_outlined,
                            title: 'Suara & Getar Notifikasi',
                            trailingWidget: Transform.scale(
                              scale: 0.85,
                              child: Switch.adaptive(
                                value: _soundEnabled,
                                activeTrackColor: AppColors.primary,
                                onChanged: (val) async {
                                  setState(() => _soundEnabled = val);
                                  await NotificationService.instance.setSoundEnabled(val);
                                  if (val) {
                                    NotificationService.instance.playSuccess();
                                  }
                                },
                              ),
                            ),
                            showChevron: false,
                            onTap: () async {
                              final next = !_soundEnabled;
                              setState(() => _soundEnabled = next);
                              await NotificationService.instance.setSoundEnabled(next);
                              if (next) {
                                NotificationService.instance.playSuccess();
                              }
                            },
                          ),
                          IosGroupedActionRow(
                            leadingIcon: Icons.auto_awesome_rounded,
                            title: 'Panduan Aplikasi',
                            showChevron: true,
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(builder: (_) => const AppGuideScreen()),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      const Padding(
                        padding: EdgeInsets.only(left: 4, bottom: 8),
                        child: Text('PRESENSI & AKTIVITAS', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 0.1, color: AppColors.textMuted)),
                      ),
                      IosInsetGroupedList(
                        children: [
                          IosGroupedActionRow(
                            leadingIcon: Icons.bar_chart_rounded,
                            title: 'Riwayat Presensi',
                            trailingWidget: widget.isPending ? _lockedChip() : null,
                            showChevron: !widget.isPending,
                            onTap: widget.isPending
                                ? () => _showPendingLockedToast('Riwayat Presensi')
                                : () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AttendanceHistoryScreen(asPushedPage: true))),
                          ),
                          IosGroupedActionRow(
                            leadingIcon: Icons.menu_book_rounded,
                            title: 'Jurnal & Logbook Harian',
                            trailingWidget: widget.isPending ? _lockedChip() : null,
                            showChevron: !widget.isPending,
                            onTap: widget.isPending
                                ? () => _showPendingLockedToast('Jurnal & Logbook Harian')
                                : () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const JournalScreen())),
                          ),
                          IosGroupedActionRow(
                            leadingIcon: Icons.event_note_rounded,
                            title: 'Izin & Sakit',
                            trailingWidget: widget.isPending ? _lockedChip() : null,
                            showChevron: !widget.isPending,
                            onTap: widget.isPending
                                ? () => _showPendingLockedToast('Izin & Sakit')
                                : () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const LeaveScreen())),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      const Padding(
                        padding: EdgeInsets.only(left: 4, bottom: 8),
                        child: Text('LAYANAN PKL', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 0.1, color: AppColors.textMuted)),
                      ),
                      IosInsetGroupedList(
                        children: [
                          IosGroupedActionRow(
                            leadingIcon: Icons.payments_outlined,
                            title: 'Keuangan & Tagihan',
                            trailingWidget: widget.isPending ? _lockedChip() : null,
                            showChevron: !widget.isPending,
                            onTap: widget.isPending
                                ? () => _showPendingLockedToast('Keuangan & Tagihan')
                                : () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PaymentsScreen())),
                          ),
                          IosGroupedActionRow(
                            leadingIcon: Icons.star_outline_rounded,
                            title: 'Kirim Testimoni',
                            trailingWidget: widget.isPending ? _lockedChip() : null,
                            showChevron: !widget.isPending,
                            onTap: widget.isPending
                                ? () => _showPendingLockedToast('Kirim Testimoni')
                                : () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const TestimonialScreen())),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),

                      BouncyTap(
                        onTap: _confirmLogout,
                        child: Container(
                          constraints: const BoxConstraints(minHeight: AppSpacing.ctaHeight),
                          decoration: BoxDecoration(
                            color: AppColors.roseSoft,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          alignment: Alignment.center,
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.logout_rounded, size: 17, color: AppColors.rose),
                              SizedBox(width: 8),
                              Text('Keluar Akun', style: TextStyle(color: AppColors.rose, fontWeight: FontWeight.w800, fontSize: 14)),
                            ],
                          ),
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

class _SettingsStatItem extends StatelessWidget {
  const _SettingsStatItem({required this.value, required this.label, this.onTap});
  final String value;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return BouncyTap(
      onTap: onTap,
      scaleDown: 0.95,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 17.5,
              fontWeight: FontWeight.w900,
              color: AppColors.charcoal,
              letterSpacing: -0.3,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 1),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// 6. PROFIL SISWA — DETAIL BIODATA & INFORMASI PKL (Open-Source Human Character)
// ============================================================================
class ProfileScreen extends StatefulWidget {
  final Map<String, dynamic>? pendingProfile;
  const ProfileScreen({super.key, this.pendingProfile});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Map<String, dynamic>? _user;
  Map<String, dynamic>? _schedule;
  Map<String, dynamic>? _fallbackProfile;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    AvatarStore.instance.load();
    CharacterIllustration.precache(const ['assets/characters/profile.svg']);
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    _fallbackProfile = widget.pendingProfile ?? await ApiService.instance.getPendingProfile();
    final fbGender = _fallbackProfile?['gender']?.toString();
    if (fbGender != null && fbGender.isNotEmpty) {
      await AvatarStore.instance.setGender(fbGender);
    }
    try {
      final token = await ApiService.instance.getToken();
      if (token != null && token.isNotEmpty) {
        final res = await ApiService.instance.me();
        if (mounted) {
          setState(() {
            _user = ApiService.asMap(res['user']);
            _schedule = ApiService.asMap(res['schedule']);
          });
        }
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _formatMajor(String? raw) {
    if (raw == null || raw.trim().isEmpty) return '-';
    final s = raw.trim();
    if (s != s.toUpperCase()) return s;
    const keepLower = {'dan', 'di', 'ke', 'dari', 'yang'};
    return s.split(RegExp(r'\s+')).asMap().entries.map((e) {
      final w = e.value.toLowerCase();
      if (w.isEmpty) return w;
      if (e.key > 0 && keepLower.contains(w)) return w;
      if (w.length <= 3 && {'rpl', 'tkj', 'dkv', 'mm', 'pplg', 'tjkt'}.contains(w)) {
        return w.toUpperCase();
      }
      return w[0].toUpperCase() + w.substring(1);
    }).join(' ');
  }

  @override
  Widget build(BuildContext context) {
    final student = ApiService.asMap(_user?['student']);
    final fb = _fallbackProfile;
    final rawName = (_user?['name']?.toString() ?? fb?['name']?.toString() ?? '').trim();
    final email = _user?['email']?.toString() ?? fb?['email']?.toString() ?? '-';
    final pklStatus = student?['status']?.toString() ?? fb?['status']?.toString() ?? 'APPROVED';
    final isApproved = pklStatus.toUpperCase() == 'APPROVED';

    String fmtD(String? raw) {
      final dt = DateTime.tryParse(raw ?? '');
      if (dt == null) return '-';
      const m = ['', 'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
      return '${dt.day.toString().padLeft(2, '0')} ${m[dt.month]} ${dt.year}';
    }

    final startStr = fmtD(student?['start_date']?.toString() ?? fb?['start_date']?.toString());
    final endStr = fmtD(student?['end_date']?.toString() ?? fb?['end_date']?.toString());
    final periodLabel = (startStr != '-' && endStr != '-')
        ? '$startStr - $endStr'
        : (fb?['period']?.toString() ?? '-');
    final genderRaw = (student?['gender']?.toString() ?? fb?['gender']?.toString() ?? '').toUpperCase();
    final genderLabel = genderRaw.contains('PEREMPUAN') ? 'Perempuan' : (genderRaw.contains('LAKI') ? 'Laki-laki' : '-');
    final hasLaptop = (student?['has_laptop'] ?? fb?['has_laptop']) == true;
    final isBoarding = (student?['is_boarding'] ?? fb?['is_boarding']) == true;
    final schoolName = student?['school']?.toString() ?? fb?['school']?.toString() ?? '-';
    final majorName = student?['major']?.toString() ?? fb?['major']?.toString();

    return Scaffold(
      appBar: AppBar(title: const Text('Profil Siswa')),
      body: MobileMaxWidth(
        child: _loading
            ? const Center(child: AppLoadingIndicator())
            : CharacterRefreshIndicator(
                onRefresh: _loadProfile,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.only(bottom: 28),
                  children: [
                    AppBlueHeader(
                      borderRadius: 32,
                      padding: const EdgeInsets.fromLTRB(18, 6, 18, 22),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(color: AppColors.lime, borderRadius: BorderRadius.circular(26)),
                        child: Row(
                          children: [
                            UserAvatarView(
                              size: 62,
                              gender: genderRaw,
                              borderColor: Colors.white,
                              borderWidth: 2.5,
                              showEditBadge: true,
                              onTap: () => showAvatarPickerSheet(context, gender: genderRaw),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(rawName.isEmpty ? '-' : rawName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.charcoal, fontSize: 17, fontWeight: FontWeight.w900)),
                                  const SizedBox(height: 1),
                                  Text(email, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.charcoalSoft, fontSize: 12.5, fontWeight: FontWeight.w600)),
                                  const SizedBox(height: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(color: AppColors.charcoal, borderRadius: BorderRadius.circular(999)),
                                    child: Text(
                                      isApproved ? 'STATUS AKTIF' : 'MENUNGGU APPROVAL',
                                      style: const TextStyle(color: AppColors.lime, fontSize: 10, fontWeight: FontWeight.w800),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Padding(
                            padding: EdgeInsets.only(left: 4, bottom: 8),
                            child: Text('BIODATA PKL', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 0.1, color: AppColors.textMuted)),
                          ),
                          IosInsetGroupedList(
                            children: [
                              IosGroupedActionRow(title: 'Sekolah', trailingText: schoolName.isEmpty ? '-' : schoolName),
                              IosGroupedActionRow(title: 'Jenis Kelamin', trailingText: genderLabel),
                              IosGroupedActionRow(title: 'Jurusan', trailingText: _formatMajor(majorName)),
                              IosGroupedActionRow(title: 'Masa PKL', trailingText: periodLabel),
                              IosGroupedActionRow(title: 'Mentor', trailingText: student?['mentor']?.toString() ?? 'Belum ditentukan'),
                              IosGroupedActionRow(title: 'Laptop', trailingText: hasLaptop ? 'Membawa Sendiri' : 'Pinjam Kantor', trailingColor: AppColors.primary),
                              IosGroupedActionRow(title: 'Tempat Tinggal', trailingText: isBoarding ? 'Kos / Boarding' : 'Reguler / PP'),
                              IosGroupedActionRow(title: 'Lokasi Kantor', trailingText: _schedule?['name']?.toString() ?? 'Griyasoft HQ'),
                              IosGroupedActionRow(
                                title: 'Status',
                                trailingWidget: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: isApproved ? AppColors.emerald : AppColors.amber,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    isApproved ? 'AKTIF' : 'PENDING',
                                    style: const TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white,
                                    ),
                                  ),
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
