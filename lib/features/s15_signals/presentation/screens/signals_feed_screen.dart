import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_system_ui.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/theme_palette.dart';
import '../../../../core/widgets/app_drawer.dart';
import '../../../../core/widgets/bold_card.dart';
import '../../../../core/widgets/curved_header.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../s08_scanner/providers/scanner_provider.dart';
import '../../../s12_strategy_builder/providers/algo_provider.dart';

enum _FeedSource { scanners, algos }

/// S15 — Signals feed.
///
/// Per the backend flow, scanner and algo output lives in their run history:
///  • Scanners → `GET /scanners/{id}/runs` (matched instruments)
///  • Algos    → `GET /algos/{id}/runs`    (signal-only output)
/// Published RA calls (Equity / F&O / Commodities) are in the Research tab.
class SignalsFeedScreen extends ConsumerStatefulWidget {
  final bool showBackButton;

  const SignalsFeedScreen({super.key, this.showBackButton = false});

  @override
  ConsumerState<SignalsFeedScreen> createState() => _SignalsFeedScreenState();
}

class _SignalsFeedScreenState extends ConsumerState<SignalsFeedScreen> {
  _FeedSource _source = _FeedSource.scanners;
  String? _selectedId;

  static const int _maxRows = 100;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppSystemUi.styleFor(context),
      child: Scaffold(
        backgroundColor: palette.background,
        drawer: const AppDrawer(),
        body: Column(
          children: [
            CurvedHeader(
              title: 'Signals',
              subtitle: 'Scanner results & algo signals',
              onBack: widget.showBackButton
                  ? () => Navigator.maybePop(context)
                  : null,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: SizedBox(
                width: double.infinity,
                child: SegmentedButton<_FeedSource>(
                  segments: const [
                    ButtonSegment(
                      value: _FeedSource.scanners,
                      label: Text('Scanners'),
                    ),
                    ButtonSegment(
                      value: _FeedSource.algos,
                      label: Text('Algos'),
                    ),
                  ],
                  selected: {_source},
                  onSelectionChanged: (s) => setState(() {
                    _source = s.first;
                    _selectedId = null;
                  }),
                ),
              ),
            ),
            Expanded(
              child: _source == _FeedSource.scanners
                  ? _buildScanners(context)
                  : _buildAlgos(context),
            ),
          ],
        ),
      ),
    );
  }

  // ── Scanners ──────────────────────────────────────────────────────────────

  Widget _buildScanners(BuildContext context) {
    final async = ref.watch(scannerListProvider);
    return async.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => _error(
        context,
        '$e',
            () => ref.read(scannerListProvider.notifier).refresh(),
      ),
      data: (scanners) {
        if (scanners.isEmpty) {
          return _message(
              context, 'Create a scanner to see its results here.');
        }
        final activeId = scanners.any((s) => s.id == _selectedId)
            ? _selectedId!
            : scanners.first.id;
        final runs = ref.watch(scannerRunsListProvider(activeId));
        return Column(
          children: [
            _picker(
              context,
              label: 'Scanner',
              value: activeId,
              items: {for (final s in scanners) s.id: s.name},
            ),
            Expanded(
              child: runs.when(
                loading: () =>
                const Center(child: CircularProgressIndicator()),
                error: (e, _) => _error(
                  context,
                  '$e',
                      () => ref.invalidate(scannerRunsListProvider(activeId)),
                ),
                data: (list) {
                  if (list.isEmpty) {
                    return _message(context,
                        'No runs yet. Open the scanner and tap Run Now, or wait for the scheduled refresh.');
                  }
                  final run = list.first;
                  return _runView(
                    context,
                    heading: 'Matched: ${run.matchedCount}',
                    status: run.status,
                    createdAt: run.createdAt,
                    rows: run.results,
                    emptyText: 'The latest run matched no instruments.',
                    onRefresh: () async =>
                        ref.invalidate(scannerRunsListProvider(activeId)),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }

  // ── Algos ─────────────────────────────────────────────────────────────────

  Widget _buildAlgos(BuildContext context) {
    final async = ref.watch(algoListProvider);
    return async.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => _error(
        context,
        '$e',
            () => ref.read(algoListProvider.notifier).refresh(),
      ),
      data: (algos) {
        if (algos.isEmpty) {
          return _message(context, 'Create an algo to see its signals here.');
        }
        final activeId = algos.any((a) => a.id == _selectedId)
            ? _selectedId!
            : algos.first.id;
        final runs = ref.watch(algoRunsListProvider(activeId));
        return Column(
          children: [
            _picker(
              context,
              label: 'Algo',
              value: activeId,
              items: {for (final a in algos) a.id: a.name},
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
              child: Text(
                'Signal-only: algos do not place orders or create RA calls '
                    'until stop-loss and target rules are configured.',
                style: AppTypography.bodySmall.copyWith(
                  color: context.palette.textSecondary,
                ),
              ),
            ),
            Expanded(
              child: runs.when(
                loading: () =>
                const Center(child: CircularProgressIndicator()),
                error: (e, _) => _error(
                  context,
                  '$e',
                      () => ref.invalidate(algoRunsListProvider(activeId)),
                ),
                data: (list) {
                  if (list.isEmpty) {
                    return _message(context,
                        'No runs yet. Open the algo and tap Run Now, or activate it for scheduled runs.');
                  }
                  final run = list.first;
                  return _runView(
                    context,
                    heading: '${run.signalCount} Signals',
                    status: run.status,
                    createdAt: run.createdAt,
                    rows: run.signals,
                    emptyText: 'The latest run produced no signals.',
                    onRefresh: () async =>
                        ref.invalidate(algoRunsListProvider(activeId)),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }

  // ── Shared pieces ─────────────────────────────────────────────────────────

  Widget _picker(
      BuildContext context, {
        required String label,
        required String value,
        required Map<String, String> items,
      }) {
    final palette = context.palette;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: DropdownButtonFormField<String>(
        initialValue: value,
        decoration: InputDecoration(
          labelText: label,
          filled: true,
          fillColor: palette.elevatedSurface,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(color: palette.border),
          ),
        ),
        dropdownColor: palette.surface,
        items: [
          for (final e in items.entries)
            DropdownMenuItem(value: e.key, child: Text(e.value)),
        ],
        onChanged: (v) {
          if (v != null) setState(() => _selectedId = v);
        },
      ),
    );
  }

  Widget _runView(
      BuildContext context, {
        required String heading,
        required String status,
        required DateTime createdAt,
        required List<Map<String, dynamic>> rows,
        required String emptyText,
        required Future<void> Function() onRefresh,
      }) {
    final palette = context.palette;
    final df = DateFormat('dd MMM yyyy, HH:mm');
    final shown = rows.take(_maxRows).toList();

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          BoldCard(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      heading,
                      style: AppTypography.titleMedium.copyWith(
                        color: palette.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Latest run · ${df.format(createdAt.toLocal())}',
                      style: AppTypography.bodySmall.copyWith(
                        color: palette.textSecondary,
                      ),
                    ),
                  ],
                ),
                StatusBadge.runStatus(status),
              ],
            ),
          ),
          const SizedBox(height: 10),
          if (shown.isEmpty)
            BoldCard(
              child: Text(
                emptyText,
                style: AppTypography.bodySmall.copyWith(
                  color: palette.textSecondary,
                ),
              ),
            )
          else
            for (final row in shown)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: BoldCard(
                  child: Column(
                    children: [
                      for (final e in row.entries)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                e.key,
                                style: AppTypography.bodySmall.copyWith(
                                  color: palette.textSecondary,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Flexible(
                                child: Text(
                                  '${e.value}',
                                  textAlign: TextAlign.end,
                                  style: AppTypography.tabularFigures.copyWith(
                                    color: palette.textPrimary,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
          if (rows.length > _maxRows)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'Showing first $_maxRows of ${rows.length}. Open the detail screen for the full run.',
                style: AppTypography.bodySmall.copyWith(
                  color: palette.textSecondary,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _message(BuildContext context, String text) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: AppTypography.bodyMedium.copyWith(
            color: context.palette.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _error(BuildContext context, String text, VoidCallback onRetry) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              text,
              textAlign: TextAlign.center,
              style: AppTypography.bodyMedium.copyWith(
                color: context.palette.textSecondary,
              ),
            ),
            const SizedBox(height: 12),
            TextButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}