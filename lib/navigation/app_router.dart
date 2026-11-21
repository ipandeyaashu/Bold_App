import 'package:flutter/material.dart';
import '../features/s01_onboarding/presentation/screens/splash_screen.dart';
import '../features/s02_auth/presentation/screens/login_screen.dart';
import '../features/s03_personalization/presentation/screens/personalization_screen.dart';

/// MVPRouter — only the first 3 screens are active.
/// All other screen files are present in the codebase; add their routes
/// here when each feature is ready for release.
class AppRouter {
  AppRouter._();

  static Map<String, WidgetBuilder> get routes => {
    '/': (context) => const SplashScreen(),
    '/login': (context) => const LoginScreen(),
    '/personalization': (context) => const PersonalizationScreen(),
  };
}
