import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:bold_trading_app/core/providers/shared_prefs_provider.dart';
import 'package:bold_trading_app/core/theme/app_theme.dart';
import 'package:bold_trading_app/core/theme/theme_palette.dart';
import 'package:bold_trading_app/core/theme/theme_provider.dart';
import 'package:bold_trading_app/core/widgets/app_drawer.dart';
import 'package:bold_trading_app/features/s04_dashboard/presentation/screens/home_dashboard_screen.dart';
import 'package:bold_trading_app/features/s09_research/presentation/screens/instrument_research_screen.dart';
import 'package:bold_trading_app/features/s20_profile/presentation/screens/profile_screen.dart';
import 'package:bold_trading_app/features/s20_profile/providers/profile_provider.dart';
import 'package:bold_trading_app/model/user/user_profile.dart';
import 'package:bold_trading_app/navigation/main_scaffold.dart';

class _FakeProfileNotifier extends ProfileNotifier {
  @override
  Future<UserProfile> build() async => const UserProfile(
        id: '1',
        fullName: 'Arjun Sharma',
        email: 'arjun@example.com',
        age: 28,
        mobile: '9876543210',
        profileImage: null,
      );
}

Future<Widget> _wrapScreen({
  required Widget child,
  required ThemeData theme,
}) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  return ProviderScope(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      profileProvider.overrideWith(_FakeProfileNotifier.new),
    ],
    child: MaterialApp(
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: theme.brightness == Brightness.dark
          ? ThemeMode.dark
          : ThemeMode.light,
      home: child,
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ThemeModeNotifier', () {
    test('defaults to ThemeMode.light and persists updates', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      final container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(container.dispose);

      expect(container.read(themeModeProvider), ThemeMode.light);

      await container
          .read(themeModeProvider.notifier)
          .setThemeMode(ThemeMode.dark);
      expect(container.read(themeModeProvider), ThemeMode.dark);
      expect(prefs.getString('theme_mode'), 'dark');

      await container
          .read(themeModeProvider.notifier)
          .setThemeMode(ThemeMode.system);
      expect(container.read(themeModeProvider), ThemeMode.system);
      expect(prefs.getString('theme_mode'), 'system');
    });
  });

  group('AppPalette & Theme rendering', () {
    test('light and dark themes register AppPalette extensions', () {
      final lightPalette = AppTheme.lightTheme.extension<AppPalette>();
      final darkPalette = AppTheme.darkTheme.extension<AppPalette>();
      expect(lightPalette, isNotNull);
      expect(darkPalette, isNotNull);
      expect(lightPalette!.background, isNot(equals(darkPalette!.background)));
      expect(lightPalette.bullishText, isNot(equals(darkPalette.bullishText)));
    });

    for (final entry in {
      'light': AppTheme.lightTheme,
      'dark': AppTheme.darkTheme,
    }.entries) {
      testWidgets('MainScaffold renders in ${entry.key} theme',
          (tester) async {
        await tester.pumpWidget(
          await _wrapScreen(child: const MainScaffold(), theme: entry.value),
        );
        await tester.pumpAndSettle();
        expect(find.byType(MainScaffold), findsOneWidget);
      });

      testWidgets('HomeDashboardScreen renders in ${entry.key} theme',
          (tester) async {
        await tester.pumpWidget(
          await _wrapScreen(
              child: const HomeDashboardScreen(), theme: entry.value),
        );
        await tester.pumpAndSettle();
        expect(find.byType(HomeDashboardScreen), findsOneWidget);
      });

      testWidgets('InstrumentResearchScreen renders in ${entry.key} theme',
          (tester) async {
        await tester.pumpWidget(
          await _wrapScreen(
              child: const InstrumentResearchScreen(), theme: entry.value),
        );
        await tester.pumpAndSettle();
        expect(find.byType(InstrumentResearchScreen), findsOneWidget);
      });

      testWidgets('ProfileScreen renders in ${entry.key} theme',
          (tester) async {
        await tester.pumpWidget(
          await _wrapScreen(child: const ProfileScreen(), theme: entry.value),
        );
        await tester.pumpAndSettle();
        expect(find.byType(ProfileScreen), findsOneWidget);
      });

      testWidgets('AppDrawer Appearance expands, switches theme, and collapses',
          (tester) async {
        await tester.pumpWidget(
          await _wrapScreen(child: const AppDrawer(), theme: entry.value),
        );
        await tester.pumpAndSettle();
        expect(find.text('Appearance'), findsOneWidget);
        expect(find.text('Follow device appearance'), findsNothing);

        await tester.tap(find.text('Appearance'));
        await tester.pumpAndSettle();
        expect(find.text('Follow device appearance'), findsOneWidget);

        await tester.tap(find.text('Dark'));
        await tester.pumpAndSettle();
        expect(find.text('Follow device appearance'), findsNothing);
      });
    }
  });
}
