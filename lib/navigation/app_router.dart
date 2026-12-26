import 'package:flutter/material.dart';
import 'main_scaffold.dart';
import '../core/widgets/coming_soon_screen.dart';
import '../features/s01_onboarding/presentation/screens/app_splash_screen.dart';
import '../features/s01_onboarding/presentation/screens/splash_screen.dart';
import '../features/s02_auth/presentation/screens/login_screen.dart';
import '../features/s02_auth/presentation/screens/forgot_password_screen.dart';
import '../features/s02_auth/presentation/screens/signup_screen.dart';
import '../features/s03_personalization/presentation/screens/personalization_screen.dart';
import '../features/s05_market_overview/presentation/screens/market_overview_screen.dart';
import '../features/s06_watchlist/presentation/screens/watchlist_screen.dart';
import '../features/s07_charts/presentation/screens/advanced_chart_screen.dart';
import '../features/s09_research/presentation/screens/instrument_research_screen.dart';
import '../features/s10_ai_assistant/presentation/screens/ai_assistant_screen.dart';
import '../features/s11_options_desk/presentation/screens/options_desk_screen.dart';
import '../features/s14_paper_terminal/presentation/screens/paper_trading_screen.dart';
import '../features/s15_signals/presentation/screens/signals_feed_screen.dart';
import '../features/s16_portfolio/presentation/screens/portfolio_journal_screen.dart';
import '../features/s17_broker_hub/presentation/screens/broker_hub_screen.dart';
import '../features/s18_alerts/presentation/screens/alerts_screen.dart';
import '../features/s19_billing/presentation/screens/subscription_screen.dart';
import '../features/s20_profile/presentation/screens/profile_screen.dart';
import '../features/s21_admin_console/presentation/screens/admin_console_screen.dart';

class AppRouter {
  AppRouter._();

  static Map<String, WidgetBuilder> get routes => {
    '/splash': (context) => const AppSplashScreen(),
    '/': (context) => const SplashScreen(),
    '/login': (context) => const LoginScreen(),
    '/signup': (context) => const SignupScreen(),
    '/forgot_password': (context) {
      final args = ModalRoute.of(context)?.settings.arguments;
      return ForgotPasswordScreen(initialEmail: args is String ? args : null);
    },
    '/personalization': (context) => const PersonalizationScreen(),
    '/dashboard': (context) => const MainScaffold(),
    '/market_overview': (context) => const MarketOverviewScreen(),
    '/watchlist': (context) => const WatchlistScreen(),
    '/chart': (context) => const AdvancedChartScreen(),
    '/scanner': (context) =>
        const ComingSoonScreen(label: 'Scanner', showBackButton: true),
    '/research': (context) => const InstrumentResearchScreen(),
    '/ai_assistant': (context) => const AiAssistantScreen(),
    '/options': (context) => const OptionsDeskScreen(),
    '/strategy_builder': (context) =>
        const ComingSoonScreen(label: 'Algo Lab', showBackButton: true),
    '/backtest_results': (context) =>
        const ComingSoonScreen(label: 'Backtest', showBackButton: true),
    '/paper_terminal': (context) => const PaperTradingScreen(),
    '/signals': (context) => const SignalsFeedScreen(showBackButton: true),
    '/portfolio': (context) => const PortfolioJournalScreen(),
    '/broker_hub': (context) => const BrokerHubScreen(),
    '/alerts': (context) => const AlertsScreen(),
    '/subscription': (context) => const SubscriptionScreen(),
    '/profile': (context) => const ProfileScreen(),
    '/admin': (context) => const AdminConsoleScreen(),
  };
}