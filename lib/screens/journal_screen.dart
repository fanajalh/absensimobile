import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../core/api_service.dart';
import '../core/theme.dart';
import '../core/widgets.dart';

/// Polished Electric Blue + Acid Lime + Jet Black Jurnal PKL Screen with Open-Source Human Character.
class JournalScreen extends StatefulWidget {
  final bool asPushedPage;
  const JournalScreen({super.key, this.asPushedPage = true});

  @override
  State<JournalScreen> createState() => _JournalScreenState();
}

class _JournalScreenState extends State<JournalScreen> {
  bool _loading = true;
  List<dynamic> _journals = [];
  String _period = 'all'; // all | week | month
  String _statusFilter = 'ALL'; // ALL | PENDING | APPROVED | REVISION
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    CharacterIllustration.precache(const ['assets/characters/journal_notes.svg']);
    _loadJournals();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadJournals({bool showFullLoader = true}) async {
    if (showFullLoader && mounted) setState(() => _loading = true);
    try {
      final list = await ApiService.instance.getJournals(
        period: _period,
        status: _statusFilter,
        search: _searchCtrl.text.trim(),
      );
      if (mounted) setState(() => _journals = list);
    } catch (e) {
      if (mounted && !showFullLoader) AppTopToast.error(context, e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openCreateForm({Map<String, dynamic>? initial}) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => _JournalFormPage(initialJournal: initial)),
    );
    if (saved == true) _loadJournals(showFullLoader: false);
  }

  Future<void> _deleteJournal(Map<String, dynamic> entry) async {
    final id = ApiService.asInt(entry['id']);
    if (id <= 0) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Jurnal?', style: TextStyle(fontWeight: FontWeight.w800)),
        content: Text('Jurnal "${entry['title'] ?? '-'}" akan dihapus permanen.'),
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
      final res = await ApiService.instance.deleteJournal(id);
      if (!mounted) return;
      AppTopToast.success(context, res['message']?.toString() ?? 'Jurnal dihapus.');
      _loadJournals(showFullLoader: false);
    } catch (e) {
      if (mounted) AppTopToast.error(context, e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final approvedCount = _journals.where((j) {
      final st = (ApiService.asMap(j)?['status']?.toString() ?? '').toUpperCase();
      return st == 'APPROVED' || st == 'REVIEWED';
    }).length;
    final pendingCount = _journals.length - approvedCount;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: widget.asPushedPage ? AppBar(title: const Text('Jurnal PKL')) : null,
      floatingActionButton: BouncyTap(
        scaleDown: 0.9,
        onTap: _openCreateForm,
        child: Container(
          width: 58,
          height: 58,
          decoration: BoxDecoration(
            color: AppColors.lime,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.charcoal, width: 2.2),
          ),
          child: const Icon(Icons.add_rounded, color: AppColors.charcoal, size: 28),
        ),
      ),
      body: MobileMaxWidth(
        child: _loading
            ? const Center(child: AppLoadingIndicator())
            : CharacterRefreshIndicator(
                onRefresh: () => _loadJournals(showFullLoader: false),
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.only(bottom: 96),
                  children: [
                    // Electric Blue Gradient Top Header + Lime Summary Pill with Human Character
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
                            const Text('Jurnal PKL', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900, letterSpacing: -0.5)),
                            const SizedBox(height: 14),
                          ],
                          Container(
                            padding: const EdgeInsets.all(15),
                            decoration: BoxDecoration(color: AppColors.lime, borderRadius: BorderRadius.circular(24)),
                            child: Row(
                              children: [
                                Container(
                                  width: 54,
                                  height: 54,
                                  padding: const EdgeInsets.all(4),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: const CharacterIllustration(
                                    assetPath: 'assets/characters/journal_notes.svg',
                                    onBlueSurface: false,
                                    fallbackIcon: Icons.menu_book_rounded,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text('$approvedCount Disetujui', style: const TextStyle(fontSize: 17.5, fontWeight: FontWeight.w900, color: AppColors.charcoal, letterSpacing: -0.3)),
                                      Text('$pendingCount Menunggu review mentor', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.charcoal)),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                BouncyTap(
                                  onTap: _openCreateForm,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                                    decoration: BoxDecoration(color: AppColors.charcoal, borderRadius: BorderRadius.circular(999)),
                                    child: const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(Icons.add_rounded, color: AppColors.lime, size: 17),
                                        SizedBox(width: 4),
                                        Text('Isi Jurnal', style: TextStyle(color: AppColors.lime, fontSize: 12, fontWeight: FontWeight.w800)),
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
                              onSubmitted: (_) => _loadJournals(showFullLoader: false),
                              onChanged: (_) => setState(() {}),
                              decoration: InputDecoration(
                                hintText: 'Cari judul, aktivitas, atau catatan...',
                                hintStyle: const TextStyle(fontSize: 13, color: AppColors.textMuted),
                                prefixIcon: const Icon(Icons.search_rounded, size: 20, color: AppColors.textMuted),
                                suffixIcon: _searchCtrl.text.isNotEmpty
                                    ? IconButton(
                                        icon: const Icon(Icons.close_rounded, size: 18, color: AppColors.textMuted),
                                        onPressed: () {
                                          _searchCtrl.clear();
                                          _loadJournals(showFullLoader: false);
                                        },
                                      )
                                    : IconButton(
                                        icon: const Icon(Icons.arrow_forward_rounded, size: 18, color: AppColors.primary),
                                        onPressed: () => _loadJournals(showFullLoader: false),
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
                                      _loadJournals(showFullLoader: false);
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
                                  ('ALL', 'Semua Status'),
                                  ('PENDING', 'Menunggu'),
                                  ('APPROVED', 'Disetujui'),
                                  ('REVISION', 'Revisi'),
                                ]) ...[
                                  const SizedBox(width: 6),
                                  BouncyTap(
                                    onTap: () {
                                      if (_statusFilter == opt.$1) return;
                                      setState(() => _statusFilter = opt.$1);
                                      _loadJournals(showFullLoader: false);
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
                      child: _journals.isEmpty
                          ? AppEmptyStateCard(
                              assetPath: 'assets/characters/journal_notes.svg',
                              title: _searchCtrl.text.trim().isNotEmpty || _period != 'all' || _statusFilter != 'ALL'
                                  ? 'Tidak ada jurnal yang cocok'
                                  : 'Belum ada jurnal PKL',
                              subtitle: _searchCtrl.text.trim().isNotEmpty || _period != 'all' || _statusFilter != 'ALL'
                                  ? 'Coba ubah filter periode, status, atau kata kunci pencarian.'
                                  : 'Catat aktivitas & pembelajaran harian kamu supaya penilaian PKL makin maksimal.',
                              actionLabel: _searchCtrl.text.trim().isNotEmpty || _period != 'all' || _statusFilter != 'ALL'
                                  ? 'Reset Filter'
                                  : 'Tulis Jurnal Pertama',
                              onAction: () {
                                if (_searchCtrl.text.trim().isNotEmpty || _period != 'all' || _statusFilter != 'ALL') {
                                  setState(() {
                                    _searchCtrl.clear();
                                    _period = 'all';
                                    _statusFilter = 'ALL';
                                  });
                                  _loadJournals(showFullLoader: false);
                                } else {
                                  _openCreateForm();
                                }
                              },
                            )
                          : Column(
                              children: [
                                for (var i = 0; i < _journals.length; i++) ...[
                                  Builder(builder: (_) {
                                    final entry = ApiService.asMap(_journals[i]) ?? const <String, dynamic>{};
                                    return _JournalCard(
                                      entry: entry,
                                      onEdit: () => _openCreateForm(initial: entry),
                                      onDelete: () => _deleteJournal(entry),
                                    );
                                  }),
                                  if (i < _journals.length - 1) const SizedBox(height: 12),
                                ],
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

class _JournalCard extends StatelessWidget {
  const _JournalCard({
    required this.entry,
    this.onEdit,
    this.onDelete,
  });
  final Map<String, dynamic> entry;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  String _fmtDateBadge(String? raw) {
    final dt = DateTime.tryParse(raw ?? '');
    if (dt == null) return raw ?? '-';
    const days = ['', 'Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];
    const months = ['', 'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
    return '${dt.day} ${months[dt.month]} ${dt.year} · ${days[dt.weekday]}';
  }

  @override
  Widget build(BuildContext context) {
    final statusUpper = (entry['status']?.toString() ?? 'SUBMITTED').toUpperCase();
    final approved = statusUpper == 'APPROVED' || statusUpper == 'REVIEWED';
    final isRevision = statusUpper == 'REVISION';
    final badgeColor = approved
        ? AppColors.emerald
        : (isRevision ? AppColors.rose : AppColors.primary);
    final badgeIcon = approved
        ? Icons.verified_rounded
        : (isRevision ? Icons.edit_note_rounded : Icons.schedule_rounded);
    final badgeLabel = approved
        ? 'DISETUJUI'
        : (isRevision ? 'REVISI' : 'MENUNGGU');
    final obstacles = entry['obstacles']?.toString().trim() ?? '';
    final progress = entry['progress']?.toString().trim() ?? '';
    final mentorNote = entry['mentor_note']?.toString().trim() ?? '';
    final rawPhotoUrl = entry['photo_url']?.toString().trim() ?? '';
    final photoUrl = rawPhotoUrl.isNotEmpty ? ApiService.instance.resolveMediaUrl(rawPhotoUrl) : '';
    final hasObstacles = obstacles.isNotEmpty && obstacles != '-';
    final hasProgress = progress.isNotEmpty && progress != '-';
    final hasMentorNote = mentorNote.isNotEmpty && mentorNote != '-';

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
              Expanded(
                child: Row(
                  children: [
                    const Icon(Icons.calendar_today_rounded, size: 13, color: AppColors.primary),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        _fmtDateBadge(entry['date']?.toString()),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.textMuted),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: badgeColor, borderRadius: BorderRadius.circular(999)),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      badgeIcon,
                      size: 13,
                      color: Colors.white,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      badgeLabel,
                      style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: Colors.white),
                    ),
                  ],
                ),
              ),
              if (!approved && onEdit != null) ...[
                const SizedBox(width: 2),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.edit_outlined, size: 17, color: AppColors.primary),
                  onPressed: onEdit,
                ),
              ],
              if (!approved && onDelete != null)
                IconButton(
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.delete_outline_rounded, size: 17, color: AppColors.rose),
                  onPressed: onDelete,
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(entry['title']?.toString() ?? '-', style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900, letterSpacing: -0.3, color: AppColors.charcoal)),
          const SizedBox(height: 4),
          Text(entry['activity']?.toString() ?? '-', maxLines: 4, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, color: AppColors.textMuted, height: 1.48)),
          if (hasObstacles || hasProgress) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(color: AppColors.surfaceInput, borderRadius: BorderRadius.circular(14)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (hasProgress)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Progress: ', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: AppColors.emerald)),
                        Expanded(child: Text(progress, style: const TextStyle(fontSize: 11.5, color: AppColors.charcoal))),
                      ],
                    ),
                  if (hasProgress && hasObstacles) const SizedBox(height: 4),
                  if (hasObstacles)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Kendala: ', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: AppColors.amber)),
                        Expanded(child: Text(obstacles, style: const TextStyle(fontSize: 11.5, color: AppColors.charcoal))),
                      ],
                    ),
                ],
              ),
            ),
          ],
          if (hasMentorNote) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: isRevision ? AppColors.rose : AppColors.primary,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    isRevision ? Icons.warning_amber_rounded : Icons.chat_bubble_outline_rounded,
                    size: 15,
                    color: Colors.white,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${isRevision ? 'Catatan Revisi Mentor' : 'Catatan Mentor'}: $mentorNote',
                      style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Colors.white, height: 1.4),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (photoUrl.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Divider(height: 1, color: AppColors.hairline),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.attachment_rounded, size: 14, color: AppColors.textMuted),
                    SizedBox(width: 5),
                    Text(
                      'Lampiran dokumentasi',
                      style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppColors.textMuted),
                    ),
                  ],
                ),
                BouncyTap(
                  onTap: () => showFullScreenImageViewer(
                    context,
                    imageUrl: photoUrl,
                    title: entry['title']?.toString() ?? 'Dokumentasi Jurnal',
                    subtitle: entry['date']?.toString(),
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
                          'Lihat Foto',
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
  }
}

class _JournalFormPage extends StatefulWidget {
  const _JournalFormPage({this.initialJournal});
  final Map<String, dynamic>? initialJournal;

  @override
  State<_JournalFormPage> createState() => _JournalFormPageState();
}

class _JournalFormPageState extends State<_JournalFormPage> {
  final _titleCtrl = TextEditingController();
  final _activityCtrl = TextEditingController();
  final _obstaclesCtrl = TextEditingController();
  final _progressCtrl = TextEditingController();
  final _activityFocus = FocusNode();
  final _obstaclesFocus = FocusNode();
  final _progressFocus = FocusNode();
  DateTime _date = DateTime.now();
  XFile? _photo;
  Uint8List? _photoBytes;
  bool _submitting = false;
  late String _idempotencyKey;

  bool get _isEdit => widget.initialJournal != null;

  @override
  void initState() {
    super.initState();
    _idempotencyKey = ApiService.newIdempotencyKey();
    final init = widget.initialJournal;
    if (init != null) {
      _titleCtrl.text = init['title']?.toString() ?? '';
      _activityCtrl.text = init['activity']?.toString() ?? '';
      _obstaclesCtrl.text = init['obstacles']?.toString() ?? '';
      _progressCtrl.text = init['progress']?.toString() ?? '';
      final parsed = DateTime.tryParse(init['date']?.toString() ?? '');
      if (parsed != null) _date = parsed;
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _activityCtrl.dispose();
    _obstaclesCtrl.dispose();
    _progressCtrl.dispose();
    _activityFocus.dispose();
    _obstaclesFocus.dispose();
    _progressFocus.dispose();
    super.dispose();
  }

  String _fmtDate(DateTime dt) => '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';

  Future<void> _submit() async {
    if (_submitting) return;
    if (_activityCtrl.text.trim().isEmpty) {
      AppTopToast.error(context, 'Laporan kegiatan hari ini wajib diisi.');
      return;
    }
    setState(() => _submitting = true);
    try {
      final res = _isEdit
          ? await ApiService.instance.updateJournal(
              id: ApiService.asInt(widget.initialJournal!['id']),
              title: _titleCtrl.text.trim(),
              activity: _activityCtrl.text.trim(),
              obstacles: _obstaclesCtrl.text.trim(),
              progress: _progressCtrl.text.trim(),
              date: _fmtDate(_date),
              photo: _photo,
            )
          : await ApiService.instance.submitJournal(
              title: _titleCtrl.text.trim(),
              activity: _activityCtrl.text.trim(),
              obstacles: _obstaclesCtrl.text.trim(),
              progress: _progressCtrl.text.trim(),
              date: _fmtDate(_date),
              photo: _photo,
              idempotencyKey: _idempotencyKey,
            );
      if (!mounted) return;
      await showActionSuccessDialog(
        context,
        badge: 'JURNAL HARIAN',
        title: 'Jurnal kegiatan\nberhasil disimpan!',
        subtitle: res['message']?.toString() ?? 'Laporan aktivitas PKL hari ini telah tercatat.',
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
      appBar: AppBar(title: Text(_isEdit ? 'Edit Jurnal PKL' : 'Isi Jurnal Baru')),
      body: MobileMaxWidth(
        child: ListView(
          padding: const EdgeInsets.all(16),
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
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    child: Row(
                      children: [
                        const Expanded(child: Text('Tanggal Kegiatan', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14))),
                        BouncyTap(
                          onTap: () async {
                            final picked = await showDatePicker(context: context, initialDate: _date, firstDate: DateTime(_date.year - 1), lastDate: DateTime(_date.year + 1));
                            if (picked != null && mounted) setState(() => _date = picked);
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                            decoration: BoxDecoration(color: AppColors.lime, borderRadius: BorderRadius.circular(999)),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.calendar_today_rounded, size: 13, color: AppColors.charcoal),
                                const SizedBox(width: 6),
                                Text(_fmtDate(_date), style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: AppColors.charcoal)),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: Divider(height: 1)),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppTextField(
                          controller: _titleCtrl,
                          label: 'JUDUL KEGIATAN',
                          prefixIcon: Icons.title_rounded,
                          hintText: 'Contoh: Implementasi API Absensi (opsional)',
                          textCapitalization: TextCapitalization.sentences,
                          textInputAction: TextInputAction.next,
                          onSubmitted: (_) => _activityFocus.requestFocus(),
                        ),
                        const SizedBox(height: 15),
                        AppTextField(
                          controller: _activityCtrl,
                          focusNode: _activityFocus,
                          label: 'KEGIATAN HARI INI',
                          requiredMark: true,
                          prefixIcon: Icons.edit_note_rounded,
                          hintText: 'Ceritakan aktivitas yang dikerjakan hari ini...',
                          textCapitalization: TextCapitalization.sentences,
                          minLines: 3,
                          maxLines: 5,
                          showCounter: true,
                        ),
                        const SizedBox(height: 15),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: AppTextField(
                                controller: _obstaclesCtrl,
                                focusNode: _obstaclesFocus,
                                label: 'KENDALA',
                                hintText: 'Opsional',
                                textCapitalization: TextCapitalization.sentences,
                                minLines: 2,
                                maxLines: 3,
                                showClearButton: false,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: AppTextField(
                                controller: _progressCtrl,
                                focusNode: _progressFocus,
                                label: 'PROGRESS',
                                hintText: 'Opsional',
                                textCapitalization: TextCapitalization.sentences,
                                minLines: 2,
                                maxLines: 3,
                                showClearButton: false,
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
            const SizedBox(height: 12),
            BouncyTap(
              onTap: () async {
                try {
                  final img = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 75, maxWidth: 1280);
                  if (img == null) return;
                  final bytes = await img.readAsBytes();
                  if (mounted) {
                    setState(() {
                      _photo = img;
                      _photoBytes = bytes;
                    });
                  }
                } catch (_) {
                  if (context.mounted) {
                    AppTopToast.error(context, 'Gagal memilih foto dari galeri.');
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
                        child: _photoBytes != null
                            ? Image.memory(_photoBytes!, fit: BoxFit.cover)
                            : const Icon(Icons.photo_outlined, color: AppColors.primary, size: 21),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _photo == null ? 'Foto (Opsional)' : _photo!.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                      ),
                    ),
                    if (_photo != null)
                      IconButton(
                        icon: const Icon(Icons.close_rounded, size: 18, color: AppColors.textMuted),
                        onPressed: () => setState(() {
                          _photo = null;
                          _photoBytes = null;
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
              label: _submitting ? 'Menyimpan...' : 'Kirim Jurnal',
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
