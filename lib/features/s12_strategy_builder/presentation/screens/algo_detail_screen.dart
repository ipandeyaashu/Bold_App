import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_system_ui.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/theme_palette.dart';
import '../../../../core/widgets/curved_header.dart';
import '../../../../core/widgets/insight_widgets.dart';
import '../../../../model/algo/algo_models.dart';
import '../../providers/algo_provider.dart';
import 'strategy_builder_screen.dart' show scannerNameFor;

/// Algo detail: setup, charts and signals from `GET /algos/{id}/runs`.
class AlgoDetailScreen extends ConsumerWidget {
  final AlgoModel algo;
  const AlgoDetailScreen({super.key, required this.algo});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final runs = ref.watch(algoRunsListProvider(algo.id));
    final buy = algo.config.direction == AlgoDirection.buy;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppSystemUi.styleFor(context),
      child: Scaffold(
        backgroundColor: p.background,
        body: Column(children: [
          CurvedHeader(
            title: algo.name,
            subtitle: 'Algo details',
            showBell: false,
            onBack: () => Navigator.maybePop(context),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async =>
                  ref.refresh(algoRunsListProvider(algo.id).future),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                children: [
                  InsightCard(
                    title: 'Overview',
                    subtitle: algo.description,
                    child: Column(children: [
                      Row(children: [
                        StatTile('Signals now',
                            '${runs.value?.firstOrNull?.signalCount ?? '–'}'),
                        StatTile('Direction', buy ? 'BUY' : 'SELL',
                            color: buy ? p.bullishText : p.bearishText),
                        StatTile('Quantity', '${algo.config.quantity}'),
                      ]),
                      const SizedBox(height: 14),
                      FilterChips([
                        'Scanner: ${scannerNameFor(ref, algo.scannerId)}',
                        algo.isActive ? 'Live' : 'Paused',
                        'Signals only, no orders placed',
                      ]),
                    ]),
                  ),
                  runs.when(
                    loading: () => const Padding(
                        padding: EdgeInsets.all(40),
                        child: Center(child: CircularProgressIndicator())),
                    error: (_, __) => InsightCard(
                        title: 'Signals',
                        child: Text('Could not load signals. Pull down to retry.',
                            style: AppTypography.bodySmall
                                .copyWith(color: p.textSecondary))),
                    data: (list) => _Signals(list, algo),
                  ),
                ],
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

class _Signals extends StatelessWidget {
  final List<AlgoRunModel> runs;
  final AlgoModel algo;
  const _Signals(this.runs, this.algo);

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    if (runs.isEmpty) {
      return InsightCard(
          title: 'Signals',
          child: Text('This algo has not produced signals yet.',
              style: AppTypography.bodySmall.copyWith(color: p.textSecondary)));
    }
    final latest = runs.first;
    final df = DateFormat('dd MMM');
    final oldestFirst = [...runs]..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    final rows = latest.signals.map(ResultRow.from).toList();
    final sell = rows.where((r) => (r.action ?? algo.config.direction.label) == 'SELL').length;
    return Column(children: [
      if (oldestFirst.length > 1)
        InsightCard(
          title: 'Signals over time',
          subtitle: 'How many signals each run produced',
          child: TrendChart(
            values: [for (final r in oldestFirst) r.signalCount.toDouble()],
            color: p.bullish,
            leftLabel: df.format(oldestFirst.first.createdAt.toLocal()),
            rightLabel: df.format(oldestFirst.last.createdAt.toLocal()),
          ),
        ),
      if (rows.isNotEmpty)
        InsightCard(
          title: 'Buy vs sell',
          subtitle: 'Latest run',
          child: SplitBar(rows.length - sell, sell),
        ),
      if (rows.isNotEmpty)
        InsightCard(
          title: 'Latest signals (${latest.signalCount})',
          child: Column(children: [
            for (final r in rows.take(20))
              ResultTile(ResultRow(r.title, r.price, r.change, r.volume,
                  r.action ?? algo.config.direction.label, r.qty ?? algo.config.quantity)),
            if (rows.length > 20)
              Text('Showing 20 of ${rows.length}',
                  style: AppTypography.labelSmall.copyWith(color: p.textSecondary)),
          ]),
        ),
      InsightCard(
        title: 'Run history',
        child: RunHistory(
          [for (final r in runs) (r.createdAt, r.signalCount, r.status)],
          countLabel: 'signals',
        ),
      ),
    ]);
  }
}