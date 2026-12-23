import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/api_service.dart';
import '../core/avatar_store.dart';
import '../core/theme.dart';
import '../core/update_checker.dart';
import '../core/widgets.dart';
import 'dashboard_screen.dart';
import 'journal_screen.dart';
import 'student_modules_screens.dart';

/// Jet-Black Floating Pill Dock with Acid-Lime Active Pill + Electric-Blue Center Camera CTA.
/// Automatically enforces Pending Approval gating across Home, Jurnal, and Camera,
/// while keeping Setting accessible until Admin approves the student account.
class MainShell extends StatefulWidget {
  final bool initialPending;
  const MainShell({super.key, this.initialPending = false});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;
  final Set<int> _visitedTabs = {0};
  bool _isPending = false;
  bool _isAlumni = false;
  bool _checkingApproval = false;
  bool _statusLoaded = false;
  Map<String, dynamic>? _pendingProfile;
  final GlobalKey<DashboardScreenState> _dashboardKey = GlobalKey<DashboardScreenState>();

  @override
  void initState() {
    super.initState();
    _isPending = widget.initialPending;
    AvatarStore.instance.load();
    CharacterIllustration.precache(const [
      'assets/characters/pending_approval.svg',
      'assets/characters/payments.svg',
    ]);
    _initApprovalState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        UpdateChecker.instance.checkIfAvailable(context, silent: true);
      }
    });
  }

  Future<void> _initApprovalState() async {
    final savedPending = await ApiService.instance.getPendingProfile();
    final savedGender = savedPending?['gender']?.toString();
    if (savedGender != null && savedGender.isNotEmpty) {
      await AvatarStore.instance.setGender(savedGender);
    }
    final token = await ApiService.instance.getToken();

    if (token != null && token.isNotEmpty) {
      try {
        final res = await ApiService.instance.me();
        final user = ApiService.asMap(res['user']);
        final student = ApiService.asMap(user?['student']);
        final status = (student?['status']?.toString() ?? 'APPROVED').toUpperCase();
        if (status == 'COMPLETED') {
          await ApiService.instance.clearPendingProfile();
          if (mounted) {
            setState(() {
              _isPending = false;
              _isAlumni = true;
              _pendingProfile = null;
              _statusLoaded = true;
            });
          }
          return;
        } else if (status != 'APPROVED') {
          final merged = {
            ...?savedPending,
            'name': user?['name']?.toString() ?? savedPending?['name'] ?? '',
            'email': user?['email']?.toString() ?? savedPending?['email'] ?? '',
            'school': student?['school']?.toString() ?? savedPending?['school'] ?? '',
            'major': student?['major']?.toString() ?? savedPending?['major'] ?? '',
            'gender': student?['gender']?.toString() ?? savedPending?['gender'] ?? '',
            'start_date': student?['start_date']?.toString() ?? savedPending?['start_date'] ?? '',
            'end_date': student?['end_date']?.toString() ?? savedPending?['end_date'] ?? '',
            'has_laptop': student?['has_laptop'] ?? savedPending?['has_laptop'],
            'is_boarding': student?['is_boarding'] ?? savedPending?['is_boarding'],
            'status': status,
          };
          await ApiService.instance.savePendingProfile(merged);
          if (mounted) {
            setState(() {
              _isPending = true;
              _isAlumni = false;
              _pendingProfile = merged;
              _statusLoaded = true;
            });
          }
          return;
        } else {
          await ApiService.instance.clearPendingProfile();
          if (mounted) {
            setState(() {
              _isPending = false;
              _isAlumni = false;
              _pendingProfile = null;
              _statusLoaded = true;
            });
          }
          return;
        }
      } on ApiException catch (e) {
        if (e.statusCode == 403 && e.message.toUpperCase().contains('PENDING')) {
          if (mounted) {
            setState(() {
              _isPending = true;
              _pendingProfile = savedPending ?? {'status': 'PENDING'};
              _statusLoaded = true;
            });
          }
          return;
        }
      } catch (_) {}
    }

    if (mounted) {
      setState(() {
        _isPending = widget.initialPending || savedPending != null;
        _pendingProfile = savedPending;
        _statusLoaded = true;
      });
    }
  }

  Future<void> _recheckApproval({bool showFeedback = true}) async {
    if (_checkingApproval) return;
    setState(() => _checkingApproval = true);
    try {
      final approved = await ApiService.instance.recheckApproval();
      if (!mounted) return;
      if (approved) {
        setState(() {
          _isPending = false;
          _pendingProfile = null;
        });
        await showActionSuccessDialog(
          context,
          badge: 'AKUN DISETUJUI',
          title: 'Selamat! Akun PKL\nkamu sudah aktif!',
          subtitle: 'Pendaftaran PKL kamu telah disetujui Admin. Sekarang kamu bisa absen, isi jurnal, dan akses semua fitur.',
        );
      } else {
        final refreshed = await ApiService.instance.getPendingProfile();
        if (mounted) setState(() => _pendingProfile = refreshed ?? _pendingProfile);
        if (showFeedback && mounted) {
          AppTopToast.info(context, 'Akun kamu masih menunggu approval Admin Griyasoft.');
        }
      }
    } catch (e) {
      if (showFeedback && mounted) {
        AppTopToast.error(context, e.toString());
      }
    } finally {
      if (mounted) setState(() => _checkingApproval = false);
    }
  }

  void _selectTab(int next) {
    HapticFeedback.selectionClick();
    if (next != _index) {
      setState(() {
        _visitedTabs.add(next);
        _index = next;
      });
    }
  }

  void _triggerCenterSelfie() {
    HapticFeedback.mediumImpact();
    if (_isPending) {
      AppTopToast.info(context, 'Presensi belum dapat digunakan sampai akun kamu disetujui (Approved) Admin.');
      return;
    }
    if (_isAlumni) {
      AppTopToast.info(context, 'Kamu sudah berstatus Alumni. Fitur absensi sudah ditutup.');
      return;
    }
    if (_index != 0) {
      setState(() {
        _visitedTabs.add(0);
        _index = 0;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _dashboardKey.currentState?.triggerCheckAction();
      });
    } else {
      _dashboardKey.currentState?.triggerCheckAction();
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    if (!_statusLoaded && !_isPending) {
      return const Scaffold(
        backgroundColor: AppColors.canvas,
        body: Center(child: AppLoadingIndicator()),
      );
    }

    final pages = _isPending
        ? [
            _PendingHomeTab(
              profile: _pendingProfile,
              checking: _checkingApproval,
              onRecheck: _recheckApproval,
              onOpenSettings: () => _selectTab(3),
            ),
            _visitedTabs.contains(1)
                ? _PendingLockedFeatureTab(
                    headerTitle: 'Jurnal PKL',
                    assetPath: 'assets/characters/journal_notes.svg',
                    featureLabel: 'Jurnal & Logbook Harian',
                    description: 'Halaman jurnal kegiatan harian PKL belum dapat digunakan sampai akun PKL kamu disetujui (Approved) oleh Admin.',
                    checking: _checkingApproval,
                    onRecheck: _recheckApproval,
                    onOpenSettings: () => _selectTab(3),
                  )
                : const SizedBox.shrink(),
            _visitedTabs.contains(2)
                ? _PendingLockedFeatureTab(
                    headerTitle: 'Izin & Sakit',
                    assetPath: 'assets/characters/leave.svg',
                    featureLabel: 'Pengajuan Izin & Sakit',
                    description: 'Halaman pengajuan izin dan sakit belum dapat digunakan sampai akun PKL kamu disetujui (Approved) oleh Admin.',
                    checking: _checkingApproval,
                    onRecheck: _recheckApproval,
                    onOpenSettings: () => _selectTab(3),
                  )
                : const SizedBox.shrink(),
            _visitedTabs.contains(3)
                ? SettingsScreen(
                    onSelectTab: _selectTab,
                    isPending: true,
                    pendingProfile: _pendingProfile,
                    checkingApproval: _checkingApproval,
                    onRecheckApproval: _recheckApproval,
                  )
                : const SizedBox.shrink(),
          ]
        : [
            DashboardScreen(key: _dashboardKey, onSelectTab: _selectTab, isAlumni: _isAlumni),
            _visitedTabs.contains(1) ? const JournalScreen(asPushedPage: false) : const SizedBox.shrink(),
            _visitedTabs.contains(2) ? const LeaveScreen(asPushedPage: false) : const SizedBox.shrink(),
            _visitedTabs.contains(3) ? SettingsScreen(onSelectTab: _selectTab) : const SizedBox.shrink(),
          ];

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: IndexedStack(
        key: ValueKey<bool>(_isPending),
        index: _index,
        children: pages,
      ),
      bottomNavigationBar: ColoredBox(
        color: AppColors.canvas,
        child: Padding(
          padding: EdgeInsets.fromLTRB(14, 6, 14, bottomInset > 0 ? bottomInset : 14),
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: AppSpacing.maxContentWidth),
              child: Container(
                height: 68,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  color: AppColors.charcoal,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _DarkDockPill(
                      label: 'Home',
                      icon: Icons.home_rounded,
                      selected: _index == 0,
                      onTap: () => _selectTab(0),
                    ),
                    _DarkDockPill(
                      label: 'Jurnal',
                      icon: Icons.menu_book_rounded,
                      selected: _index == 1,
                      locked: _isPending,
                      onTap: () => _selectTab(1),
                    ),
                    // Focal Center Camera Button (Locked while Pending or Alumni)
                    Tooltip(
                      message: _isPending
                          ? 'Menunggu Approval Admin'
                          : (_isAlumni ? 'Status Alumni — Absen Ditutup' : 'Absen Selfie GPS'),
                      child: BouncyTap(
                        onTap: _triggerCenterSelfie,
                        scaleDown: 0.9,
                        child: Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            color: (_isPending || _isAlumni) ? AppColors.charcoalSoft : AppColors.primary,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: (_isPending || _isAlumni) ? AppColors.textMuted : AppColors.lime,
                              width: 2.2,
                            ),
                          ),
                          child: Icon(
                            _isPending
                                ? Icons.lock_rounded
                                : (_isAlumni ? Icons.school_rounded : Icons.camera_alt_rounded),
                            color: (_isPending || _isAlumni) ? AppColors.textMuted : Colors.white,
                            size: (_isPending || _isAlumni) ? 21 : 23,
                          ),
                        ),
                      ),
                    ),
                    _DarkDockPill(
                      label: 'Izin',
                      icon: Icons.event_note_rounded,
                      selected: _index == 2,
                      locked: _isPending,
                      onTap: () => _selectTab(2),
                    ),
                    _DarkDockPill(
                      label: 'Setting',
                      icon: Icons.settings_rounded,
                      selected: _index == 3,
                      onTap: () => _selectTab(3),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PendingHomeTab extends StatelessWidget {
  const _PendingHomeTab({
    required this.profile,
    required this.checking,
    required this.onRecheck,
    required this.onOpenSettings,
  });

  final Map<String, dynamic>? profile;
  final bool checking;
  final Future<void> Function({bool showFeedback}) onRecheck;
  final VoidCallback onOpenSettings;

  String _fmtDate(String? raw) {
    final dt = DateTime.tryParse(raw ?? '');
    if (dt == null) return '';
    const m = ['', 'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
    return '${dt.day.toString().padLeft(2, '0')} ${m[dt.month]} ${dt.year}';
  }

  @override
  Widget build(BuildContext context) {
    final name = (profile?['name']?.toString() ?? '').trim();
    final email = (profile?['email']?.toString() ?? '').trim();
    final school = (profile?['school']?.toString() ?? '').trim();
    final rawPeriod = (profile?['period']?.toString() ?? '').trim();
    final startStr = _fmtDate(profile?['start_date']?.toString());
    final endStr = _fmtDate(profile?['end_date']?.toString());
    final period = rawPeriod.isNotEmpty
        ? rawPeriod
        : ((startStr.isNotEmpty && endStr.isNotEmpty) ? '$startStr – $endStr' : '');
    final isBoarding = profile?['is_boarding'];
    final gender = profile?['gender']?.toString();

    return CharacterRefreshIndicator(
      onRefresh: () => onRecheck(showFeedback: true),
      child: MobileMaxWidth(
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 32),
          children: [
            // Solid Electric Blue Hero Header with Open-Source Human Character
            AppBlueHeader(
              borderRadius: 32,
              padding: EdgeInsets.fromLTRB(18, MediaQuery.paddingOf(context).top + 14, 18, 26),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            UserAvatarView(
                              size: 44,
                              gender: gender,
                              borderColor: AppColors.lime,
                              borderWidth: 2,
                              showEditBadge: true,
                              onTap: () => showAvatarPickerSheet(context, gender: gender),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Beranda PKL', style: TextStyle(color: AppColors.lime, fontSize: 10.5, fontWeight: FontWeight.w800)),
                                  Text(
                                    name.isEmpty ? 'Calon Peserta PKL' : name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 15),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      BouncyTap(
                        onTap: onOpenSettings,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                          decoration: BoxDecoration(
                            color: AppColors.primaryChip,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.settings_rounded, color: AppColors.lime, size: 15),
                              SizedBox(width: 5),
                              Text('Setting', style: TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w800)),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  const SizedBox(
                    height: 156,
                    child: Center(
                      child: FloatingBob(
                        offsetY: 3.5,
                        child: CharacterIllustration(
                          assetPath: 'assets/characters/pending_approval.svg',
                          height: 150,
                          onBlueSurface: true,
                          fallbackIcon: Icons.hourglass_top_rounded,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  // Signature Acid-Lime Pending Status Card
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: AppColors.lime,
                      borderRadius: BorderRadius.circular(28),
                    ),
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                          decoration: BoxDecoration(color: AppColors.charcoal, borderRadius: BorderRadius.circular(999)),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Flexible(
                                child: Text(
                                  'STATUS: MENUNGGU APPROVAL',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(color: AppColors.lime, fontSize: 10.5, fontWeight: FontWeight.w800, letterSpacing: 0.1),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Menunggu Persetujuan Admin',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: AppColors.charcoal, letterSpacing: -0.4),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Akun PKL kamu sedang ditinjau oleh Admin Griyasoft. Seluruh fitur presensi, jurnal, proyek, dan tagihan akan terbuka otomatis setelah disetujui (Approved).',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 12.5, color: AppColors.charcoalSoft, height: 1.45, fontWeight: FontWeight.w600),
                        ),
                        if (name.isNotEmpty || email.isNotEmpty || school.isNotEmpty || period.isNotEmpty) ...[
                          const SizedBox(height: 16),
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
                            child: Column(
                              children: [
                                if (name.isNotEmpty) _PendingInfoLine('Nama', name),
                                if (name.isNotEmpty && email.isNotEmpty) const Divider(height: 16),
                                if (email.isNotEmpty) _PendingInfoLine('Email', email),
                                if (school.isNotEmpty) ...[
                                  const Divider(height: 16),
                                  _PendingInfoLine('Sekolah', school),
                                ],
                                if (period.isNotEmpty) ...[
                                  const Divider(height: 16),
                                  _PendingInfoLine('Masa PKL', period),
                                ],
                                if (isBoarding is bool) ...[
                                  const Divider(height: 16),
                                  _PendingInfoLine(
                                    'Biaya Pembinaan',
                                    isBoarding ? 'Rp 300.000 / bln (Kos)' : 'Rp 100.000 / bln (Laju)',
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 16),
                        AppPrimaryPillButton(
                          height: 52,
                          label: checking ? 'Memeriksa Status...' : 'Cek Status Approval',
                          icon: Icons.refresh_rounded,
                          loading: checking,
                          onTap: () => onRecheck(showFeedback: true),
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

class _PendingLockedFeatureTab extends StatelessWidget {
  const _PendingLockedFeatureTab({
    required this.headerTitle,
    required this.assetPath,
    required this.featureLabel,
    required this.description,
    required this.checking,
    required this.onRecheck,
    required this.onOpenSettings,
  });

  final String headerTitle;
  final String assetPath;
  final String featureLabel;
  final String description;
  final bool checking;
  final Future<void> Function({bool showFeedback}) onRecheck;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    return MobileMaxWidth(
      child: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          AppBlueHeader(
            borderRadius: 32,
            padding: EdgeInsets.fromLTRB(18, MediaQuery.paddingOf(context).top + 16, 18, 22),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    headerTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900, letterSpacing: -0.5),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(color: AppColors.primaryChip, borderRadius: BorderRadius.circular(999)),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.lock_rounded, color: AppColors.lime, size: 13),
                      SizedBox(width: 5),
                      Text('Terkunci', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Container(
              padding: const EdgeInsets.fromLTRB(20, 26, 20, 22),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(28),
              ),
              child: Column(
                children: [
                  Container(
                    width: 170,
                    height: 130,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceSoft,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: CharacterIllustration(
                      assetPath: assetPath,
                      onBlueSurface: false,
                      fallbackIcon: Icons.lock_outline_rounded,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                    decoration: BoxDecoration(color: AppColors.amberSoft, borderRadius: BorderRadius.circular(999)),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.hourglass_top_rounded, size: 13, color: AppColors.amber),
                        SizedBox(width: 5),
                        Text('MENUNGGU APPROVAL ADMIN', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: AppColors.amber, letterSpacing: 0.1)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '$featureLabel Belum Aktif',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.charcoal, letterSpacing: -0.3),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    description,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 12.5, color: AppColors.textMuted, height: 1.45),
                  ),
                  const SizedBox(height: 20),
                  AppPrimaryPillButton(
                    height: 50,
                    label: checking ? 'Memeriksa Status...' : 'Cek Status Approval',
                    icon: Icons.refresh_rounded,
                    loading: checking,
                    onTap: () => onRecheck(showFeedback: true),
                  ),
                  const SizedBox(height: 10),
                  BouncyTap(
                    onTap: onOpenSettings,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceSecondary,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      alignment: Alignment.center,
                      child: const Text(
                        'Buka Pengaturan Akun',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.charcoal),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PendingInfoLine extends StatelessWidget {
  const _PendingInfoLine(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textMuted)),
        const SizedBox(width: 14),
        Expanded(
          child: Text(value, textAlign: TextAlign.end, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: AppColors.charcoal)),
        ),
      ],
    );
  }
}

class _DarkDockPill extends StatelessWidget {
  const _DarkDockPill({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
    this.locked = false,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final bool locked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
        height: 46,
        padding: EdgeInsets.symmetric(horizontal: selected ? 14 : 11),
        decoration: BoxDecoration(
          color: selected ? AppColors.lime : AppColors.charcoalSoft,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 20,
              color: selected
                  ? AppColors.charcoal
                  : (locked ? AppColors.textMuted : Colors.white),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              child: selected
                  ? Padding(
                      padding: const EdgeInsets.only(left: 6),
                      child: Text(
                        label,
                        maxLines: 1,
                        softWrap: false,
                        style: const TextStyle(
                          color: AppColors.charcoal,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }
}
