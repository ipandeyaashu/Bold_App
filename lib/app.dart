import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/theme/app_theme.dart';
import 'navigation/app_router.dart';
import 'repository/auth/auth_repository.dart';

class BoldApp extends ConsumerWidget {
  const BoldApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loggedIn = ref.read(authRepositoryProvider).isLoggedIn;

    return MaterialApp(
      title: 'BOLD Trading Platform',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      initialRoute: loggedIn ? '/dashboard' : '/',
      routes: AppRouter.routes,
    );
  }
}