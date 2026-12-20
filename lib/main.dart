import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';

import 'core/api_service.dart';
import 'core/avatar_store.dart';
import 'core/theme.dart';
import 'core/widgets.dart';
import 'screens/login_screen.dart';
import 'screens/main_shell.dart';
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
      title: 'Griyasoft',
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
    bool hasSession = false;
    bool seenOnboarding = false;
    try {
      final results = await Future.wait<Object?>([
        ApiService.instance.hasAnySession().catchError((_) => false),
        ApiService.instance.hasSeenOnboarding().catchError((_) => false),
        AvatarStore.instance.load().catchError((_) {}),
      ]);
      hasSession = results[0] == true;
      seenOnboarding = results[1] == true;
    } catch (_) {
      hasSession = false;
      seenOnboarding = false;
    }
    if (!mounted) return;

    // Precache onboarding/login SVGs in background without blocking startup.
    if (!hasSession) {
      unawaited(
        CharacterIllustration.precache(const [
          'assets/characters/welcome.svg',
          'assets/characters/location.svg',
          'assets/characters/journal.svg',
          'assets/characters/ready.svg',
          'assets/characters/login.svg',
        ]).catchError((_) {}),
      );
    }

    final Widget target;
    if (hasSession) {
      target = const MainShell();
    } else if (seenOnboarding) {
      target = const LoginScreen();
    } else {
      target = const OnboardingScreen(hasSession: false);
    }

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => target),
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
                width: 84,
                height: 84,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(26),
                ),
                child: Image.asset(
                  'assets/images/logo-icon.png',
                  fit: BoxFit.contain,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Griyasoft',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 18),
              const AppLoadingIndicator(size: 28, color: AppColors.lime, strokeWidth: 2.8),
            ],
          ),
        ),
      ),
    );
  }
}
