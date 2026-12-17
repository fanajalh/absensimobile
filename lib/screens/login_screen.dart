import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/api_service.dart';
import '../core/theme.dart';
import '../core/widgets.dart';
import 'main_shell.dart';
import 'onboarding_screen.dart';
import 'register_screen.dart';

/// Polished Electric Royal Blue + Acid-Lime Login Screen with Open-Source Human Character Hero.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailCtrl = TextEditingController(text: 'siswa@griyasoft.id');
  final _passCtrl = TextEditingController(text: 'password');
  final _urlCtrl = TextEditingController();
  bool _obscure = true;
  bool _loading = false;
  bool _showServer = false;

  @override
  void initState() {
    super.initState();
    CharacterIllustration.precache(const [
      'assets/characters/login.svg',
      'assets/characters/register_account.svg',
    ]);
    ApiService.instance.getBaseUrl().then((v) {
      if (mounted) _urlCtrl.text = v;
    }).catchError((_) {});
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _urlCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_emailCtrl.text.trim().isEmpty || _passCtrl.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Email dan kata sandi wajib diisi.'), backgroundColor: AppColors.rose),
      );
      return;
    }
    HapticFeedback.lightImpact();
    setState(() => _loading = true);
    try {
      if (_urlCtrl.text.trim().isNotEmpty) {
        await ApiService.instance.setBaseUrl(_urlCtrl.text.trim());
      }
      final data = await ApiService.instance.login(_emailCtrl.text.trim(), _passCtrl.text);
      if (!mounted) return;
      final user = ApiService.asMap(data['user']);
      final student = ApiService.asMap(user?['student']);
      final status = (student?['status']?.toString() ?? 'APPROVED').toUpperCase();
      if (status != 'APPROVED') {
        await ApiService.instance.savePendingProfile(
          {
            'name': user?['name']?.toString() ?? _emailCtrl.text.trim().split('@').first,
            'email': user?['email']?.toString() ?? _emailCtrl.text.trim(),
            'school': student?['school']?.toString() ?? '',
            'major': student?['major']?.toString() ?? '',
            'gender': student?['gender']?.toString() ?? '',
            'start_date': student?['start_date']?.toString() ?? '',
            'end_date': student?['end_date']?.toString() ?? '',
            'has_laptop': student?['has_laptop'],
            'is_boarding': student?['is_boarding'],
            'status': status,
          },
          emailForRecheck: _emailCtrl.text.trim(),
          passwordForRecheck: _passCtrl.text,
        );
        if (!mounted) return;
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const MainShell(initialPending: true)),
        );
      } else {
        await ApiService.instance.clearPendingProfile();
        if (!mounted) return;
        Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const MainShell()));
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.statusCode == 403 && e.message.toUpperCase().contains('PENDING')) {
        await ApiService.instance.savePendingProfile(
          {
            'name': _emailCtrl.text.trim().split('@').first,
            'email': _emailCtrl.text.trim(),
            'status': 'PENDING',
          },
          emailForRecheck: _emailCtrl.text.trim(),
          passwordForRecheck: _passCtrl.text,
        );
        if (!mounted) return;
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const MainShell(initialPending: true)),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message), backgroundColor: AppColors.rose));
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString()), backgroundColor: AppColors.rose));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primary,
      body: SafeArea(
        child: MobileMaxWidth(
          child: Column(
            children: [
              // Top Brand Pill + Guide & Server Config Controls
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.fromLTRB(6, 6, 14, 6),
                      decoration: BoxDecoration(
                        color: AppColors.primaryChip,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 28,
                            height: 28,
                            decoration: const BoxDecoration(color: AppColors.lime, shape: BoxShape.circle),
                            alignment: Alignment.center,
                            child: const Text('G', style: TextStyle(color: AppColors.charcoal, fontWeight: FontWeight.w900, fontSize: 13)),
                          ),
                          const SizedBox(width: 8),
                          const Text('Griyasoft PKL', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13)),
                        ],
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        BouncyTap(
                          onTap: () => Navigator.of(context).pushReplacement(
                            MaterialPageRoute(builder: (_) => const OnboardingScreen(hasSession: false)),
                          ),
                          child: Container(
                            width: 36,
                            height: 36,
                            decoration: const BoxDecoration(
                              color: AppColors.primaryChip,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.auto_awesome_rounded, color: AppColors.lime, size: 17),
                          ),
                        ),
                        const SizedBox(width: 8),
                        BouncyTap(
                          onTap: () => setState(() => _showServer = !_showServer),
                          child: Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: _showServer ? AppColors.lime : AppColors.primaryChip,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(Icons.dns_outlined, color: _showServer ? AppColors.charcoal : Colors.white, size: 17),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Scrollable Hero Character + Acid-Lime Login Card + Register CTA
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(18, 6, 18, 22),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Open-Source Human Character Hero (unDraw secure-login, flat on Electric Blue)
                        const FadeSlideIn(
                          delayMs: 0,
                          child: SizedBox(
                            height: 146,
                            child: Center(
                              child: FloatingBob(
                                offsetY: 3.5,
                                child: CharacterIllustration(
                                  assetPath: 'assets/characters/login.svg',
                                  height: 142,
                                  onBlueSurface: true,
                                  fallbackIcon: Icons.lock_open_rounded,
                                ),
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 6),

                        const FadeSlideIn(
                          delayMs: 30,
                          child: Column(
                            children: [
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text.rich(
                                  TextSpan(
                                    children: [
                                      TextSpan(
                                        text: 'Griyasoft ',
                                        style: TextStyle(
                                          fontSize: 30,
                                          fontWeight: FontWeight.w900,
                                          height: 1.05,
                                          letterSpacing: -0.9,
                                          color: AppColors.lime,
                                        ),
                                      ),
                                      TextSpan(
                                        text: 'PKL',
                                        style: TextStyle(
                                          fontSize: 30,
                                          fontWeight: FontWeight.w900,
                                          height: 1.05,
                                          letterSpacing: -0.9,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ],
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Presensi GPS, Jurnal Harian, Proyek & Tagihan',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: Colors.white,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 18),

                        // Acid-Lime Framed Login Card (flat crisp design, zero shadow)
                        FadeSlideIn(
                          delayMs: 60,
                          child: Container(
                            padding: const EdgeInsets.all(15),
                            decoration: BoxDecoration(
                              color: AppColors.lime,
                              borderRadius: BorderRadius.circular(30),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 4),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 40,
                                        height: 40,
                                        decoration: const BoxDecoration(color: AppColors.charcoal, shape: BoxShape.circle),
                                        child: const Icon(Icons.lock_open_rounded, color: AppColors.lime, size: 19),
                                      ),
                                      const SizedBox(width: 12),
                                      const Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'Masuk Akun Siswa',
                                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: AppColors.charcoal, letterSpacing: -0.3),
                                            ),
                                            Text(
                                              'Gunakan email & sandi PKL terdaftar',
                                              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppColors.charcoalSoft),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 14),
                                Container(
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22)),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Padding(
                                        padding: EdgeInsets.only(left: 2, bottom: 5),
                                        child: Text('EMAIL SISWA', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: AppColors.primary, letterSpacing: 0.4)),
                                      ),
                                      TextField(
                                        controller: _emailCtrl,
                                        keyboardType: TextInputType.emailAddress,
                                        textInputAction: TextInputAction.next,
                                        decoration: const InputDecoration(
                                          prefixIcon: Icon(Icons.mail_outline_rounded, size: 19),
                                          hintText: 'siswa@griyasoft.id',
                                        ),
                                      ),
                                      const SizedBox(height: 12),
                                      const Padding(
                                        padding: EdgeInsets.only(left: 2, bottom: 5),
                                        child: Text('KATA SANDI', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: AppColors.primary, letterSpacing: 0.4)),
                                      ),
                                      TextField(
                                        controller: _passCtrl,
                                        obscureText: _obscure,
                                        textInputAction: TextInputAction.done,
                                        onSubmitted: (_) {
                                          if (!_loading) _submit();
                                        },
                                        decoration: InputDecoration(
                                          prefixIcon: const Icon(Icons.key_rounded, size: 19),
                                          hintText: 'Masukkan kata sandi',
                                          suffixIcon: IconButton(
                                            icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 19),
                                            onPressed: () => setState(() => _obscure = !_obscure),
                                          ),
                                        ),
                                      ),
                                      AnimatedSize(
                                        duration: const Duration(milliseconds: 220),
                                        curve: Curves.easeOutCubic,
                                        child: _showServer
                                            ? Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  const SizedBox(height: 12),
                                                  const Padding(
                                                    padding: EdgeInsets.only(left: 2, bottom: 5),
                                                    child: Text('SERVER API URL', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: AppColors.textMuted, letterSpacing: 0.4)),
                                                  ),
                                                  TextField(
                                                    controller: _urlCtrl,
                                                    decoration: const InputDecoration(
                                                      prefixIcon: Icon(Icons.link_rounded, size: 19),
                                                      hintText: 'http://127.0.0.1:8000/api/v1',
                                                    ),
                                                  ),
                                                ],
                                              )
                                            : const SizedBox.shrink(),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 14),
                                AppPrimaryPillButton(
                                  label: _loading ? 'Memverifikasi...' : 'Masuk Sekarang',
                                  icon: Icons.arrow_forward_rounded,
                                  loading: _loading,
                                  onTap: _submit,
                                ),
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(height: 14),

                        // Solid Deep Blue Register Pill CTA
                        FadeSlideIn(
                          delayMs: 90,
                          child: BouncyTap(
                            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const RegisterScreen())),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                              decoration: BoxDecoration(
                                color: AppColors.primaryChip,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: const Wrap(
                                alignment: WrapAlignment.center,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text('Belum punya akun? ', style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w500)),
                                  Text('Daftar Program PKL', style: TextStyle(color: AppColors.lime, fontSize: 13, fontWeight: FontWeight.w900)),
                                  SizedBox(width: 6),
                                  Icon(Icons.arrow_forward_rounded, color: AppColors.lime, size: 16),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
