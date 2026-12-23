import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/api_service.dart';
import '../core/theme.dart';
import '../core/widgets.dart';
import 'login_screen.dart';
import 'main_shell.dart';
import 'register_screen.dart';

/// Clean, minimalist Sporty Editorial Onboarding Screen featuring Open-Source Human Characters
/// centered on an Electric Blue gradient canvas with signature Acid-Lime bottom sheet & Jet-Black dock.
class OnboardingScreen extends StatefulWidget {
  final bool hasSession;
  final bool isReplay;
  const OnboardingScreen({super.key, this.hasSession = false, this.isReplay = false});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pageCtrl = PageController();
  int _page = 0;

  static const _slides = [
    _OnboardingSlide(
      assetPath: 'assets/characters/welcome.svg',
      headlineLime: 'Griyasoft',
      headlineWhite: 'PKL Mobile',
      eyebrow: 'Talent Hub',
      sheetTitle: 'Pendampingan PKL Terpadu',
      sheetSubtitle: 'Semua aktivitas magang terasa lebih terarah & rapi',
      sheetIcon: Icons.auto_awesome_rounded,
    ),
    _OnboardingSlide(
      assetPath: 'assets/characters/location.svg',
      headlineLime: 'Presensi',
      headlineWhite: 'GPS Selfie',
      eyebrow: 'Auto Check-In',
      sheetTitle: 'Absen Akurat & Real-Time',
      sheetSubtitle: 'Pratinjau selfie masuk, pulang & peta radius kantor',
      sheetIcon: Icons.camera_alt_rounded,
    ),
    _OnboardingSlide(
      assetPath: 'assets/characters/journal.svg',
      headlineLime: 'Logbook &',
      headlineWhite: 'Laporan PKL',
      eyebrow: 'Daily Report',
      sheetTitle: 'Jurnal Harian & Tagihan',
      sheetSubtitle: 'Catat kegiatan harian & bukti bayar langsung ke pembimbing',
      sheetIcon: Icons.menu_book_rounded,
    ),
    _OnboardingSlide(
      assetPath: 'assets/characters/ready.svg',
      headlineLime: 'Siap Mulai',
      headlineWhite: 'Karir PKL',
      eyebrow: 'Griyasoft App',
      sheetTitle: 'Selamat Datang di Griyasoft!',
      sheetSubtitle: 'Masuk sekarang atau daftar sebagai peserta baru',
      sheetIcon: Icons.verified_rounded,
    ),
  ];

  @override
  void initState() {
    super.initState();
    CharacterIllustration.precache(_slides.map((s) => s.assetPath).toList());
  }

  @override
  void dispose() {
    _pageCtrl.dispose();
    super.dispose();
  }

  void _finishToApp() {
    HapticFeedback.lightImpact();
    ApiService.instance.markOnboardingSeen();
    if (widget.isReplay && Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
      return;
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => widget.hasSession ? const MainShell() : const LoginScreen(),
      ),
    );
  }

  void _goToRegister() {
    HapticFeedback.lightImpact();
    ApiService.instance.markOnboardingSeen();
    final nav = Navigator.of(context);
    if (widget.isReplay && nav.canPop()) {
      nav.pop();
      nav.push(MaterialPageRoute(builder: (_) => const RegisterScreen()));
      return;
    }
    nav.pushReplacement(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
    nav.push(
      MaterialPageRoute(builder: (_) => const RegisterScreen()),
    );
  }

  void _prev() {
    if (_page > 0) {
      HapticFeedback.selectionClick();
      _pageCtrl.previousPage(duration: const Duration(milliseconds: 300), curve: Curves.easeOutCubic);
    }
  }

  void _next() {
    HapticFeedback.selectionClick();
    if (_page < _slides.length - 1) {
      _pageCtrl.nextPage(duration: const Duration(milliseconds: 300), curve: Curves.easeOutCubic);
    } else {
      _finishToApp();
    }
  }

  @override
  Widget build(BuildContext context) {
    final slide = _slides[_page];
    final isLast = _page == _slides.length - 1;
    final bottomPad = MediaQuery.paddingOf(context).bottom;

    return Scaffold(
      backgroundColor: AppColors.primary,
      body: SafeArea(
        bottom: false,
        child: MobileMaxWidth(
          child: Column(
            children: [
              // Clean Left-Aligned Editorial Headline
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 24, 22, 8),
                child: SizedBox(
                  width: double.infinity,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 260),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    layoutBuilder: (currentChild, previousChildren) => Stack(
                      alignment: Alignment.centerLeft,
                      children: [
                        ...previousChildren,
                        ?currentChild,
                      ],
                    ),
                    transitionBuilder: (child, anim) => FadeTransition(
                      opacity: anim,
                      child: SlideTransition(
                        position: Tween<Offset>(begin: const Offset(0, 0.1), end: Offset.zero).animate(anim),
                        child: child,
                      ),
                    ),
                    child: Column(
                      key: ValueKey<int>(_page),
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          slide.headlineLime,
                          textAlign: TextAlign.left,
                          style: const TextStyle(
                            fontSize: 38,
                            fontWeight: FontWeight.w900,
                            height: 0.96,
                            letterSpacing: -1.2,
                            color: AppColors.lime,
                          ),
                        ),
                        Text(
                          slide.headlineWhite,
                          textAlign: TextAlign.left,
                          style: const TextStyle(
                            fontSize: 38,
                            fontWeight: FontWeight.w900,
                            height: 1.04,
                            letterSpacing: -1.2,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                          decoration: BoxDecoration(
                            color: AppColors.primaryChip,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            slide.eyebrow,
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                              letterSpacing: 0.2,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // Clean Centered Human Character Showcase (solid flat blue canvas)
              Expanded(
                child: PageView.builder(
                  controller: _pageCtrl,
                  itemCount: _slides.length,
                  onPageChanged: (i) {
                    HapticFeedback.selectionClick();
                    setState(() => _page = i);
                  },
                  itemBuilder: (context, idx) {
                    final s = _slides[idx];
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                      child: Center(
                        child: FloatingBob(
                          offsetY: 4.5,
                          child: CharacterIllustration(
                            assetPath: s.assetPath,
                            onBlueSurface: true,
                            fallbackIcon: s.sheetIcon,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),

              // Bottom Signature Acid-Lime Sheet
              Container(
                width: double.infinity,
                padding: EdgeInsets.fromLTRB(16, 16, 16, bottomPad > 0 ? bottomPad + 8 : 18),
                decoration: const BoxDecoration(
                  color: AppColors.lime,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Inner Feature Highlight Card
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.limeDeep,
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 220),
                        child: Row(
                          key: ValueKey<int>(_page),
                          children: [
                            Container(
                              width: 46,
                              height: 46,
                              decoration: const BoxDecoration(color: AppColors.charcoal, shape: BoxShape.circle),
                              child: Icon(slide.sheetIcon, color: AppColors.lime, size: 21),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    slide.sheetTitle,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w900,
                                      color: AppColors.charcoal,
                                      letterSpacing: -0.2,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    slide.sheetSubtitle,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.charcoalSoft,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    AnimatedSize(
                      duration: const Duration(milliseconds: 240),
                      curve: Curves.easeOutCubic,
                      child: (isLast && !widget.hasSession)
                          ? Padding(
                              padding: const EdgeInsets.only(top: 10),
                              child: BouncyTap(
                                onTap: _goToRegister,
                                child: Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: const Wrap(
                                    alignment: WrapAlignment.center,
                                    crossAxisAlignment: WrapCrossAlignment.center,
                                    children: [
                                      Text(
                                        'Belum punya akun? ',
                                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.charcoal),
                                      ),
                                      Text(
                                        'Daftar Program PKL',
                                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: AppColors.primaryDeep),
                                      ),
                                      SizedBox(width: 5),
                                      Icon(Icons.arrow_forward_rounded, size: 14, color: AppColors.primaryDeep),
                                    ],
                                  ),
                                ),
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),

                    const SizedBox(height: 12),

                    // Signature Jet-Black Pill Navigation Dock (<   ══ • •   >)
                    Container(
                      height: 60,
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      decoration: BoxDecoration(
                        color: AppColors.charcoal,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          BouncyTap(
                            onTap: _page > 0 ? _prev : null,
                            child: Container(
                              width: 48,
                              height: 48,
                              decoration: const BoxDecoration(
                                color: AppColors.charcoalSoft,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.chevron_left_rounded,
                                color: _page > 0 ? Colors.white : AppColors.textMuted,
                                size: 24,
                              ),
                            ),
                          ),

                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: List.generate(_slides.length, (i) {
                              final active = i == _page;
                              return GestureDetector(
                                onTap: () => _pageCtrl.animateToPage(
                                  i,
                                  duration: const Duration(milliseconds: 280),
                                  curve: Curves.easeOutCubic,
                                ),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 240),
                                  curve: Curves.easeOutCubic,
                                  width: active ? 22 : 7,
                                  height: 7,
                                  margin: const EdgeInsets.symmetric(horizontal: 3.5),
                                  decoration: BoxDecoration(
                                    color: active ? AppColors.lime : AppColors.charcoalSoft,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                ),
                              );
                            }),
                          ),

                          BouncyTap(
                            onTap: _next,
                            child: Container(
                              height: 48,
                              padding: EdgeInsets.symmetric(horizontal: isLast ? 16 : 0),
                              constraints: const BoxConstraints(minWidth: 48),
                              decoration: BoxDecoration(
                                color: AppColors.lime,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  if (isLast) ...[
                                    const Text(
                                      'Mulai',
                                      style: TextStyle(
                                        color: AppColors.charcoal,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                  ],
                                  Icon(
                                    isLast ? Icons.arrow_forward_rounded : Icons.chevron_right_rounded,
                                    color: AppColors.charcoal,
                                    size: isLast ? 19 : 25,
                                  ),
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
            ],
          ),
        ),
      ),
    );
  }
}

class _OnboardingSlide {
  const _OnboardingSlide({
    required this.assetPath,
    required this.headlineLime,
    required this.headlineWhite,
    required this.eyebrow,
    required this.sheetTitle,
    required this.sheetSubtitle,
    required this.sheetIcon,
  });

  final String assetPath;
  final String headlineLime;
  final String headlineWhite;
  final String eyebrow;
  final String sheetTitle;
  final String sheetSubtitle;
  final IconData sheetIcon;
}
