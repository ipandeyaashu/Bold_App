import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_system_ui.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/theme_palette.dart';
import '../../../../core/widgets/app_drawer.dart';
import '../../../../core/widgets/curved_header.dart';
import '../../../../core/widgets/insight_widgets.dart';
import '../../../../model/scanner/scanner_models.dart';
import '../../providers/scanner_provider.dart';
import 'scanner_detail_screen.dart';

/// Readable summary of a scanner's filters.
List<String> scannerFilters(ScannerCriteria c) {
  final nf = NumberFormat('#,##0.##');
  return [
    if (c.segment != null) c.segment!.label,
    if (c.exchange != null && c.exchange!.isNotEmpty) c.exchange!,
    if (c.instrumentTypes != null && c.instrumentTypes!.isNotEmpty)
      c.instrumentTypes!.join(', '),
    if (c.symbolContains != null && c.symbolContains!.isNotEmpty)
      'Name contains "${c.symbolContains}"',
    if (c.underlyingSymbol != null && c.underlyingSymbol!.isNotEmpty)
      'Underlying ${c.underlyingSymbol}',
    if (c.optionType != null) c.optionType!.label,
    if (c.minPrice != null && c.maxPrice != null)
      'Price ₹${nf.format(c.minPrice)} – ₹${nf.format(c.maxPrice)}'
    else if (c.minPrice != null)
      'Price above ₹${nf.format(c.minPrice)}'
    else if (c.maxPrice != null)
        'Price below ₹${nf.format(c.maxPrice)}',
    if (c.minChangePercent != null) 'Change ≥ ${nf.format(c.minChangePercent)}%',
    if (c.maxChangePercent != null) 'Change ≤ ${nf.format(c.maxChangePercent)}%',
    if (c.minVolume != null) 'Volume ≥ ${NumberFormat.compact().format(c.minVolume)}',
    if (c.activeOnly) 'Active instruments only',
  ];
}

/// Scanners tab: read-only list from `GET /scanners`.
class ScannerScreen extends ConsumerWidget {
  final bool showBackButton;
  const ScannerScreen({super.key, this.showBackButton = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final scanners = ref.watch(scannerListProvider);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppSystemUi.styleFor(context),
      child: Scaffold(
        backgroundColor: p.background,
        drawer: const AppDrawer(),
        body: Column(children: [
          CurvedHeader(
            title: 'Scanners',
            subtitle: 'Ready-made market filters',
            onBack: showBackButton ? () => Navigator.maybePop(context) : null,
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () {
                // Reload match counts too, not only the scanner list.
                ref.invalidate(scannerRunsListProvider);
                return ref.read(scannerListProvider.notifier).refresh();
              },
              child: scanners.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => const _Message(
                  icon: Icons.cloud_off_rounded,
                  text: 'Could not load scanners.\nPull down to try again.',
                ),
                data: (list) => list.isEmpty
                    ? const _Message(
                    icon: Icons.radar_rounded,
                    text: 'No scanners are available yet.')
                    : ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                  itemCount: list.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (_, i) => _ScannerCard(list[i]),
                ),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

/// "RA Auto Scanner - EQUITY" -> "Equity". Other names are left as they are.
String _title(ScannerModel s) {
  const prefix = 'RA Auto Scanner - ';
  if (!s.name.startsWith(prefix)) return s.name;
  return s.criteria.segment?.label ?? s.name.substring(prefix.length);
}

/// Plain-language instrument types, e.g. FUTIDX -> "Index futures".
String _universe(ScannerCriteria c) {
  const names = {
    'EQ': 'Cash shares',
    'FUTIDX': 'Index futures',
    'FUTSTK': 'Stock futures',
    'FUTCOM': 'Commodity futures',
  };
  final types = c.instrumentTypes ?? const <String>[];
  if (types.isNotEmpty) return types.map((t) => names[t] ?? t).join(', ');
  return c.segment?.label ?? 'All instruments';
}

IconData _segmentIcon(ScannerSegment? segment) => switch (segment) {
  ScannerSegment.equity => Icons.show_chart_rounded,
  ScannerSegment.fo => Icons.candlestick_chart_rounded,
  ScannerSegment.commodity => Icons.oil_barrel_rounded,
  null => Icons.radar_rounded,
};

String _scanTime(DateTime utc) {
  final t = utc.toLocal();
  final day = DateUtils.isSameDay(t, DateTime.now())
      ? 'today'
      : DateFormat('dd MMM').format(t);
  return 'Scanned $day, ${DateFormat('HH:mm').format(t)}';
}

class _ScannerCard extends ConsumerWidget {
  final ScannerModel s;
  const _ScannerCard(this.s);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final runs = ref.watch(scannerRunsListProvider(s.id));
    final latest = runs.value?.firstOrNull;
    // Only filters that set this scanner apart; segment and type are shown above.
    final extraFilters = scannerFilters(s.criteria.copyWith(
      clearSegment: true,
      instrumentTypes: const [],
      activeOnly: false,
    ));
    final muted = AppTypography.bodySmall.copyWith(color: p.textSecondary);
    final radius = BorderRadius.circular(16);

    return Material(
      color: p.surface,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(color: p.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.push(
            context,
            MaterialPageRoute<void>(
                builder: (_) => ScannerDetailScreen(scanner: s))),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: p.bullish.withValues(alpha: .10),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(_segmentIcon(s.criteria.segment),
                    size: 22, color: p.bullishText),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_title(s),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.titleMedium
                              .copyWith(color: p.textPrimary)),
                      const SizedBox(height: 2),
                      Text(_universe(s.criteria), style: muted),
                    ]),
              ),
              const SizedBox(width: 8),
              s.isActive
                  ? Pill('Live', p.bullishText, icon: Icons.circle)
                  : Pill('Paused', p.warningText),
            ]),
            if (extraFilters.isNotEmpty) ...[
              const SizedBox(height: 12),
              FilterChips(extraFilters, max: 3),
            ],
            const SizedBox(height: 14),
            Divider(height: 1, thickness: 1, color: p.divider),
            const SizedBox(height: 12),
            Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
              Text(
                latest == null ? '–' : '${latest.matchedCount}',
                style: AppTypography.displayLarge.copyWith(
                  color: p.textPrimary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(latest?.matchedCount == 1 ? 'match' : 'matches',
                          style: AppTypography.bodyMedium
                              .copyWith(color: p.textPrimary)),
                      Text(
                          latest != null
                              ? _scanTime(latest.createdAt)
                              : runs.isLoading
                              ? 'Loading latest scan'
                              : runs.hasError
                              ? 'Could not load. Pull to retry.'
                              : 'No scan yet',
                          style: muted),
                    ]),
              ),
              Icon(Icons.chevron_right_rounded, color: p.textSecondary),
            ]),
          ]),
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  final IconData icon;
  final String text;
  const _Message({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return ListView(physics: const AlwaysScrollableScrollPhysics(), children: [
      const SizedBox(height: 120),
      Icon(icon, size: 44, color: p.textSecondary),
      const SizedBox(height: 12),
      Text(text,
          textAlign: TextAlign.center,
          style: AppTypography.bodyMedium.copyWith(color: p.textSecondary)),
    ]);
  }
}