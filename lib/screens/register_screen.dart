import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/api_service.dart';
import '../core/theme.dart';
import '../core/widgets.dart';
import 'main_shell.dart';

/// 4-Step Student PKL Registration Wizard + Pending Approval Screen.
/// Each step features a dedicated open-source human character illustration (unDraw MIT):
/// Step 1: Akun Login (`register_account.svg`)
/// Step 2: Data Diri & Alamat (`register_profile.svg`)
/// Step 3: Sekolah & Jurusan (`register_school.svg`)
/// Step 4: Rencana PKL (`register_plan.svg`)
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  int _step = 0;
  bool _submitting = false;
  bool _loadingOptions = true;

  // Step 1: Akun Login
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _confirmPassCtrl = TextEditingController();
  final _passFocus = FocusNode();
  final _confirmPassFocus = FocusNode();

  // Step 2: Identitas & Alamat
  final _nameCtrl = TextEditingController();
  String _gender = 'LAKI-LAKI';
  final _phoneCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _phoneFocus = FocusNode();
  final _addressFocus = FocusNode();

  // Step 3: Sekolah & Jurusan
  List<Map<String, dynamic>> _schools = [];
  List<Map<String, dynamic>> _majors = [];
  int? _schoolId;
  int? _majorId;
  bool _manualSchool = false;
  bool _manualMajor = false;
  final _schoolNameCtrl = TextEditingController();
  final _majorNameCtrl = TextEditingController();
  final _majorNameFocus = FocusNode();

  // Step 4: Rencana PKL
  DateTime _startDate = DateTime.now();
  int _durationMonths = 3;
  bool _hasLaptop = true;
  bool _isBoarding = true;

  String? _stepError;
  bool _hasInputFocus = false;

  static const _heroLines = [
    'Mulai\nDaftar!',
    'Data\nDiri!',
    'Asal\nSekolah!',
    'Rencana\nPKL!',
  ];

  static const _heroSubtitles = [
    'Buat akun siswa PKL Griyasoft dalam 4 langkah.',
    'Lengkapi identitas aktif untuk mentor & admin.',
    'Tentukan asal sekolah dan jurusan kamu.',
    'Atur jadwal masuk, durasi, dan rencana tinggal.',
  ];

  static const _stepTitles = [
    'Daftar dengan Email',
    'Lengkapi Data Diri',
    'Sekolah & Jurusan',
    'Jadwal & Biaya PKL',
  ];

  static const _stepShortLabels = ['Akun', 'Data', 'Sekolah', 'Rencana'];

  static const _stepAssets = [
    'assets/characters/register_account.svg',
    'assets/characters/register_profile.svg',
    'assets/characters/register_school.svg',
    'assets/characters/register_plan.svg',
  ];

  @override
  void initState() {
    super.initState();
    CharacterIllustration.precache(const [
      ..._stepAssets,
      'assets/characters/pending_approval.svg',
    ]);
    _fetchOptions();
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _confirmPassCtrl.dispose();
    _passFocus.dispose();
    _confirmPassFocus.dispose();
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    _phoneFocus.dispose();
    _addressFocus.dispose();
    _schoolNameCtrl.dispose();
    _majorNameCtrl.dispose();
    _majorNameFocus.dispose();
    super.dispose();
  }

  Future<void> _fetchOptions() async {
    if (mounted) setState(() => _loadingOptions = true);
    try {
      final res = await ApiService.instance.getRegisterOptions();
      if (!mounted) return;
      final dataWrap = ApiService.asMap(res['data']);
      final sRaw = res['schools'] ?? dataWrap?['schools'];
      final mRaw = res['majors'] ?? dataWrap?['majors'];
      final sList = ApiService.asList(sRaw)
          .map(ApiService.asMap)
          .whereType<Map<String, dynamic>>()
          .toList();
      final mList = ApiService.asList(mRaw)
          .map(ApiService.asMap)
          .whereType<Map<String, dynamic>>()
          .toList();
      setState(() {
        _schools = sList;
        _majors = mList;
        _manualSchool = sList.isEmpty;
        _manualMajor = mList.isEmpty;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _manualSchool = true;
          _manualMajor = true;
        });
      }
    } finally {
      if (mounted) setState(() => _loadingOptions = false);
    }
  }

  String _fmtDate(DateTime dt) => '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';

  String _fmtHumanDate(DateTime dt) {
    const m = ['', 'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
    return '${dt.day.toString().padLeft(2, '0')} ${m[dt.month]} ${dt.year}';
  }

  String _formatOptionLabel(String? raw) {
    if (raw == null || raw.trim().isEmpty) return '-';
    final s = raw.trim();
    if (s != s.toUpperCase()) return s;
    const keepLower = {'dan', 'di', 'ke', 'dari', 'yang'};
    const keepUpper = {'rpl', 'tkj', 'dkv', 'mm', 'pplg', 'tjkt', 'smk', 'smkn', 'sma', 'sman', 'ma', 'man'};
    return s.split(RegExp(r'\s+')).asMap().entries.map((e) {
      final w = e.value.toLowerCase();
      if (w.isEmpty) return w;
      if (e.key > 0 && keepLower.contains(w)) return w;
      if (keepUpper.contains(w)) return w.toUpperCase();
      return w[0].toUpperCase() + w.substring(1);
    }).join(' ');
  }

  DateTime get _estimatedEndDate => DateTime(_startDate.year, _startDate.month + _durationMonths, _startDate.day);

  void _clearStepError() {
    if (_stepError != null) {
      setState(() => _stepError = null);
    }
  }

  void _showError(String msg) {
    setState(() => _stepError = msg);
    AppTopToast.error(context, msg);
  }

  bool _validateCurrentStep() {
    if (_step == 0) {
      final email = _emailCtrl.text.trim();
      if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
        _showError('Masukkan alamat email yang valid.');
        return false;
      }
      if (_passCtrl.text.length < 6) {
        _showError('Kata sandi minimal 6 karakter.');
        return false;
      }
      if (_passCtrl.text != _confirmPassCtrl.text) {
        _showError('Konfirmasi kata sandi tidak cocok.');
        return false;
      }
    } else if (_step == 1) {
      if (_nameCtrl.text.trim().length < 2) {
        _showError('Nama lengkap wajib diisi (minimal 2 huruf).');
        return false;
      }
      final phoneDigits = _phoneCtrl.text.replaceAll(RegExp(r'\D'), '');
      if (phoneDigits.length < 8) {
        _showError('No. Telepon / WhatsApp wajib diisi minimal 8 angka.');
        return false;
      }
      if (_addressCtrl.text.trim().length < 5) {
        _showError('Alamat lengkap minimal 5 karakter.');
        return false;
      }
    } else if (_step == 2) {
      if (_manualSchool) {
        if (_schoolNameCtrl.text.trim().isEmpty) {
          _showError('Nama sekolah wajib diisi.');
          return false;
        }
      } else if (_schoolId == null) {
        _showError('Silakan pilih asal sekolah terlebih dahulu.');
        return false;
      }
      if (_manualMajor) {
        if (_majorNameCtrl.text.trim().isEmpty) {
          _showError('Program keahlian / jurusan wajib diisi.');
          return false;
        }
      } else if (_majorId == null) {
        _showError('Silakan pilih program keahlian terlebih dahulu.');
        return false;
      }
    } else if (_step == 3) {
      if (_durationMonths < 3 || _durationMonths > 6) {
        _showError('Pilih durasi PKL antara 3 sampai 6 bulan.');
        return false;
      }
    }
    _clearStepError();
    return true;
  }

  void _nextStep() {
    FocusScope.of(context).unfocus();
    if (!_validateCurrentStep()) return;
    HapticFeedback.selectionClick();
    if (_step < 3) {
      setState(() {
        _step++;
        _stepError = null;
      });
    } else {
      _submit();
    }
  }

  Future<void> _submit() async {
    setState(() => _submitting = true);
    try {
      final res = await ApiService.instance.registerStudent({
        'email': _emailCtrl.text.trim(),
        'password': _passCtrl.text,
        'password_confirmation': _confirmPassCtrl.text,
        'name': _nameCtrl.text.trim(),
        'gender': _gender,
        'phone': _phoneCtrl.text.trim(),
        'address': _addressCtrl.text.trim(),
        if (!_manualSchool && _schoolId != null) 'school_id': _schoolId,
        if (_manualSchool) 'school_name': _schoolNameCtrl.text.trim(),
        if (!_manualMajor && _majorId != null) 'major_id': _majorId,
        if (_manualMajor) 'major_name': _majorNameCtrl.text.trim(),
        'start_date': _fmtDate(_startDate),
        'duration_months': _durationMonths,
        'has_laptop': _hasLaptop,
        'is_boarding': _isBoarding,
      });
      if (!mounted) return;
      final studentInfo = ApiService.asMap(res['student']) ?? {};
      String selectedSchoolName = _schoolNameCtrl.text.trim();
      if (!_manualSchool && _schoolId != null) {
        final match = _schools.where((s) => ApiService.asInt(s['id'], -1) == _schoolId);
        if (match.isNotEmpty) selectedSchoolName = match.first['name']?.toString() ?? selectedSchoolName;
      }
      String selectedMajorName = _majorNameCtrl.text.trim();
      if (!_manualMajor && _majorId != null) {
        final match = _majors.where((m) => ApiService.asInt(m['id'], -1) == _majorId);
        if (match.isNotEmpty) selectedMajorName = match.first['name']?.toString() ?? selectedMajorName;
      }

      await ApiService.instance.savePendingProfile(
        {
          'name': studentInfo['name']?.toString() ?? _nameCtrl.text.trim(),
          'email': studentInfo['email']?.toString() ?? _emailCtrl.text.trim(),
          'school': studentInfo['school']?.toString() ?? selectedSchoolName,
          'major': studentInfo['major']?.toString() ?? selectedMajorName,
          'gender': _gender,
          'start_date': _fmtDate(_startDate),
          'end_date': _fmtDate(_estimatedEndDate),
          'period': '${_fmtHumanDate(_startDate)} – ${_fmtHumanDate(_estimatedEndDate)} ($_durationMonths Bulan)',
          'has_laptop': _hasLaptop,
          'is_boarding': _isBoarding,
          'status': 'PENDING',
        },
        emailForRecheck: _emailCtrl.text.trim(),
        passwordForRecheck: _passCtrl.text,
      );
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const MainShell(initialPending: true)),
        (_) => false,
      );
    } catch (e) {
      if (mounted) _showError(e.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.paddingOf(context).top;
    final bottomPad = MediaQuery.paddingOf(context).bottom;
    final screenHeight = MediaQuery.sizeOf(context).height;
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 20;
    final isTyping = keyboardOpen || _hasInputFocus;
    final idleSheetTop = (screenHeight * 0.37).clamp(topPad + 258.0, topPad + 324.0);
    final sheetTop = isTyping ? topPad + 64.0 : idleSheetTop;

    return Scaffold(
      backgroundColor: AppColors.primary,
      resizeToAvoidBottomInset: true,
      body: Stack(
        children: [
          // Decorative Solid Flat Geometric Shapes on Electric Blue Canvas
          Positioned(
            top: -54,
            left: -46,
            child: IgnorePointer(
              child: Container(
                width: 190,
                height: 190,
                decoration: const BoxDecoration(
                  color: AppColors.primaryTile,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ),
          Positioned(
            top: topPad + 74,
            right: -32,
            child: IgnorePointer(
              child: Container(
                width: 210,
                height: 210,
                decoration: const BoxDecoration(
                  color: AppColors.primaryChip,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ),

          // 1. Top Hero Area: Brand + Step badge, Large Headline + Big Tilted Phone Illustration
          Positioned(
            top: topPad + 18,
            left: 20,
            right: 20,
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: () => FocusScope.of(context).unfocus(),
              child: Center(
                heightFactor: 1,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: AppSpacing.maxContentWidth),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 32,
                                height: 32,
                                padding: const EdgeInsets.all(4.5),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                  border: Border.all(color: AppColors.lime, width: 1.8),
                                ),
                                child: Image.asset('assets/images/logo-icon.png', fit: BoxFit.contain),
                              ),
                              const SizedBox(width: 9),
                              const Text(
                                'Griyasoft PKL',
                                style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w900, letterSpacing: -0.3),
                              ),
                            ],
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(color: AppColors.lime, borderRadius: BorderRadius.circular(999)),
                            child: Text(
                              'LANGKAH ${_step + 1} / 4',
                              style: const TextStyle(color: AppColors.charcoal, fontSize: 10.5, fontWeight: FontWeight.w900, letterSpacing: 0.3),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      AnimatedOpacity(
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOut,
                        opacity: isTyping ? 0.0 : 1.0,
                        child: AnimatedSlide(
                          duration: const Duration(milliseconds: 280),
                          curve: Curves.easeOutCubic,
                          offset: isTyping ? const Offset(0, -0.15) : Offset.zero,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.only(top: 16, right: 6),
                                  child: AnimatedSwitcher(
                                    duration: const Duration(milliseconds: 220),
                                    layoutBuilder: (currentChild, previousChildren) => Stack(
                                      alignment: Alignment.centerLeft,
                                      children: [
                                        ...previousChildren,
                                        ?currentChild,
                                      ],
                                    ),
                                    child: Column(
                                      key: ValueKey<int>(_step),
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          _heroLines[_step],
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 33,
                                            fontWeight: FontWeight.w900,
                                            letterSpacing: -1.0,
                                            height: 1.04,
                                          ),
                                        ),
                                        const SizedBox(height: 10),
                                        Container(
                                          width: 40,
                                          height: 4.5,
                                          decoration: BoxDecoration(
                                            color: AppColors.lime,
                                            borderRadius: BorderRadius.circular(999),
                                          ),
                                        ),
                                        const SizedBox(height: 10),
                                        Text(
                                          _heroSubtitles[_step],
                                          style: const TextStyle(
                                            color: Color(0xFFEAF2FF),
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            height: 1.4,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              // Big Tilted Phone Showcase tucked seamlessly behind White Sheet
                              Transform.translate(
                                offset: const Offset(14, 10),
                                child: Transform.rotate(
                                  angle: -0.055,
                                  child: Container(
                                    width: 204,
                                    height: 298,
                                    padding: const EdgeInsets.all(5),
                                    decoration: BoxDecoration(
                                      color: AppColors.charcoal,
                                      borderRadius: BorderRadius.circular(32),
                                    ),
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(27),
                                      ),
                                      padding: const EdgeInsets.fromLTRB(12, 9, 12, 16),
                                      child: Column(
                                        children: [
                                          // Dynamic Island Notch
                                          Container(
                                            width: 46,
                                            height: 5.5,
                                            decoration: BoxDecoration(
                                              color: AppColors.charcoal,
                                              borderRadius: BorderRadius.circular(999),
                                            ),
                                          ),
                                          const SizedBox(height: 9),
                                          // Mini Griyasoft App Header Bar inside Phone Mockup
                                          Container(
                                            height: 24,
                                            padding: const EdgeInsets.symmetric(horizontal: 9),
                                            decoration: BoxDecoration(
                                              color: AppColors.lime,
                                              borderRadius: BorderRadius.circular(9),
                                            ),
                                            child: Row(
                                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                              children: [
                                                Container(
                                                  width: 52,
                                                  height: 5.5,
                                                  decoration: BoxDecoration(
                                                    color: AppColors.charcoal,
                                                    borderRadius: BorderRadius.circular(999),
                                                  ),
                                                ),
                                                Container(
                                                  width: 13,
                                                  height: 13,
                                                  decoration: const BoxDecoration(
                                                    color: AppColors.primary,
                                                    shape: BoxShape.circle,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(height: 10),
                                          Expanded(
                                            child: AnimatedSwitcher(
                                              duration: const Duration(milliseconds: 240),
                                              child: KeyedSubtree(
                                                key: ValueKey<int>(_step),
                                                child: CharacterIllustration(
                                                  assetPath: _stepAssets[_step],
                                                  height: 196,
                                                  onBlueSurface: false,
                                                  fallbackIcon: Icons.person_add_rounded,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // 2. Full-Bleed White Rounded Sheet — glides up smoothly above keyboard when typing
          AnimatedPositioned(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOutCubic,
            top: sheetTop,
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(34)),
              ),
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(34)),
                child: Focus(
                  canRequestFocus: false,
                  skipTraversal: true,
                  onFocusChange: (focused) {
                    if (mounted && _hasInputFocus != focused) {
                      setState(() => _hasInputFocus = focused);
                    }
                  },
                  child: LayoutBuilder(
                    builder: (context, viewport) => SingleChildScrollView(
                      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: EdgeInsets.fromLTRB(22, 24, 22, bottomPad + 18),
                      child: Align(
                        alignment: Alignment.topCenter,
                        heightFactor: 1,
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: AppSpacing.maxContentWidth,
                            minHeight: (viewport.maxHeight - 42 - bottomPad).clamp(0.0, double.infinity),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // Top Header inside White Sheet
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text(
                                    _stepTitles[_step],
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 19,
                                      fontWeight: FontWeight.w900,
                                      color: AppColors.charcoal,
                                      letterSpacing: -0.4,
                                    ),
                                  ),
                                  const SizedBox(height: 12),

                                  // Compact 4-Step Pills Row inside White Sheet
                                  Row(
                                    children: List.generate(4, (i) {
                                      final done = i < _step;
                                      final current = i == _step;
                                      return Expanded(
                                        child: Padding(
                                          padding: EdgeInsets.only(right: i < 3 ? 6 : 0),
                                          child: GestureDetector(
                                            onTap: done
                                                ? () {
                                                    HapticFeedback.selectionClick();
                                                    setState(() {
                                                      _step = i;
                                                      _stepError = null;
                                                    });
                                                  }
                                                : null,
                                            child: AnimatedContainer(
                                              duration: const Duration(milliseconds: 180),
                                              padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
                                              decoration: BoxDecoration(
                                                color: current
                                                    ? AppColors.charcoal
                                                    : (done ? AppColors.primary : const Color(0xFFE2E8F0)),
                                                borderRadius: BorderRadius.circular(10),
                                              ),
                                              child: Text(
                                                _stepShortLabels[i],
                                                textAlign: TextAlign.center,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontSize: 10.5,
                                                  fontWeight: FontWeight.w800,
                                                  color: current
                                                      ? AppColors.lime
                                                      : (done ? Colors.white : AppColors.charcoal),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      );
                                    }),
                                  ),
                                  const SizedBox(height: 22),

                                  if (_stepError != null) ...[
                                    Container(
                                      margin: const EdgeInsets.only(bottom: 16),
                                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                                      decoration: BoxDecoration(
                                        color: AppColors.rose,
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                      child: Row(
                                        children: [
                                          const Icon(Icons.error_outline_rounded, color: Colors.white, size: 17),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              _stepError!,
                                              style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],

                                  AnimatedSwitcher(
                                    duration: const Duration(milliseconds: 220),
                                    switchInCurve: Curves.easeOutCubic,
                                    child: KeyedSubtree(
                                      key: ValueKey<int>(_step),
                                      child: _buildStepBody(),
                                    ),
                                  ),
                                  const SizedBox(height: 22),
                                ],
                              ),

                              // Bottom-Anchored Back (Left, compact) + Next (Right, wide)
                              Row(
                                children: [
                                  BouncyTap(
                                    onTap: _submitting
                                        ? null
                                        : () {
                                            HapticFeedback.selectionClick();
                                            if (_step > 0) {
                                              setState(() {
                                                _step--;
                                                _stepError = null;
                                              });
                                            } else {
                                              Navigator.pop(context);
                                            }
                                          },
                                    scaleDown: 0.98,
                                    child: Container(
                                      height: 52,
                                      padding: const EdgeInsets.symmetric(horizontal: 18),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFE2E8F0),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: const Row(
                                        mainAxisSize: MainAxisSize.min,
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Icon(Icons.arrow_back_rounded, size: 18, color: AppColors.charcoal),
                                          SizedBox(width: 6),
                                          Text(
                                            'Back',
                                            style: TextStyle(
                                              color: AppColors.charcoal,
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: BouncyTap(
                                      onTap: _submitting ? null : _nextStep,
                                      scaleDown: 0.98,
                                      child: Container(
                                        height: 52,
                                        padding: const EdgeInsets.symmetric(horizontal: 20),
                                        decoration: BoxDecoration(
                                          color: AppColors.lime,
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                        child: Row(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            if (_submitting)
                                              const SizedBox(
                                                width: 18,
                                                height: 18,
                                                child: CircularProgressIndicator(strokeWidth: 2.3, color: AppColors.charcoal),
                                              )
                                            else ...[
                                              Text(
                                                _step < 3 ? 'Lanjutkan' : 'Kirim Pendaftaran',
                                                style: const TextStyle(
                                                  color: AppColors.charcoal,
                                                  fontSize: 15,
                                                  fontWeight: FontWeight.w900,
                                                  letterSpacing: -0.2,
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Icon(
                                                _step < 3 ? Icons.arrow_forward_rounded : Icons.check_rounded,
                                                color: AppColors.charcoal,
                                                size: 19,
                                              ),
                                            ],
                                          ],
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
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _formCard(Widget child) => child;

  Widget _buildStepBody() {
    switch (_step) {
      case 0:
        final emailText = _emailCtrl.text.trim();
        final emailOk = emailText.contains('@') && emailText.contains('.') && emailText.length >= 6;
        final passLenOk = _passCtrl.text.length >= 6;
        final passMatch = _passCtrl.text.isNotEmpty && _passCtrl.text == _confirmPassCtrl.text;
        final confirmMismatch = _confirmPassCtrl.text.isNotEmpty && !passMatch;
        return AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppAuthInputField(
                controller: _emailCtrl,
                label: 'Email',
                prefixIcon: Icons.mail_rounded,
                hintText: 'nama@gmail.com',
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                textInputAction: TextInputAction.next,
                isValid: emailOk,
                onChanged: (_) => setState(() => _stepError = null),
                onSubmitted: (_) => _passFocus.requestFocus(),
              ),
              const SizedBox(height: 16),
              AppAuthInputField(
                controller: _passCtrl,
                focusNode: _passFocus,
                label: 'Kata Sandi',
                prefixIcon: Icons.lock_rounded,
                hintText: 'Minimal 6 karakter',
                isPassword: true,
                isValid: passLenOk,
                autofillHints: const [AutofillHints.newPassword],
                textInputAction: TextInputAction.next,
                onChanged: (_) => setState(() => _stepError = null),
                onSubmitted: (_) => _confirmPassFocus.requestFocus(),
              ),
              const SizedBox(height: 16),
              AppAuthInputField(
                controller: _confirmPassCtrl,
                focusNode: _confirmPassFocus,
                label: 'Ulangi Kata Sandi',
                prefixIcon: Icons.lock_outline_rounded,
                hintText: 'Ulangi kata sandi',
                isPassword: true,
                isValid: passMatch,
                errorText: confirmMismatch ? 'Konfirmasi kata sandi belum sama' : null,
                autofillHints: const [AutofillHints.newPassword],
                textInputAction: TextInputAction.next,
                onChanged: (_) => setState(() => _stepError = null),
                onSubmitted: (_) => _nextStep(),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(child: _CheckPill(label: 'Email valid', ok: emailOk)),
                  const SizedBox(width: 6),
                  Expanded(child: _CheckPill(label: 'Min. 6 karakter', ok: passLenOk)),
                  const SizedBox(width: 6),
                  Expanded(child: _CheckPill(label: 'Sandi cocok', ok: passMatch)),
                ],
              ),
            ],
          ),
        );

      case 1:
        final nameOk = _nameCtrl.text.trim().length >= 3;
        final phoneOk = _phoneCtrl.text.trim().length >= 9;
        final addressOk = _addressCtrl.text.trim().length >= 6;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppAuthInputField(
              controller: _nameCtrl,
              label: 'Nama Lengkap',
              prefixIcon: Icons.person_rounded,
              hintText: 'Masukkan nama lengkap sesuai identitas',
              textCapitalization: TextCapitalization.words,
              autofillHints: const [AutofillHints.name],
              textInputAction: TextInputAction.next,
              isValid: nameOk,
              onChanged: (_) => setState(() => _stepError = null),
              onSubmitted: (_) => _phoneFocus.requestFocus(),
            ),
            const SizedBox(height: 15),
            const _FieldLabel('JENIS KELAMIN *'),
            Row(
              children: [
                Expanded(
                  child: _SelectChoiceCard(
                    label: 'Laki-laki',
                    icon: Icons.male_rounded,
                    selected: _gender == 'LAKI-LAKI',
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _gender = 'LAKI-LAKI');
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _SelectChoiceCard(
                    label: 'Perempuan',
                    icon: Icons.female_rounded,
                    selected: _gender == 'PEREMPUAN',
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _gender = 'PEREMPUAN');
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            AppAuthInputField(
              controller: _phoneCtrl,
              focusNode: _phoneFocus,
              label: 'No. WhatsApp / Telepon',
              prefixIcon: Icons.phone_rounded,
              hintText: '08xxxxxxxxxx',
              keyboardType: TextInputType.phone,
              autofillHints: const [AutofillHints.telephoneNumber],
              textInputAction: TextInputAction.next,
              isValid: phoneOk,
              onChanged: (_) => setState(() => _stepError = null),
              onSubmitted: (_) => _addressFocus.requestFocus(),
            ),
            const SizedBox(height: 16),
            AppAuthInputField(
              controller: _addressCtrl,
              focusNode: _addressFocus,
              label: 'Alamat Lengkap',
              prefixIcon: Icons.location_on_rounded,
              hintText: 'Masukkan alamat tempat tinggal Anda...',
              keyboardType: TextInputType.streetAddress,
              autofillHints: const [AutofillHints.fullStreetAddress],
              textInputAction: TextInputAction.next,
              minLines: 2,
              maxLines: 3,
              isValid: addressOk,
              onChanged: (_) => setState(() => _stepError = null),
              onSubmitted: (_) => _nextStep(),
            ),
          ],
        );

      case 2:
        return _formCard(
          _loadingOptions
              ? const Padding(padding: EdgeInsets.all(28), child: Center(child: AppLoadingIndicator()))
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(bottom: 7),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          const Expanded(
                            child: Padding(
                              padding: EdgeInsets.only(left: 2),
                              child: Text(
                                'ASAL SEKOLAH *',
                                style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: AppColors.textMuted, letterSpacing: 0.35),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          if (_schools.isNotEmpty)
                            GestureDetector(
                              onTap: () {
                                HapticFeedback.selectionClick();
                                setState(() => _manualSchool = !_manualSchool);
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(color: AppColors.surfaceSoft, borderRadius: BorderRadius.circular(999)),
                                child: Text(
                                  _manualSchool ? 'Pilih dari daftar' : 'Ketik manual',
                                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.primary),
                                ),
                              ),
                            )
                          else
                            GestureDetector(
                              onTap: _fetchOptions,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(color: AppColors.surfaceSoft, borderRadius: BorderRadius.circular(999)),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.refresh_rounded, size: 12, color: AppColors.primary),
                                    SizedBox(width: 4),
                                    Text('Muat daftar', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.primary)),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (_manualSchool || _schools.isEmpty)
                      AppAuthInputField(
                        controller: _schoolNameCtrl,
                        label: 'Nama Sekolah',
                        prefixIcon: Icons.school_rounded,
                        hintText: 'Contoh: SMKN 1 Pejawaran',
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.next,
                        isValid: _schoolNameCtrl.text.trim().length >= 3,
                        onChanged: (_) => setState(() => _stepError = null),
                        onSubmitted: (_) {
                          if (_manualMajor || _majors.isEmpty) {
                            _majorNameFocus.requestFocus();
                          }
                        },
                      )
                    else
                      AppSelectField<int>(
                        value: _schoolId,
                        hint: 'Pilih Sekolah...',
                        sheetTitle: 'Pilih Asal Sekolah',
                        prefixIcon: Icons.school_outlined,
                        manualSwitchLabel: 'Sekolah belum terdaftar? Ketik manual',
                        onSwitchToManual: () => setState(() => _manualSchool = true),
                        options: _schools
                            .map((s) => AppSelectOption<int>(
                                  value: ApiService.asInt(s['id']),
                                  label: _formatOptionLabel(s['name']?.toString()),
                                  icon: Icons.school_outlined,
                                ))
                            .toList(),
                        onChanged: (v) => setState(() {
                          _schoolId = v;
                          _stepError = null;
                        }),
                      ),
                    const SizedBox(height: 16),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 7),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          const Expanded(
                            child: Padding(
                              padding: EdgeInsets.only(left: 2),
                              child: Text(
                                'PROGRAM KEAHLIAN / JURUSAN *',
                                style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: AppColors.textMuted, letterSpacing: 0.35),
                              ),
                            ),
                          ),
                          if (_majors.isNotEmpty) ...[
                            const SizedBox(width: 8),
                            GestureDetector(
                              onTap: () {
                                HapticFeedback.selectionClick();
                                setState(() => _manualMajor = !_manualMajor);
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(color: AppColors.surfaceSoft, borderRadius: BorderRadius.circular(999)),
                                child: Text(
                                  _manualMajor ? 'Pilih dari daftar' : 'Ketik manual',
                                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.primary),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (_manualMajor || _majors.isEmpty)
                      AppAuthInputField(
                        controller: _majorNameCtrl,
                        focusNode: _majorNameFocus,
                        label: 'Program Keahlian',
                        prefixIcon: Icons.laptop_mac_rounded,
                        hintText: 'Contoh: PPLG / RPL / TJKT',
                        textCapitalization: TextCapitalization.characters,
                        textInputAction: TextInputAction.next,
                        isValid: _majorNameCtrl.text.trim().length >= 2,
                        onChanged: (_) => setState(() => _stepError = null),
                        onSubmitted: (_) => _nextStep(),
                      )
                    else
                      AppSelectField<int>(
                        value: _majorId,
                        hint: 'Pilih Program Keahlian...',
                        sheetTitle: 'Pilih Program Keahlian',
                        prefixIcon: Icons.laptop_mac_rounded,
                        manualSwitchLabel: 'Jurusan belum terdaftar? Ketik manual',
                        onSwitchToManual: () => setState(() => _manualMajor = true),
                        options: _majors
                            .map((m) => AppSelectOption<int>(
                                  value: ApiService.asInt(m['id']),
                                  label: _formatOptionLabel(m['name']?.toString()),
                                  icon: Icons.laptop_mac_rounded,
                                ))
                            .toList(),
                        onChanged: (v) => setState(() {
                          _majorId = v;
                          _stepError = null;
                        }),
                      ),
                  ],
                ),
        );

      default:
        return _formCard(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _FieldLabel('PERIODE & TANGGAL MULAI PKL *'),
              BouncyTap(
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: _startDate,
                    firstDate: DateTime(_startDate.year - 1),
                    lastDate: DateTime(_startDate.year + 2),
                  );
                  if (picked != null && mounted) setState(() => _startDate = picked);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceInput,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.hairline),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('MULAI', style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: AppColors.textMuted, letterSpacing: 0.1)),
                            const SizedBox(height: 3),
                            Row(
                              children: [
                                const Icon(Icons.calendar_today_rounded, size: 14, color: AppColors.primary),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    _fmtHumanDate(_startDate),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: AppColors.charcoal),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      Container(width: 1, height: 30, color: AppColors.hairline),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('ESTIMASI SELESAI', style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: AppColors.textMuted, letterSpacing: 0.1)),
                            const SizedBox(height: 3),
                            Text(
                              _fmtHumanDate(_estimatedEndDate),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: AppColors.primary),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 15),
              const _FieldLabel('DURASI PKL (MINIMAL 3 BULAN) *'),
              Row(
                children: [3, 4, 5, 6].map((m) {
                  final active = _durationMonths == m;
                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(right: m == 6 ? 0 : 8),
                      child: BouncyTap(
                        onTap: () => setState(() => _durationMonths = m),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          decoration: BoxDecoration(
                            color: active ? AppColors.charcoal : AppColors.surfaceInput,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: active ? AppColors.charcoal : AppColors.hairline),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            '$m Bln',
                            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: active ? AppColors.lime : AppColors.textMuted),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 15),
              const _FieldLabel('FASILITAS LAPTOP *'),
              Row(
                children: [
                  Expanded(
                    child: _SelectChoiceCard(
                      label: 'Bawa Sendiri',
                      icon: Icons.laptop_rounded,
                      selected: _hasLaptop,
                      onTap: () => setState(() => _hasLaptop = true),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _SelectChoiceCard(
                      label: 'Pinjam Kantor',
                      icon: Icons.desktop_windows_rounded,
                      selected: !_hasLaptop,
                      onTap: () => setState(() => _hasLaptop = false),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 15),
              const _FieldLabel('RENCANA TINGGAL & BIAYA PEMBINAAN *'),
              Row(
                children: [
                  Expanded(
                    child: _PricingCard(
                      price: 'Rp 300.000',
                      tag: 'Kos / Boarding',
                      active: _isBoarding,
                      onTap: () => setState(() => _isBoarding = true),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _PricingCard(
                      price: 'Rp 100.000',
                      tag: 'Laju / PP',
                      active: !_isBoarding,
                      onTap: () => setState(() => _isBoarding = false),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
    }
  }
}

class _PricingCard extends StatelessWidget {
  const _PricingCard({
    required this.price,
    required this.tag,
    required this.active,
    required this.onTap,
  });

  final String price;
  final String tag;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return BouncyTap(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: active ? AppColors.lime : const Color(0xFFE2E8F0),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    price,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                      color: active ? AppColors.charcoal : AppColors.textMuted,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                if (active)
                  const Icon(Icons.check_circle_rounded, size: 17, color: AppColors.charcoal),
              ],
            ),
            const SizedBox(height: 3),
            Text(
              '$tag · /bulan',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: active ? AppColors.charcoalSoft : AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CheckPill extends StatelessWidget {
  const _CheckPill({required this.label, required this.ok});
  final String label;
  final bool ok;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
      decoration: BoxDecoration(
        color: ok ? AppColors.emerald : const Color(0xFFE2E8F0),
        borderRadius: BorderRadius.circular(10),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              ok ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
              size: 13,
              color: ok ? Colors.white : AppColors.charcoal,
            ),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
                color: ok ? Colors.white : AppColors.charcoal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 2, bottom: 7),
      child: Text(
        text,
        style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: AppColors.textMuted, letterSpacing: 0.35),
      ),
    );
  }
}

class _SelectChoiceCard extends StatelessWidget {
  const _SelectChoiceCard({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return BouncyTap(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
        decoration: BoxDecoration(
          color: selected ? AppColors.charcoal : const Color(0xFFE2E8F0),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 17, color: selected ? AppColors.lime : AppColors.textMuted),
            const SizedBox(width: 7),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: selected ? Colors.white : AppColors.textMuted),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Shown right after registration OR when logging in with a PENDING student account.
/// Features open-source human character illustration (`pending_approval.svg`).
class PendingApprovalScreen extends StatelessWidget {
  const PendingApprovalScreen({
    super.key,
    required this.name,
    required this.email,
    this.school,
    this.period,
    this.isBoarding,
  });

  final String name;
  final String email;
  final String? school;
  final String? period;
  final bool? isBoarding;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primary,
      body: SafeArea(
        child: MobileMaxWidth(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Hero Open-Source Human Character (unDraw time-management, flat on solid blue)
                  const SizedBox(
                    height: 162,
                    child: Center(
                      child: FloatingBob(
                        offsetY: 3.5,
                        child: CharacterIllustration(
                          assetPath: 'assets/characters/pending_approval.svg',
                          height: 156,
                          onBlueSurface: true,
                          fallbackIcon: Icons.hourglass_top_rounded,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppColors.lime,
                      borderRadius: BorderRadius.circular(32),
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
                            'Pendaftaran Dikirim!',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.charcoal, letterSpacing: -0.5),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Akun kamu sedang ditinjau oleh Admin Griyasoft. Setelah disetujui (Approved), kamu bisa langsung masuk dan absen.',
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 12.5, color: AppColors.charcoal, height: 1.45, fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 16),
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
                            child: Column(
                              children: [
                                _SummaryLine('Nama', name),
                                const Divider(height: 16),
                                _SummaryLine('Email', email),
                                if (school != null && school!.isNotEmpty) ...[
                                  const Divider(height: 16),
                                  _SummaryLine('Sekolah', school!),
                                ],
                                if (period != null && period!.isNotEmpty) ...[
                                  const Divider(height: 16),
                                  _SummaryLine('Masa PKL', period!),
                                ],
                                if (isBoarding != null) ...[
                                  const Divider(height: 16),
                                  _SummaryLine('Biaya Pembinaan', isBoarding! ? 'Rp 300.000 / bln (Kos)' : 'Rp 100.000 / bln (Laju)'),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          AppPrimaryPillButton(
                            label: 'Kembali ke Login',
                            icon: Icons.login_rounded,
                            onTap: () => Navigator.pop(context),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
    );
  }
}

class _SummaryLine extends StatelessWidget {
  const _SummaryLine(this.label, this.value);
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
