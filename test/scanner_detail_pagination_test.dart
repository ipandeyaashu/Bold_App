import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bold_trading_app/core/theme/app_theme.dart';
import 'package:bold_trading_app/features/s08_scanner/presentation/screens/scanner_detail_screen.dart';
import 'package:bold_trading_app/features/s08_scanner/providers/scanner_provider.dart';
import 'package:bold_trading_app/model/scanner/scanner_models.dart';

void main() {
  testWidgets('latest matches show ten at a time', (tester) async {
    final scanner = ScannerModel.fromJson({
      'id': 'scanner-1',
      'name': 'Equity scanner',
      'criteria': <String, dynamic>{},
      'is_active': true,
      'created_at': '2026-12-22T09:22:14Z',
      'updated_at': '2026-12-22T09:22:14Z',
    });
    final run = ScannerRunModel.fromJson({
      'id': 'run-1',
      'scanner_id': scanner.id,
      'status': 'completed',
      'matched_count': 25,
      'results': [
        for (var i = 0; i < 25; i++) {'symbol': 'SYMBOL_$i'}
      ],
      'quote_summary': <String, dynamic>{},
      'created_at': '2026-12-22T09:22:14Z',
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          scannerRunsListProvider(scanner.id)
              .overrideWith((ref) async => [run]),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: ScannerDetailScreen(scanner: scanner),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('SYMBOL_0'), findsOneWidget);
    expect(find.text('SYMBOL_9'), findsOneWidget);
    expect(find.text('SYMBOL_10'), findsNothing);
    expect(find.text('Showing 10 of 25'), findsOneWidget);

    await tester.ensureVisible(find.text('Show 10 more'));
    await tester.tap(find.text('Show 10 more'));
    await tester.pumpAndSettle();

    expect(find.text('SYMBOL_10'), findsOneWidget);
    expect(find.text('SYMBOL_19'), findsOneWidget);
    expect(find.text('SYMBOL_20'), findsNothing);

    await tester.ensureVisible(find.text('Show less'));
    await tester.tap(find.text('Show less'));
    await tester.pumpAndSettle();

    expect(find.text('SYMBOL_10'), findsNothing);
    expect(find.text('Showing 10 of 25'), findsOneWidget);

    await tester.ensureVisible(find.text('Show 10 more'));
    await tester.tap(find.text('Show 10 more'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Show 5 more'));
    await tester.tap(find.text('Show 5 more'));
    await tester.pumpAndSettle();

    expect(find.text('SYMBOL_24'), findsOneWidget);
    expect(find.text('Showing 25 of 25'), findsOneWidget);
    expect(find.text('Show 5 more'), findsNothing);
  });
}
