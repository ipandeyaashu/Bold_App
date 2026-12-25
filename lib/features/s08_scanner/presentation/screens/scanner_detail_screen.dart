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

/// Scanner detail: matches and insights from `GET /scanners/{id}/runs`.
class ScannerDetailScreen extends ConsumerWidget {
  final ScannerModel scanner;
  const ScannerDetailScreen({super.key, required this.scanner});

  /// "RA Auto Scanner - EQUITY" -> "Equity". Other names are left as they are.
  String get _title {
    const prefix = 'RA Auto Scanner - ';
    if (!scanner.name.startsWith(prefix)) return scanner.name;
    return scanner.criteria.segment?.label ??
        scanner.name.substring(prefix.length);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final runs = ref.watch(scannerRunsListProvider(scanner.id));
    Future<void> refresh() async =>
        ref.refresh(scannerRunsListProvider(scanner.id).future);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppSystemUi.styleFor(context),
      child: Scaffold(
        backgroundColor: p.background,
        body: Column(children: [
          CurvedHeader(
            title: _title,
            subtitle: 'Scanner details',
            showBell: false,
            onBack: () => Navigator.maybePop(context),
          ),
          Expanded(
            child: runs.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, __) => RefreshIndicator(
                onRefresh: refresh,
                child: const _Note(
                    'Could not load results. Pull down to try again.'),
              ),
              data: (list) => list.isEmpty
                  ? RefreshIndicator(
                onRefresh: refresh,
                child: const _Note(
                    'This scanner has not produced a scan yet.'),
              )
                  : _Body(scanner: scanner, runs: list, onRefresh: refresh),
            ),
          ),
        ]),
      ),
    );
  }
}

/// A match plus its exchange, which is shown only when the API sends one.
class _Match {
  final ResultRow row;
  final String? exchange;
  const _Match(this.row, this.exchange);

  factory _Match.from(Map<String, dynamic> m) => _Match(
    ResultRow.from(m),
    (m['exchange'] ?? m['exch_seg'])?.toString(),
  );
}

enum _Filter {
  all('All'),
  gainers('Gainers'),
  losers('Losers');

  final String label;
  const _Filter(this.label);

  bool accepts(double? change) => switch (this) {
    _Filter.all => true,
    _Filter.gainers => (change ?? 0) > 0,
    _Filter.losers => (change ?? 0) < 0,
  };
}

class _Body extends StatefulWidget {
  final ScannerModel scanner;
  final List<ScannerRunModel> runs;
  final Future<void> Function() onRefresh;
  const _Body(
      {required this.scanner, required this.runs, required this.onRefresh});

  @override
  State<_Body> createState() => _BodyState();
}

class _BodyState extends State<_Body> {
  final _search = TextEditingController();
  _Filter _filter = _Filter.all;
  bool _allHistory = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  String _scanTime(DateTime utc) {
    final t = utc.toLocal();
    final day = DateUtils.isSameDay(t, DateTime.now())
        ? 'today'
        : DateFormat('dd MMM').format(t);
    return '$day, ${DateFormat('HH:mm').format(t)}';
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final latest = widget.runs.first;
    final matches = latest.results.map(_Match.from).toList();
    final active = widget.scanner.isActive;

    return DefaultTabController(
      length: 2,
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
          child: Row(children: [
            Expanded(
              child: Text(
                '${latest.matchedCount} '
                    '${latest.matchedCount == 1 ? 'match' : 'matches'}'
                    ' · scanned ${_scanTime(latest.createdAt)}',
                style: AppTypography.bodySmall.copyWith(color: p.textSecondary),
              ),
            ),
            const SizedBox(width: 8),
            active
                ? Pill('Live', p.bullishText, icon: Icons.circle)
                : Pill('Paused', p.warningText),
          ]),
        ),
        TabBar(
          labelColor: p.textPrimary,
          unselectedLabelColor: p.textSecondary,
          indicatorColor: p.bullish,
          dividerColor: p.divider,
          labelStyle: AppTypography.titleMedium,
          unselectedLabelStyle: AppTypography.titleMedium,
          tabs: const [Tab(text: 'Matches'), Tab(text: 'Insights')],
        ),
        Expanded(
          child: TabBarView(children: [
            RefreshIndicator(
                onRefresh: widget.onRefresh, child: _matchesTab(matches)),
            RefreshIndicator(
                onRefresh: widget.onRefresh, child: _insightsTab(matches)),
          ]),
        ),
      ]),
    );
  }

  Widget _matchesTab(List<_Match> matches) {
    final p = context.palette;
    final query = _search.text.trim().toLowerCase();
    final shown = [
      for (final m in matches)
        if (_filter.accepts(m.row.change) &&
            m.row.title.toLowerCase().contains(query))
          m,
    ];
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: p.border),
    );

    // Rows are built only as they scroll into view.
    return ListView.builder(
      key: const PageStorageKey('matches'),
      physics: const AlwaysScrollableScrollPhysics(),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      itemCount: shown.isEmpty ? 2 : shown.length + 1,
      itemBuilder: (_, i) {
        if (i == 0) {
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            TextField(
              controller: _search,
              onChanged: (_) => setState(() {}),
              style: AppTypography.bodyMedium.copyWith(color: p.textPrimary),
              decoration: InputDecoration(
                isDense: true,
                filled: true,
                fillColor: p.surface,
                hintText: 'Search symbol',
                hintStyle:
                AppTypography.bodyMedium.copyWith(color: p.textSecondary),
                prefixIcon:
                Icon(Icons.search_rounded, color: p.textSecondary),
                suffixIcon: _search.text.isEmpty
                    ? null
                    : IconButton(
                  tooltip: 'Clear search',
                  icon: Icon(Icons.close_rounded, color: p.textSecondary),
                  onPressed: () => setState(_search.clear),
                ),
                enabledBorder: border,
                focusedBorder: border.copyWith(
                    borderSide: BorderSide(color: p.bullish, width: 1.5)),
              ),
            ),
            const SizedBox(height: 8),
            Wrap(spacing: 8, children: [
              for (final f in _Filter.values)
                ChoiceChip(
                  label: Text(f.label),
                  selected: _filter == f,
                  showCheckmark: false,
                  backgroundColor: p.surface,
                  selectedColor: p.bullish.withValues(alpha: .15),
                  side: BorderSide(color: p.border),
                  labelStyle: AppTypography.labelSmall.copyWith(
                      color: _filter == f ? p.bullishText : p.textPrimary),
                  onSelected: (_) => setState(() => _filter = f),
                ),
            ]),
            const SizedBox(height: 4),
          ]);
        }
        if (shown.isEmpty) {
          return Padding(
            padding: const EdgeInsets.only(top: 32),
            child: Text(
              matches.isEmpty
                  ? 'No matches in the latest scan.'
                  : 'No matches for this search or filter.',
              textAlign: TextAlign.center,
              style: AppTypography.bodySmall.copyWith(color: p.textSecondary),
            ),
          );
        }
        return _MatchRow(shown[i - 1]);
      },
    );
  }

  Widget _insightsTab(List<_Match> matches) {
    final p = context.palette;
    final runs = widget.runs;
    final oldestFirst = [...runs]
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    final countChanged = runs.map((r) => r.matchedCount).toSet().length > 1;
    final movers = (matches.where((m) => m.row.change != null).toList()
      ..sort(
              (a, b) => b.row.change!.abs().compareTo(a.row.change!.abs())))
        .take(5)
        .toList();
    final df = DateFormat('dd MMM, HH:mm');
    final history = _allHistory ? runs : runs.take(3).toList();
    final description = widget.scanner.description ?? '';

    return ListView(
      key: const PageStorageKey('insights'),
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      children: [
        if (movers.isNotEmpty)
          InsightCard(
            title: 'Biggest movers',
            subtitle: 'Price change in the latest scan',
            child: Column(children: [for (final m in movers) _MatchRow(m)]),
          ),
        if (countChanged)
          InsightCard(
            title: 'Matches over time',
            child: TrendChart(
              values: [for (final r in oldestFirst) r.matchedCount.toDouble()],
              color: p.bullish,
              leftLabel: df.format(oldestFirst.first.createdAt.toLocal()),
              rightLabel: df.format(oldestFirst.last.createdAt.toLocal()),
            ),
          ),
        InsightCard(
          title: 'Recent scans',
          child: Column(children: [
            RunHistory(
              [for (final r in history) (r.createdAt, r.matchedCount, r.status)],
              countLabel: 'matches',
            ),
            if (runs.length > 3)
              TextButton(
                onPressed: () => setState(() => _allHistory = !_allHistory),
                style: TextButton.styleFrom(foregroundColor: p.textPrimary),
                child: Text(_allHistory ? 'Show fewer' : 'Show more scans'),
              ),
          ]),
        ),
        InsightCard(
          title: 'What this scanner looks for',
          subtitle: description.isEmpty ? null : description,
          child: FilterChips(scannerFilters(widget.scanner.criteria)),
        ),
      ],
    );
  }
}

class _MatchRow extends StatelessWidget {
  final _Match m;
  const _MatchRow(this.m);

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final r = m.row;
    final num = NumberFormat('#,##0.##');
    final change = r.change;
    final sub = [
      if (r.volume != null) 'Vol ${NumberFormat.compact().format(r.volume)}',
      if (r.qty != null) 'Qty ${r.qty}',
    ].join(' · ');

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 9),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: p.divider)),
      ),
      child: Row(children: [
        if (r.action != null) ...[
          Pill(r.action!, r.action == 'SELL' ? p.bearishText : p.bullishText),
          const SizedBox(width: 10),
        ],
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Flexible(
                child: Text(r.title,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodyMedium.copyWith(
                        color: p.textPrimary, fontWeight: FontWeight.w700)),
              ),
              if ((m.exchange ?? '').isNotEmpty) ...[
                const SizedBox(width: 6),
                Text(m.exchange!,
                    style: AppTypography.labelSmall
                        .copyWith(color: p.textSecondary)),
              ],
            ]),
            if (sub.isNotEmpty)
              Text(sub,
                  style: AppTypography.labelSmall
                      .copyWith(color: p.textSecondary)),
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