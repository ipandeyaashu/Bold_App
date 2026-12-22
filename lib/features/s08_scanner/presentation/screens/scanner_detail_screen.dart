import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_system_ui.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/theme_palette.dart';
import '../../../../core/widgets/curved_header.dart';
import '../../../../core/widgets/insight_widgets.dart';
import '../../../../model/scanner/scanner_models.dart';
import '../../providers/scanner_provider.dart';
import 'scanner_screen.dart' show scannerFilters;

/// Scanner detail: filters, charts and results from `GET /scanners/{id}/runs`.
class ScannerDetailScreen extends ConsumerWidget {
  final ScannerModel scanner;
  const ScannerDetailScreen({super.key, required this.scanner});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final runs = ref.watch(scannerRunsListProvider(scanner.id));
    final df = DateFormat('dd MMM, HH:mm');
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppSystemUi.styleFor(context),
      child: Scaffold(
        backgroundColor: p.background,
        body: Column(children: [
          CurvedHeader(
            title: scanner.name,
            subtitle: 'Scanner details',
            showBell: false,
            onBack: () => Navigator.maybePop(context),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async =>
                  ref.refresh(scannerRunsListProvider(scanner.id).future),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                children: [
                  InsightCard(
                    title: 'Overview',
                    subtitle: scanner.description,
                    child: Column(children: [
                      Row(children: [
                        StatTile('Matches now',
                            '${runs.value?.firstOrNull?.matchedCount ?? '–'}'),
                        StatTile('Scans', '${runs.value?.length ?? '–'}'),
                        StatTile('Status', scanner.isActive ? 'Live' : 'Paused',
                            color: scanner.isActive ? p.bullishText : p.warningText),
                      ]),
                      const SizedBox(height: 12),
                      Text('Last updated ${df.format(scanner.updatedAt.toLocal())}',
                          style: AppTypography.labelSmall
                              .copyWith(color: p.textSecondary)),
                    ]),
                  ),
                  runs.when(
                    loading: () => const Padding(
                        padding: EdgeInsets.all(40),
                        child: Center(child: CircularProgressIndicator())),
                    error: (_, __) => InsightCard(
                        title: 'Scan results',
                        child: Text('Could not load results. Pull down to retry.',
                            style: AppTypography.bodySmall
                                .copyWith(color: p.textSecondary))),
                    data: (list) => _Results(list),
                  ),
                  InsightCard(
                    title: 'What this scanner looks for',
                    child: FilterChips(scannerFilters(scanner.criteria)),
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

class _Results extends StatefulWidget {
  final List<ScannerRunModel> runs;
  const _Results(this.runs);

  @override
  State<_Results> createState() => _ResultsState();
}

class _ResultsState extends State<_Results> {
  static const _pageSize = 10;
  int _visibleCount = _pageSize;

  @override
  void didUpdateWidget(covariant _Results oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldLatestId = oldWidget.runs.isEmpty ? null : oldWidget.runs.first.id;
    final newLatestId = widget.runs.isEmpty ? null : widget.runs.first.id;
    if (oldLatestId != newLatestId) _visibleCount = _pageSize;
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final runs = widget.runs;
    if (runs.isEmpty) {
      return InsightCard(
          title: 'Scan results',
          child: Text('This scanner has not produced a scan yet.',
              style: AppTypography.bodySmall.copyWith(color: p.textSecondary)));
    }
    final latest = runs.first;
    final df = DateFormat('dd MMM');
    final oldestFirst = [...runs]..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    final rows = latest.results.map(ResultRow.from).toList();
    final movers = (rows.where((r) => r.change != null).toList()
      ..sort((a, b) => b.change!.abs().compareTo(a.change!.abs())))
        .take(8)
        .map((r) => MapEntry(r.title, r.change!))
        .toList();
    final shownCount =
        rows.length < _visibleCount ? rows.length : _visibleCount;
    final remainingCount = rows.length - shownCount;
    final nextPageCount =
        remainingCount < _pageSize ? remainingCount : _pageSize;
    return Column(children: [
      if (oldestFirst.length > 1)
        InsightCard(
          title: 'Matches over time',
          subtitle: 'How many instruments passed each scan',
          child: TrendChart(
            values: [for (final r in oldestFirst) r.matchedCount.toDouble()],
            color: p.bullish,
            leftLabel: df.format(oldestFirst.first.createdAt.toLocal()),
            rightLabel: df.format(oldestFirst.last.createdAt.toLocal()),
          ),
        ),
      if (movers.isNotEmpty)
        InsightCard(
          title: 'Biggest movers',
          subtitle: 'Price change in the latest scan',
          child: MoverBars(movers),
        ),
      if (rows.isNotEmpty)
        InsightCard(
          title: 'Latest matches (${latest.matchedCount})',
          child: Column(children: [
            for (final r in rows.take(shownCount)) ResultTile(r),
            if (rows.length > _pageSize) ...[
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  'Showing $shownCount of ${rows.length}',
                  style:
                      AppTypography.labelSmall.copyWith(color: p.textSecondary),
                ),
              ),
              if (_visibleCount > _pageSize)
                TextButton.icon(
                  onPressed: () => setState(() => _visibleCount = _pageSize),
                  icon: const Icon(Icons.expand_less_rounded),
                  label: const Text('Show less'),
                  style: TextButton.styleFrom(foregroundColor: p.textPrimary),
                ),
              if (remainingCount > 0)
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => setState(() {
                      _visibleCount += nextPageCount;
                    }),
                    icon: const Icon(Icons.expand_more_rounded),
                    label: Text('Show $nextPageCount more'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: p.textPrimary,
                      side: BorderSide(color: p.border),
                      shape: const StadiumBorder(),
                    ),
                  ),
                ),
            ],
          ]),
        ),
      if (latest.quoteSummary.isNotEmpty)
        InsightCard(title: 'Market snapshot', child: KeyValueList(latest.quoteSummary)),
      InsightCard(
        title: 'Scan history',
        child: RunHistory(
          [for (final r in runs) (r.createdAt, r.matchedCount, r.status)],
          countLabel: 'matches',
        ),
      ),
    ]);
  }
}
