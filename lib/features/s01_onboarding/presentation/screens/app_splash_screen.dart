import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../repository/auth/auth_repository.dart';
import '../../../s04_dashboard/providers/home_provider.dart';
import '../../../s06_watchlist/providers/watchlist_provider.dart';
import '../../../../core/theme/app_colors.dart';

class AppSplashScreen extends ConsumerStatefulWidget {
  const AppSplashScreen({super.key});

  @override
  ConsumerState<AppSplashScreen> createState() => _AppSplashScreenState();
}

class _AppSplashScreenState extends ConsumerState<AppSplashScreen> {
  static const _minimum = Duration(milliseconds: 1400);
  static const _maximumWait = Duration(seconds: 6);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  Future<void> _start() async {
    final shownFor = Future<void>.delayed(_minimum);
    final auth = ref.read(authRepositoryProvider);
    if (auth.isLoggedIn) {
      try {
        await auth.checkSession().timeout(_maximumWait);
      } catch (_) {
        // Offline or slow: screens refresh the session on their first call.
      }
    }
    if (!mounted) return;
    final release = auth.isLoggedIn ? await _loadHomeData() : null;
    await shownFor;

    // If the session expired meanwhile, the app has already opened Login.
    if (!mounted || ModalRoute.of(context)?.isCurrent != true) {
      release?.call();
      return;
    }
    Navigator.pushReplacementNamed(
        context, auth.isLoggedIn ? '/dashboard' : '/');
    // Release only after the dashboard has built and is listening itself.
    if (release != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => release());
    }
  }

  /// Loads home and watchlist data so the dashboard opens filled. A slow or
  /// failed load never blocks the app; those screens show their own errors.
  /// Returns a callback that releases this screen's hold on the data.
  Future<VoidCallback> _loadHomeData() async {
    final container = ProviderScope.containerOf(context, listen: false);
    // Both providers are autoDispose, so hold them until the dashboard does.
    final home = container.listen(homeProvider, (_, __) {});
    final watchlists = container.listen(watchlistsProvider, (_, __) {});
    try {
      await Future.wait<Object?>([
        container.read(homeProvider.future),
        container.read(watchlistsProvider.future),
      ]).timeout(_maximumWait);
    } catch (_) {}
    return () {
      home.close();
      watchlists.close();
    };
  }

  @override
  Widget build(BuildContext context) {
    return const AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.black,
        body: SafeArea(
          child: Stack(children: [
            Center(child: _Brand()),
            Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: EdgeInsets.only(bottom: 56),
                child: SizedBox(
                  width: 120,
                  child: LinearProgressIndicator(
                    minHeight: 3,
                    color: AppColors.brandLime,
                    backgroundColor: AppColors.white24,
                    semanticsLabel: 'Loading',
                  ),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

/// The arrow mark and the TICAR name.
class _Brand extends StatelessWidget {
  const _Brand();

  @override
  Widget build(BuildContext context) {
    return const FittedBox(
      fit: BoxFit.scaleDown,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 32),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          CustomPaint(size: Size(64, 64), painter: _MarkPainter()),
          SizedBox(width: 14),
          Text(
            'TICAR',
            textScaler: TextScaler.noScaling,
            style: TextStyle(
              color: AppColors.white,
              fontSize: 48,
              fontWeight: FontWeight.w800,
              letterSpacing: 1,
              height: 1,
            ),
          ),
          Padding(
            padding: EdgeInsets.only(left: 2, bottom: 32),
            child: Text(
              '™',
              textScaler: TextScaler.noScaling,
              style: TextStyle(color: AppColors.brandLime, fontSize: 14),
            ),
          ),
        ]),
      ),
    );
  }
}

class _MarkPainter extends CustomPainter {
  const _MarkPainter();

  // Traced from the logo, as fractions of the tile.
  static const _arrow = [
    Offset(0.250, 0.210),
    Offset(0.745, 0.183),
    Offset(0.790, 0.188),
    Offset(0.825, 0.220),
    Offset(0.833, 0.725),
    Offset(0.720, 0.812),
    Offset(0.700, 0.802),
    Offset(0.692, 0.430),
    Offset(0.046, 1.180),
    Offset(-0.145, 1.145),
    Offset(0.570, 0.345),
    Offset(0.165, 0.350),
    Offset(0.165, 0.332),
    Offset(0.245, 0.215),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final tile = RRect.fromRectAndRadius(
        Offset.zero & size, Radius.circular(size.width * .22));
    canvas.drawRRect(tile, Paint()..color = AppColors.brandLime);
    canvas.clipRRect(tile);
    final arrow = Path()
      ..addPolygon(
          [for (final o in _arrow) Offset(o.dx * size.width, o.dy * size.height)],
          true);
    canvas.drawPath(arrow, Paint()..color = AppColors.black);
  }

  @override
  bool shouldRepaint(_MarkPainter oldDelegate) => false;
}