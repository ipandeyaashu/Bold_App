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

/// Algo detail: signals and run history from `GET /algos/{id}/runs`.
class AlgoDetailScreen extends ConsumerWidget {
  final AlgoModel algo;
  const AlgoDetailScreen({super.key, required this.algo});

  bool get _auto => algo.name.startsWith('RA Auto Algo - ');

  /// "RA Auto Algo - EQUITY" -> "Equity". Other names are left as they are.
  String get _title {
    if (!_auto) return algo.name;
    return switch (algo.name.split(' - ').last) {
      'EQUITY' => 'Equity',
      'FO' => 'F&O',
      'COMMODITY' => 'Commodity',
      _ => algo.name,
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final runs = ref.watch(algoRunsListProvider(algo.id));
    Future<void> refresh() async =>
        ref.refresh(algoRunsListProvider(algo.id).future);
    final buy = algo.config.direction == AlgoDirection.buy;
    final muted = AppTypography.bodySmall.copyWith(color: p.textSecondary);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppSystemUi.styleFor(context),
      child: Scaffold(
        backgroundColor: p.background,
        body: Column(children: [
          CurvedHeader(
            title: _title,
            subtitle: 'Algo details',
            showBell: false,
            onBack: () => Navigator.maybePop(context),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
            child: Row(children: [
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${buy ? 'Buy' : 'Sell'} signals, '
                            'quantity ${algo.config.quantity}',
                        style: AppTypography.bodyMedium.copyWith(
                            color: p.textPrimary, fontWeight: FontWeight.w700),
                      ),
                      Text('Signals only, no orders placed', style: muted),
                      // Auto algos use the scanner of the same market.
                      if (!_auto)
                        Text('Scanner: ${scannerNameFor(ref, algo.scannerId)}',
                            style: muted),
                    ]),
              ),
              const SizedBox(width: 8),
              algo.isActive
                  ? Pill('Live', p.bullishText, icon: Icons.circle)
                  : Pill('Paused', p.warningText),
            ]),
          ),
          Expanded(
            child: runs.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, __) => RefreshIndicator(
                onRefresh: refresh,
                child: const _Note(
                    'Could not load signals. Pull down to try again.'),
              ),
              data: (list) => list.isEmpty
                  ? RefreshIndicator(
                onRefresh: refresh,
                child: const _Note('This algo has not run yet.'),
              )
                  : _Body(algo: algo, runs: list, onRefresh: refresh),
            ),
          ),
        ]),
      ),
    );
  }
}

class _Body extends StatefulWidget {
  final AlgoModel algo;
  final List<AlgoRunModel> runs;
  final Future<void> Function() onRefresh;
  const _Body(
      {required this.algo, required this.runs, required this.onRefresh});

  @override
  State<_Body> createState() => _BodyState();
}

class _BodyState extends State<_Body> {
  bool _onlyWithSignals = false;
  final _time = DateFormat('dd MMM, HH:mm');

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return DefaultTabController(
      length: 2,
      child: Column(children: [
        TabBar(
          labelColor: p.textPrimary,
          unselectedLabelColor: p.textSecondary,
          indicatorColor: p.bullish,
          dividerColor: p.divider,
          labelStyle: AppTypography.titleMedium,
          unselectedLabelStyle: AppTypography.titleMedium,
          tabs: const [Tab(text: 'Signals'), Tab(text: 'History')],
        ),
        Expanded(
          child: TabBarView(children: [
            RefreshIndicator(
                onRefresh: widget.onRefresh, child: _signalsTab()),
            RefreshIndicator(
                onRefresh: widget.onRefresh, child: _historyTab()),
          ]),
        ),
      ]),
    );
  }

  /// Latest run's signals. If it has none, the most recent earlier signals,
  /// clearly dated so they are not mistaken for current ones.
  Widget _signalsTab() {
    final p = context.palette;
    final latest = widget.runs.first;
    final source = latest.signals.isNotEmpty
        ? latest
        : widget.runs.where((r) => r.signals.isNotEmpty).firstOrNull;
    final older = source != null && source.id != latest.id;
    final rows = source?.signals ?? const <Map<String, dynamic>>[];
    final muted = AppTypography.bodySmall.copyWith(color: p.textSecondary);

    return ListView.builder(
      key: const PageStorageKey('signals'),
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      itemCount: rows.length + 1,
      itemBuilder: (_, i) {
        if (i > 0) return _signalRow(rows[i - 1]);
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(
            '${latest.signalCount} '
                '${latest.signalCount == 1 ? 'signal' : 'signals'}'
                ' in the latest run',
            style: AppTypography.titleMedium.copyWith(color: p.textPrimary),
          ),
          const SizedBox(height: 2),
          Text(_time.format(latest.createdAt.toLocal()), style: muted),
          if (older) ...[
            const SizedBox(height: 20),
            Text(
              'Earlier signals from ${_time.format(source.createdAt.toLocal())}',
              style: AppTypography.bodyMedium.copyWith(
                  color: p.warningText, fontWeight: FontWeight.w700),
            ),
          ],
          const SizedBox(height: 8),
        ]);
      },
    );
  }

  Widget _signalRow(Map<String, dynamic> raw) {
    final p = context.palette;
    final r = ResultRow.from(raw);
    final action = r.action ?? widget.algo.config.direction.label;
    final exchange = (raw['exchange'] ?? raw['exch_seg'])?.toString() ?? '';
    final num = NumberFormat('#,##0.##');
    final change = r.change;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: p.divider)),
      ),
      child: Row(children: [
        Pill(action, action == 'SELL' ? p.bearishText : p.bullishText),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(r.title,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.bodyMedium.copyWith(
                    color: p.textPrimary, fontWeight: FontWeight.w700)),
            Text(
              [
                if (exchange.isNotEmpty) exchange,
                'Qty ${r.qty ?? widget.algo.config.quantity}',
              ].join(' · '),
              style: AppTypography.labelSmall.copyWith(color: p.textSecondary),
            ),
          ]),
        ),
        const SizedBox(width: 8),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          if (r.price != null)
            Text('₹${num.format(r.price)}',
                style:
                AppTypography.bodyMedium.copyWith(color: p.textPrimary)),
          if (change != null)
            Text('${change > 0 ? '+' : ''}${num.format(change)}%',
                style: AppTypography.labelSmall.copyWith(
                    color: change < 0 ? p.bearishText : p.bullishText,
                    fontWeight: FontWeight.w700)),
        ]),
      ]),
    );
  }

  Widget _historyTab() {
    final p = context.palette;
    final shown = _onlyWithSignals
        ? widget.runs.where((r) => r.signalCount > 0).toList()
        : widget.runs;

    return ListView.builder(
      key: const PageStorageKey('history'),
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      itemCount: shown.isEmpty ? 2 : shown.length + 1,
      itemBuilder: (_, i) {
        if (i == 0) {
          return Wrap(spacing: 8, children: [
            for (final only in const [false, true])
              ChoiceChip(
                label: Text(only ? 'With signals' : 'All runs'),
                selected: _onlyWithSignals == only,
                showCheckmark: false,
                backgroundColor: p.surface,
                selectedColor: p.bullish.withValues(alpha: .15),
                side: BorderSide(color: p.border),
                labelStyle: AppTypography.labelSmall.copyWith(
                    color: _onlyWithSignals == only
                        ? p.bullishText
                        : p.textPrimary),
                onSelected: (_) => setState(() => _onlyWithSignals = only),
              ),
          ]);
        }
        if (shown.isEmpty) {
          return Padding(
            padding: const EdgeInsets.only(top: 32),
            child: Text('No run has produced signals.',
                textAlign: TextAlign.center,
                style:
                AppTypography.bodySmall.copyWith(color: p.textSecondary)),
          );
        }
        final run = shown[i - 1];
        final status = runStatus(run.status);
        final has = run.signalCount > 0;
        return Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: p.divider)),
          ),
          child: Row(children: [
            Expanded(
              child: Text(_time.format(run.createdAt.toLocal()),
                  style:
                  AppTypography.bodySmall.copyWith(color: p.textPrimary)),
            ),
            // Only unusual statuses need a badge.
            if (status != 'Completed') ...[
              Pill(status, runStatusColor(context, run.status)),
              const SizedBox(width: 10),
            ],
            Text(
              '${run.signalCount} ${run.signalCount == 1 ? 'signal' : 'signals'}',
              style: AppTypography.bodySmall.copyWith(
                  color: has ? p.bullishText : p.textSecondary,
                  fontWeight: has ? FontWeight.w700 : FontWeight.w400),
            ),
          ]),
        );
      },
    );
  }
}

/// Scrollable message, so pull-to-refresh still works.
class _Note extends StatelessWidget {
  final String text;
  const _Note(this.text);

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(40),
      children: [
        Text(text,
            textAlign: TextAlign.center,
            style: AppTypography.bodyMedium.copyWith(color: p.textSecondary)),
      ],
    );
  }
}