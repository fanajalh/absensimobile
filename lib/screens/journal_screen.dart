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

  @override
  void initState() {
    super.initState();
    CharacterIllustration.precache(const ['assets/characters/journal_notes.svg']);
    _loadJournals();
  }

  Future<void> _loadJournals({bool showFullLoader = true}) async {
    if (showFullLoader && mounted) setState(() => _loading = true);
    try {
      final list = await ApiService.instance.getJournals();
      if (mounted) setState(() => _journals = list);
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openCreateForm() async {
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const _JournalFormPage()),
    );
    if (created == true) _loadJournals();
  }

  @override
  Widget build(BuildContext context) {
    final approvedCount = _journals.where((j) => ApiService.asMap(j)?['status'] == 'APPROVED').length;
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
            boxShadow: AppShadows.floatingDock,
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
                                      Text('$pendingCount Menunggu review mentor', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppColors.charcoal.withValues(alpha: 0.78))),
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
                      padding: const EdgeInsets.all(16),
                      child: _journals.isEmpty
                          ? AppEmptyStateCard(
                              assetPath: 'assets/characters/journal_notes.svg',
                              title: 'Belum ada jurnal PKL',
                              subtitle: 'Catat aktivitas & pembelajaran harian kamu supaya penilaian PKL makin maksimal.',
                              actionLabel: 'Tulis Jurnal Pertama',
                              onAction: _openCreateForm,
                            )
                          : Column(
                              children: [
                                for (var i = 0; i < _journals.length; i++) ...[
                                  _JournalCard(entry: ApiService.asMap(_journals[i]) ?? const <String, dynamic>{}),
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
  const _JournalCard({required this.entry});
  final Map<String, dynamic> entry;

  String _fmtDateBadge(String? raw) {
    final dt = DateTime.tryParse(raw ?? '');
    if (dt == null) return raw ?? '-';
    const days = ['', 'Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];
    const months = ['', 'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
    return '${dt.day} ${months[dt.month]} ${dt.year} · ${days[dt.weekday]}';
  }

  @override
  Widget build(BuildContext context) {
    final approved = entry['status'] == 'APPROVED';
    final obstacles = entry['obstacles']?.toString().trim() ?? '';
    final progress = entry['progress']?.toString().trim() ?? '';
    final photoUrl = entry['photo_url']?.toString().trim() ?? '';
    final hasObstacles = obstacles.isNotEmpty && obstacles != '-';
    final hasProgress = progress.isNotEmpty && progress != '-';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.hairline),
        boxShadow: AppShadows.softCard,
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
                decoration: BoxDecoration(color: approved ? AppColors.emeraldSoft : AppColors.amberSoft, borderRadius: BorderRadius.circular(999)),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      approved ? Icons.verified_rounded : Icons.schedule_rounded,
                      size: 13,
                      color: approved ? AppColors.emerald : const Color(0xFFB45309),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      approved ? 'VERIFIED' : 'Review',
                      style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: approved ? AppColors.emerald : const Color(0xFFB45309)),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(entry['title']?.toString() ?? '-', style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900, letterSpacing: -0.3, color: AppColors.charcoal)),
          const SizedBox(height: 4),
          Text(entry['activity']?.toString() ?? '-', maxLines: 4, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, color: AppColors.textMuted, height: 1.48)),
          if (photoUrl.isNotEmpty) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Image.network(
                photoUrl,
                height: 140,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            ),
          ],
          if (hasObstacles || hasProgress) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(color: AppColors.surfaceInput, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.hairline)),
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
        ],
      ),
    );
  }
}

class _JournalFormPage extends StatefulWidget {
  const _JournalFormPage();

  @override
  State<_JournalFormPage> createState() => _JournalFormPageState();
}

class _JournalFormPageState extends State<_JournalFormPage> {
  final _titleCtrl = TextEditingController();
  final _activityCtrl = TextEditingController();
  final _obstaclesCtrl = TextEditingController();
  final _progressCtrl = TextEditingController();
  DateTime _date = DateTime.now();
  XFile? _photo;
  Uint8List? _photoBytes;
  bool _submitting = false;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _activityCtrl.dispose();
    _obstaclesCtrl.dispose();
    _progressCtrl.dispose();
    super.dispose();
  }

  String _fmtDate(DateTime dt) => '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';

  Future<void> _submit() async {
    if (_activityCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Laporan kegiatan hari ini wajib diisi.')));
      return;
    }
    setState(() => _submitting = true);
    try {
      await ApiService.instance.submitJournal(
        title: _titleCtrl.text.trim(),
        activity: _activityCtrl.text.trim(),
        obstacles: _obstaclesCtrl.text.trim(),
        progress: _progressCtrl.text.trim(),
        date: _fmtDate(_date),
        photo: _photo,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Jurnal tersimpan & terkirim!'), backgroundColor: AppColors.emerald));
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString()), backgroundColor: AppColors.rose));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Isi Jurnal Baru')),
      body: MobileMaxWidth(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(26),
                border: Border.all(color: AppColors.hairline),
                boxShadow: AppShadows.softCard,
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
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('JUDUL KEGIATAN (OPSIONAL)', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: AppColors.textMuted)),
                        TextField(
                          controller: _titleCtrl,
                          decoration: const InputDecoration(hintText: 'Misal: Slicing Dashboard Admin', border: InputBorder.none, enabledBorder: InputBorder.none, focusedBorder: InputBorder.none, filled: false, contentPadding: EdgeInsets.symmetric(vertical: 8)),
                        ),
                      ],
                    ),
                  ),
                  const Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: Divider(height: 1)),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('LAPORAN KEGIATAN HARI INI *', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: AppColors.primary)),
                        TextField(
                          controller: _activityCtrl,
                          maxLines: 5,
                          minLines: 4,
                          decoration: const InputDecoration(hintText: 'Jelaskan apa saja yang Anda kerjakan, pelajari, atau selesaikan hari ini...', border: InputBorder.none, enabledBorder: InputBorder.none, focusedBorder: InputBorder.none, filled: false, contentPadding: EdgeInsets.symmetric(vertical: 8)),
                        ),
                      ],
                    ),
                  ),
                  const Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: Divider(height: 1)),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('KENDALA (OPSIONAL)', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: AppColors.textMuted)),
                              const SizedBox(height: 6),
                              TextField(
                                controller: _obstaclesCtrl,
                                maxLines: 2,
                                decoration: InputDecoration(
                                  hintText: '-',
                                  filled: true,
                                  fillColor: AppColors.surfaceInput,
                                  contentPadding: const EdgeInsets.all(10),
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.hairline)),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('PROGRESS (OPSIONAL)', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: AppColors.textMuted)),
                              const SizedBox(height: 6),
                              TextField(
                                controller: _progressCtrl,
                                maxLines: 2,
                                decoration: InputDecoration(
                                  hintText: '-',
                                  filled: true,
                                  fillColor: AppColors.surfaceInput,
                                  contentPadding: const EdgeInsets.all(10),
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.hairline)),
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
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Gagal memilih foto dari galeri.')),
                    );
                  }
                }
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: _photoBytes != null ? AppColors.primary : AppColors.hairline),
                  boxShadow: AppShadows.softCard,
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
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _photo == null ? 'Lampiran Foto (Opsional)' : _photo!.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                          ),
                          Text(
                            _photo == null ? 'Tambahkan dokumentasi kegiatan' : 'Tap untuk ganti foto',
                            style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                          ),
                        ],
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
              label: _submitting ? 'Menyimpan...' : 'Simpan & Kirim Jurnal',
              icon: Icons.send_rounded,
              loading: _submitting,
              onTap: _submit,
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.amberSoft,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.amber.withValues(alpha: 0.3)),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline_rounded, color: AppColors.amber, size: 20),
                  SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Penting Diperhatikan', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: Color(0xFF92400E))),
                        SizedBox(height: 2),
                        Text(
                          'Jurnal harian sangat penting untuk penilaian akhir Anda. Pastikan Anda mengisinya setiap hari setelah selesai bekerja.',
                          style: TextStyle(fontSize: 11.5, color: Color(0xFF92400E), height: 1.4),
                        ),
                      ],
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
