import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_provider.dart';
import 'navigation/app_router.dart';
import 'repository/auth/auth_repository.dart';

class BoldApp extends ConsumerStatefulWidget {
  const BoldApp({super.key});

  @override
  ConsumerState<BoldApp> createState() => _BoldAppState();
}

class _BoldAppState extends ConsumerState<BoldApp> with WidgetsBindingObserver {
  final _navigatorKey = GlobalKey<NavigatorState>();
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();
  late final String _initialRoute;

  @override
  void initState() {
    super.initState();
    _initialRoute =
    ref.read(authRepositoryProvider).isLoggedIn ? '/dashboard' : '/';
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkSession());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _checkSession();
  }

  void _checkSession() => ref.read(authRepositoryProvider).checkSession();

  @override
  Widget build(BuildContext context) {
    ref.listen(sessionExpiredProvider, (_, __) {
      _navigatorKey.currentState
          ?.pushNamedAndRemoveUntil('/login', (route) => false);
      _messengerKey.currentState?.showSnackBar(
        const SnackBar(content: Text('Session expired. Please log in again.')),
      );
    });

    final themeMode = ref.watch(themeModeProvider);

    return MaterialApp(
      title: 'BOLD Trading Platform',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      navigatorKey: _navigatorKey,
      scaffoldMessengerKey: _messengerKey,
      initialRoute: _initialRoute,
      // Prevent Flutter from splitting '/dashboard' into ['/', '/dashboard'],
      // which previously pushed SplashScreen underneath the logged-in dashboard.
      onGenerateInitialRoutes: (initialRoute) {
        final builder = AppRouter.routes[initialRoute] ?? AppRouter.routes['/']!;
        return [
          MaterialPageRoute<void>(
            settings: RouteSettings(name: initialRoute),
            builder: builder,
          ),
        ];
      },
      routes: AppRouter.routes,
    );
  }
}