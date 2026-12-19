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

  static const _stepTitles = [
    'Akun Login',
    'Data Diri & Alamat',
    'Sekolah & Jurusan',
    'Rencana PKL',
  ];

  static const _stepSubtitles = [
    'Buat email dan kata sandi untuk masuk aplikasi',
    'Lengkapi nama, gender, WhatsApp, dan alamat',
    'Pilih asal sekolah dan program keahlian kamu',
    'Atur tanggal mulai, durasi PKL, dan fasilitas',
  ];

  static const _stepShortLabels = ['Akun', 'Data Diri', 'Sekolah', 'Rencana'];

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

  void _showError(String msg) {
    AppTopToast.error(context, msg);
  }

  bool _validateCurrentStep() {
    if (_step == 0) {
      final email = _emailCtrl.text.trim();
      if (!email.contains('@') || !email.contains('.')) {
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
        _showError('Nama lengkap wajib diisi.');
        return false;
      }
      if (_phoneCtrl.text.trim().length < 8) {
        _showError('No. Telepon / WhatsApp wajib diisi dengan benar.');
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
    }
    return true;
  }

  void _nextStep() {
    FocusScope.of(context).unfocus();
    if (!_validateCurrentStep()) return;
    HapticFeedback.selectionClick();
    if (_step < 3) {
      setState(() => _step++);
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
    final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      resizeToAvoidBottomInset: false,
      body: Column(
        children: [
          // Scrollable Blue Hero Banner + Step Form Content (bottom CTA stays beneath keyboard)
          Expanded(
            child: ListView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: EdgeInsets.only(bottom: keyboardInset),
              children: [
                AppBlueHeader(
                  borderRadius: 32,
                  padding: EdgeInsets.fromLTRB(20, MediaQuery.paddingOf(context).top + 14, 20, 22),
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
                              BouncyTap(
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  if (_step > 0) {
                                    setState(() => _step--);
                                  } else {
                                    Navigator.pop(context);
                                  }
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
                                  decoration: BoxDecoration(
                                    color: AppColors.primaryChip,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.arrow_back_rounded, color: Colors.white, size: 17),
                                      const SizedBox(width: 5),
                                      Text(_step > 0 ? 'Kembali' : 'Login', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
                                    ],
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
                                decoration: BoxDecoration(color: AppColors.lime, borderRadius: BorderRadius.circular(999)),
                                child: Text(
                                  'Langkah ${_step + 1} / 4',
                                  style: const TextStyle(color: AppColors.charcoal, fontSize: 11.5, fontWeight: FontWeight.w900),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),

                          // Big, Clean Open-Source Human Character directly on Solid Blue Banner
                          SizedBox(
                            height: 146,
                            width: double.infinity,
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 260),
                              transitionBuilder: (child, anim) => FadeTransition(
                                opacity: anim,
                                child: ScaleTransition(scale: Tween<double>(begin: 0.94, end: 1).animate(anim), child: child),
                              ),
                              child: KeyedSubtree(
                                key: ValueKey<int>(_step),
                                child: CharacterIllustration(
                                  assetPath: _stepAssets[_step],
                                  height: 144,
                                  onBlueSurface: true,
                                  fallbackIcon: Icons.person_add_rounded,
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(height: 14),

                          // Left-Aligned Bold Step Title & Subtitle
                          SizedBox(
                            width: double.infinity,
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
                                    _stepTitles[_step],
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 24,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: -0.6,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    _stepSubtitles[_step],
                                    style: const TextStyle(
                                      color: Color(0xFFDCEBFF),
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w500,
                                      height: 1.35,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),

                          const SizedBox(height: 16),

                          // 4-Segment Solid Progress Stepper with Step Labels
                          Row(
                            children: List.generate(4, (i) {
                              final done = i < _step;
                              final current = i == _step;
                              return Expanded(
                                child: Padding(
                                  padding: EdgeInsets.only(right: i < 3 ? 6 : 0),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      AnimatedContainer(
                                        duration: const Duration(milliseconds: 240),
                                        height: 5,
                                        decoration: BoxDecoration(
                                          color: (done || current) ? AppColors.lime : AppColors.primaryTrack,
                                          borderRadius: BorderRadius.circular(999),
                                        ),
                                      ),
                                      const SizedBox(height: 5),
                                      Text(
                                        _stepShortLabels[i],
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: current ? FontWeight.w900 : FontWeight.w600,
                                          color: current
                                              ? AppColors.lime
                                              : (done ? Colors.white : const Color(0xFFB3D3FF)),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                MobileMaxWidth(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 240),
                      switchInCurve: Curves.easeOutCubic,
                      child: KeyedSubtree(
                        key: ValueKey<int>(_step),
                        child: _buildStepBody(),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Bottom Action Bar
          Container(
            decoration: const BoxDecoration(
              color: AppColors.canvas,
              border: Border(top: BorderSide(color: AppColors.hairline)),
            ),
            child: SafeArea(
              top: false,
              child: Center(
                heightFactor: 1,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: AppSpacing.maxContentWidth),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                    child: AppPrimaryPillButton(
                      label: _submitting
                          ? 'Mengirim Pendaftaran...'
                          : (_step < 3 ? 'Lanjut ke Langkah ${_step + 2}' : 'Kirim Pendaftaran'),
                      icon: _step < 3 ? Icons.arrow_forward_rounded : Icons.check_rounded,
                      loading: _submitting,
                      onTap: _nextStep,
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

  Widget _formCard(Widget child) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(26),
        boxShadow: AppShadows.softCard,
      ),
      child: child,
    );
  }

  Widget _buildStepBody() {
    switch (_step) {
      case 0:
        final emailText = _emailCtrl.text.trim();
        final emailOk = emailText.contains('@') && emailText.contains('.') && emailText.length >= 6;
        final passLenOk = _passCtrl.text.length >= 6;
        final passMatch = _passCtrl.text.isNotEmpty && _passCtrl.text == _confirmPassCtrl.text;
        final confirmMismatch = _confirmPassCtrl.text.isNotEmpty && !passMatch;
        return _formCard(
          AutofillGroup(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppTextField(
                  controller: _emailCtrl,
                  label: 'ALAMAT EMAIL',
                  requiredMark: true,
                  prefixIcon: Icons.mail_outline_rounded,
                  hintText: 'nama@gmail.com',
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email],
                  textInputAction: TextInputAction.next,
                  isValid: emailOk,
                  onChanged: (_) => setState(() {}),
                  onSubmitted: (_) => _passFocus.requestFocus(),
                ),
                const SizedBox(height: 16),
                AppTextField(
                  controller: _passCtrl,
                  focusNode: _passFocus,
                  label: 'KATA SANDI / PASSWORD',
                  requiredMark: true,
                  prefixIcon: Icons.key_rounded,
                  hintText: 'Minimal 6 karakter',
                  isPassword: true,
                  isValid: passLenOk,
                  autofillHints: const [AutofillHints.newPassword],
                  textInputAction: TextInputAction.next,
                  onChanged: (_) => setState(() {}),
                  onSubmitted: (_) => _confirmPassFocus.requestFocus(),
                ),
                const SizedBox(height: 16),
                AppTextField(
                  controller: _confirmPassCtrl,
                  focusNode: _confirmPassFocus,
                  label: 'KONFIRMASI KATA SANDI',
                  requiredMark: true,
                  prefixIcon: Icons.lock_outline_rounded,
                  hintText: 'Ulangi kata sandi',
                  isPassword: true,
                  isValid: passMatch,
                  errorText: confirmMismatch ? 'Konfirmasi kata sandi belum sama' : null,
                  autofillHints: const [AutofillHints.newPassword],
                  textInputAction: TextInputAction.next,
                  onChanged: (_) => setState(() {}),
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
          ),
        );

      case 1:
        final nameOk = _nameCtrl.text.trim().length >= 3;
        final phoneOk = _phoneCtrl.text.trim().length >= 9;
        final addressOk = _addressCtrl.text.trim().length >= 6;
        return _formCard(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppTextField(
                controller: _nameCtrl,
                label: 'NAMA LENGKAP',
                requiredMark: true,
                prefixIcon: Icons.person_outline_rounded,
                hintText: 'Masukkan nama lengkap sesuai identitas',
                textCapitalization: TextCapitalization.words,
                autofillHints: const [AutofillHints.name],
                textInputAction: TextInputAction.next,
                isValid: nameOk,
                onChanged: (_) => setState(() {}),
                onSubmitted: (_) => _phoneFocus.requestFocus(),
              ),
              const SizedBox(height: 16),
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
              AppTextField(
                controller: _phoneCtrl,
                focusNode: _phoneFocus,
                label: 'NO. TELEPON / WHATSAPP',
                requiredMark: true,
                prefixIcon: Icons.phone_outlined,
                hintText: '08xxxxxxxxxx',
                keyboardType: TextInputType.phone,
                autofillHints: const [AutofillHints.telephoneNumber],
                textInputAction: TextInputAction.next,
                isValid: phoneOk,
                onChanged: (_) => setState(() {}),
                onSubmitted: (_) => _addressFocus.requestFocus(),
              ),
              const SizedBox(height: 16),
              AppTextField(
                controller: _addressCtrl,
                focusNode: _addressFocus,
                label: 'ALAMAT LENGKAP',
                requiredMark: true,
                prefixIcon: Icons.location_on_outlined,
                hintText: 'Masukkan alamat tempat tinggal Anda...',
                keyboardType: TextInputType.streetAddress,
                autofillHints: const [AutofillHints.fullStreetAddress],
                textInputAction: TextInputAction.next,
                minLines: 2,
                maxLines: 3,
                isValid: addressOk,
                onChanged: (_) => setState(() {}),
                onSubmitted: (_) => _nextStep(),
              ),
            ],
          ),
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
                      AppTextField(
                        controller: _schoolNameCtrl,
                        prefixIcon: Icons.school_outlined,
                        hintText: 'Contoh: SMKN 1 Pejawaran',
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.next,
                        isValid: _schoolNameCtrl.text.trim().length >= 3,
                        onChanged: (_) => setState(() {}),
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
                        onChanged: (v) => setState(() => _schoolId = v),
                      ),
                    const SizedBox(height: 18),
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
                      AppTextField(
                        controller: _majorNameCtrl,
                        focusNode: _majorNameFocus,
                        prefixIcon: Icons.laptop_mac_rounded,
                        hintText: 'Contoh: PPLG / RPL / TJKT',
                        textCapitalization: TextCapitalization.characters,
                        textInputAction: TextInputAction.next,
                        isValid: _majorNameCtrl.text.trim().length >= 2,
                        onChanged: (_) => setState(() {}),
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
                        onChanged: (v) => setState(() => _majorId = v),
                      ),
                  ],
                ),
        );

      default:
        return Column(
          children: [
            _formCard(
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
                  const SizedBox(height: 18),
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
                  const SizedBox(height: 18),
                  const _FieldLabel('FASILITAS LAPTOP *'),
                  Row(
                    children: [
                      Expanded(
                        child: _SelectChoiceCard(
                          label: 'Ya, Ada',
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
                  const SizedBox(height: 18),
                  const _FieldLabel('RENCANA KOS / BOARDING? *'),
                  Row(
                    children: [
                      Expanded(
                        child: _SelectChoiceCard(
                          label: 'Ya, Kos',
                          icon: Icons.home_rounded,
                          selected: _isBoarding,
                          onTap: () => setState(() => _isBoarding = true),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _SelectChoiceCard(
                          label: 'Tidak (Laju)',
                          icon: Icons.directions_bike_rounded,
                          selected: !_isBoarding,
                          onTap: () => setState(() => _isBoarding = false),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Informasi Biaya Pembinaan (clean high-contrast flat card)
            _formCard(
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.info_outline_rounded, color: AppColors.primary, size: 18),
                      SizedBox(width: 7),
                      Text('Informasi Biaya Pembinaan', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: AppColors.charcoal, letterSpacing: -0.2)),
                    ],
                  ),
                  const SizedBox(height: 3),
                  const Text('Biaya administrasi dan pembinaan per bulan:', style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _PricingCard(
                          price: 'Rp 300.000',
                          tag: 'Peserta Kos',
                          active: _isBoarding,
                          onTap: () => setState(() => _isBoarding = true),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _PricingCard(
                          price: 'Rp 100.000',
                          tag: 'Peserta Laju / PP',
                          active: !_isBoarding,
                          onTap: () => setState(() => _isBoarding = false),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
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
          color: active ? AppColors.lime : AppColors.surfaceInput,
          borderRadius: BorderRadius.circular(18),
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
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: ok ? AppColors.emeraldSoft : AppColors.surfaceInput,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: ok ? AppColors.emerald.withValues(alpha: 0.35) : AppColors.hairline,
          width: 1,
        ),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              ok ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
              size: 13,
              color: ok ? AppColors.emerald : const Color(0xFF94A3B8),
            ),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: ok ? AppColors.emerald : AppColors.textMuted,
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
          color: selected ? AppColors.charcoal : AppColors.surfaceInput,
          borderRadius: BorderRadius.circular(15),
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
