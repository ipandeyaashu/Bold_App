import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../features/s04_dashboard/providers/home_provider.dart';
import '../features/s09_research/providers/research_provider.dart';
import '../features/s06_watchlist/providers/watchlist_provider.dart';
import 'main_tab_provider.dart';
import '../core/theme/app_system_ui.dart';
import '../core/theme/theme_palette.dart';
import '../core/widgets/coming_soon_screen.dart';
import '../features/s04_dashboard/presentation/screens/home_dashboard_screen.dart';
import '../features/s08_scanner/presentation/screens/scanner_screen.dart';
import '../features/s11_options_desk/presentation/screens/options_desk_screen.dart';
import '../features/s12_strategy_builder/presentation/screens/strategy_builder_screen.dart';
import '../features/s09_research/presentation/screens/instrument_research_screen.dart';

/// Primary bottom navigation container (Section 3 SOP):
/// Tabs: Home, Scanner, Trade Desk, Algo Lab, and Research
///
/// To toggle a tab between its real screen and the Coming Soon placeholder,
/// flip its [isLive] flag inside [_screens] below — no other file needs changing.
class MainScaffold extends ConsumerStatefulWidget {
  const MainScaffold({super.key});

  @override
  ConsumerState<MainScaffold> createState() => _MainScaffoldState();
}

class _MainScaffoldState extends ConsumerState<MainScaffold> {
  // ── Tab visibility flags ──────────────────────────────────────────────────
  // Set isLive: true  → shows the real screen.
  // Set isLive: false → shows ComingSoonScreen instead (original file untouched).
  static const List<Widget> _screens = [
    TabGuard(label: 'Home',       isLive: true, child: HomeDashboardScreen()),
    TabGuard(label: 'Scanner',    isLive: true, child: ScannerScreen()),
    TabGuard(label: 'Trade Desk', isLive: false, child: OptionsDeskScreen()),
    TabGuard(label: 'Algo Lab',   isLive: true, child: StrategyBuilderScreen()),
    TabGuard(label: 'Research',   isLive: true,  child: InstrumentResearchScreen()),
  ];

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final currentIndex = ref.watch(mainTabProvider);
    final drawerOpen = ref.watch(drawerOpenProvider);
    // Keeps the data loaded by the splash alive while the dashboard is open.
    ref.listen(homeProvider, (_, __) {});
    ref.listen(watchlistsProvider, (_, __) {});
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppSystemUi.styleFor(context),
      child: Scaffold(
        body: IndexedStack(
          index: currentIndex,
          children: _screens,
        ),
        // Hidden while the drawer is open, so the drawer is full height.
        bottomNavigationBar: drawerOpen ? null : BottomNavigationBar(
          currentIndex: currentIndex,
          onTap: (index) {
            // Research always starts on the category cards.
            ref.read(selectedCategoryProvider.notifier).close();
            // Coming back to Home reloads its data.
            if (index == MainTabNotifier.home && currentIndex != index) {
              ref.invalidate(homeProvider);
            }
            ref.read(mainTabProvider.notifier).select(index);
          },
          selectedItemColor: palette.bullishText,
          unselectedItemColor: palette.textSecondary,
          backgroundColor: palette.surface,
          type: BottomNavigationBarType.fixed,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.dashboard_outlined),
              activeIcon: Icon(Icons.dashboard),
              label: 'Home',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.radar_outlined),
              activeIcon: Icon(Icons.radar),
              label: 'Scanner',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.candlestick_chart_outlined),
              activeIcon: Icon(Icons.candlestick_chart),
              label: 'Trade Desk',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.auto_awesome_outlined),
              activeIcon: Icon(Icons.auto_awesome),
              label: 'Algo Lab',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.psychology_outlined),
              activeIcon: Icon(Icons.psychology),
              label: 'Research',
            ),
          ],
        ),
      ),
    );
  }
}