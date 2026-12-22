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
import '../../../../model/algo/algo_models.dart';
import '../../../s08_scanner/providers/scanner_provider.dart';
import '../../providers/algo_provider.dart';
import 'algo_detail_screen.dart';

/// Name of the scanner an algo is linked to (never shows the id).
String scannerNameFor(WidgetRef ref, String scannerId) {
  final list = ref.watch(scannerListProvider).value ?? const [];
  for (final s in list) {
    if (s.id == scannerId) return s.name;
  }
  return 'Linked scanner';
}

/// Algo Lab tab: read-only list from `GET /algos`.
class StrategyBuilderScreen extends ConsumerWidget {
  final bool showBackButton;
  const StrategyBuilderScreen({super.key, this.showBackButton = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final algos = ref.watch(algoListProvider);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppSystemUi.styleFor(context),
      child: Scaffold(
        backgroundColor: p.background,
        drawer: const AppDrawer(),
        body: Column(children: [
          CurvedHeader(
            title: 'Algo Lab',
            subtitle: 'Automated trade signals',
            onBack: showBackButton ? () => Navigator.maybePop(context) : null,
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => ref.read(algoListProvider.notifier).refresh(),
              child: algos.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (_, __) => const _Message(
                    icon: Icons.cloud_off_rounded,
                    text: 'Could not load algos.\nPull down to try again.'),
                data: (list) => list.isEmpty
                    ? const _Message(
                    icon: Icons.auto_graph_rounded,
                    text: 'No algos are available yet.')
                    : ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                  itemCount: list.length,
                  itemBuilder: (_, i) => _AlgoCard(list[i]),
                ),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

class _AlgoCard extends ConsumerWidget {
  final AlgoModel a;
  const _AlgoCard(this.a);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final latest = ref.watch(algoRunsListProvider(a.id)).value?.firstOrNull;
    final buy = a.config.direction == AlgoDirection.buy;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: BoldCard(
        onTap: () => Navigator.push(context,
            MaterialPageRoute<void>(builder: (_) => AlgoDetailScreen(algo: a))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
              child: Text(a.name,
                  style: AppTypography.titleMedium.copyWith(color: p.textPrimary)),
            ),
            a.isActive
                ? Pill('Live', p.bullishText, icon: Icons.circle)
                : Pill('Paused', p.warningText),
          ]),
          if ((a.description ?? '').isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(a.description!,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.bodySmall.copyWith(color: p.textSecondary)),
          ],
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 8, children: [
            Pill(buy ? 'BUY signals' : 'SELL signals',
                buy ? p.bullishText : p.bearishText,
                icon: buy ? Icons.trending_up_rounded : Icons.trending_down_rounded),
            FilterChips(['Qty ${a.config.quantity}', scannerNameFor(ref, a.scannerId)]),
          ]),
          const SizedBox(height: 14),
          Row(children: [
            Icon(Icons.bolt_rounded, size: 16, color: p.textSecondary),
            const SizedBox(width: 6),
            Text(
                latest == null
                    ? 'No signals yet'
                    : '${latest.signalCount} signals · ${DateFormat('dd MMM, HH:mm').format(latest.createdAt.toLocal())}',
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