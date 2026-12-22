import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:bold_trading_app/core/theme/app_theme.dart';
import 'package:bold_trading_app/core/widgets/insight_widgets.dart';

void main() {
  testWidgets('quote received timestamp uses the device local time',
      (tester) async {
    const timestamp = '2026-12-22T09:22:14.982333+00:00';

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const Scaffold(
          body: KeyValueList({'quote_received_at': timestamp}),
        ),
      ),
    );

    final localTime =
        DateFormat('dd MMM, HH:mm').format(DateTime.parse(timestamp).toLocal());
    expect(find.text('Quote Received At'), findsOneWidget);
    expect(find.text(localTime), findsOneWidget);
    expect(find.text(timestamp), findsNothing);
  });
}
