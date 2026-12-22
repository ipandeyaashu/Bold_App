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
              onRefresh: () => ref.read(scannerListProvider.notifier).refresh(),
              child: scanners.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => _Message(
                  icon: Icons.cloud_off_rounded,
                  text: 'Could not load scanners.\nPull down to try again.',
                ),
                data: (list) => list.isEmpty
                    ? const _Message(
                    icon: Icons.radar_rounded,
                    text: 'No scanners are available yet.')
                    : ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                  itemCount: list.length,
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

class _ScannerCard extends ConsumerWidget {
  final ScannerModel s;
  const _ScannerCard(this.s);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final latest = ref.watch(scannerRunsListProvider(s.id)).value?.firstOrNull;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: BoldCard(
        onTap: () => Navigator.push(context,
            MaterialPageRoute<void>(builder: (_) => ScannerDetailScreen(scanner: s))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
              child: Text(s.name,
                  style: AppTypography.titleMedium.copyWith(color: p.textPrimary)),
            ),
            s.isActive
                ? Pill('Live', p.bullishText, icon: Icons.circle)
                : Pill('Paused', p.warningText),
          ]),
          if ((s.description ?? '').isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(s.description!,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.bodySmall.copyWith(color: p.textSecondary)),
          ],
          const SizedBox(height: 12),
          FilterChips(scannerFilters(s.criteria), max: 3),
          const SizedBox(height: 14),
          Row(children: [
            Icon(Icons.track_changes_rounded, size: 16, color: p.textSecondary),
            const SizedBox(width: 6),
            Text(
                latest == null
                    ? 'No scan yet'
                    : '${latest.matchedCount} matches · ${DateFormat('dd MMM, HH:mm').format(latest.createdAt.toLocal())}',
                style: AppTypography.labelSmall.copyWith(color: p.textSecondary)),
            const Spacer(),
            Icon(Icons.chevron_right_rounded, color: p.textSecondary),
          ]),
        ]),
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