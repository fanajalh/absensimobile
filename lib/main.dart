import 'dart:ui';

import 'package:flutter/material.dart';

import 'core/api_service.dart';
import 'core/avatar_store.dart';
import 'core/theme.dart';
import 'core/widgets.dart';
import 'screens/onboarding_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const GriyasoftAbsensiApp());
}

class GriyasoftAbsensiApp extends StatelessWidget {
  const GriyasoftAbsensiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Griyasoft PKL',
      debugShowCheckedModeBanner: false,
      scrollBehavior: const _AppScrollBehavior(),
      theme: buildGriyasoftTheme(),
      home: const _SplashGate(),
    );
  }
}

class _AppScrollBehavior extends MaterialScrollBehavior {
  const _AppScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => const {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.stylus,
        PointerDeviceKind.trackpad,
      };
}

class _SplashGate extends StatefulWidget {
  const _SplashGate();

  @override
  State<_SplashGate> createState() => _SplashGateState();
}

class _SplashGateState extends State<_SplashGate> {
  @override
  void initState() {
    super.initState();
    _checkSession();
  }

  Future<void> _checkSession() async {
    final results = await Future.wait([
      ApiService.instance.hasAnySession(),
      AvatarStore.instance.load(),
      CharacterIllustration.precache(const [
        'assets/characters/welcome.svg',
        'assets/characters/location.svg',
        'assets/characters/journal.svg',
        'assets/characters/ready.svg',
        'assets/characters/login.svg',
      ]),
    ]);
    if (!mounted) return;
    final hasSession = results[0] as bool;
    // Tester mode: selalu tampilkan Onboarding setiap kali aplikasi dibuka
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => OnboardingScreen(hasSession: hasSession)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        color: AppColors.primary,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: AppColors.lime,
                  borderRadius: BorderRadius.circular(24),
                ),
                alignment: Alignment.center,
                child: const Text(
                  'G',
                  style: TextStyle(
                    color: AppColors.charcoal,
                    fontSize: 34,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -1,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Griyasoft PKL',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 18),
              const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(color: AppColors.lime, strokeWidth: 2.5),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
