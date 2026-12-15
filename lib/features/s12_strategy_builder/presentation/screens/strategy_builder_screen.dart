import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_system_ui.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/theme_palette.dart';
import '../../../../core/widgets/app_dialog.dart';
import '../../../../core/widgets/app_drawer.dart';
import '../../../../core/widgets/bold_card.dart';
import '../../../../core/widgets/curved_header.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../../core/widgets/top_snackbar.dart';
import '../../../../model/algo/algo_models.dart';
import '../../../../model/scanner/scanner_models.dart';
import '../../../s08_scanner/providers/scanner_provider.dart';
import '../../providers/algo_provider.dart';
import 'algo_detail_screen.dart';
import 'algo_form_screen.dart';

/// S12 — Algo List backed by live `/api/v1/algos`.
class StrategyBuilderScreen extends ConsumerStatefulWidget {
  final bool showBackButton;

  const StrategyBuilderScreen({super.key, this.showBackButton = false});

  @override
  ConsumerState<StrategyBuilderScreen> createState() =>
      _StrategyBuilderScreenState();
}

class _StrategyBuilderScreenState extends ConsumerState<StrategyBuilderScreen> {
  int _pageSize = 50;

  Future<void> _confirmDelete(AlgoModel algo) async {
    final ok = await AppDialogs.confirm(
      context,
      title: 'Delete algo?',
      message: 'This removes "${algo.name}" from your saved algos.',
      confirmText: 'Delete',
      icon: Icons.delete_outline_rounded,
      destructive: true,
    );
    if (!ok || !mounted) return;
    try {
      await ref.read(algoListProvider.notifier).delete(algo.id);
    } on ApiException catch (e) {
      if (mounted) TopSnackBar.show(context, e.message, isError: true);
    }
  }

  Future<void> _toggleAlgo(AlgoModel algo) async {
    try {
      final n = ref.read(algoListProvider.notifier);
      if (algo.isActive) {
        await n.pause(algo.id);
      } else {
        await n.activate(algo.id);
      }
    } on ApiException catch (e) {
      if (mounted) TopSnackBar.show(context, e.message, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final asyncAlgos = ref.watch(algoListProvider);
    final scanners = ref.watch(scannerListProvider).value ?? const [];

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppSystemUi.styleFor(context),
      child: Scaffold(
        backgroundColor: palette.background,
        drawer: const AppDrawer(),
        floatingActionButton: FloatingActionButton.extended(
          heroTag: 'algo_fab',
          backgroundColor: palette.bullish,
          foregroundColor: AppColors.onBullish,
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AlgoFormScreen()),
          ),
          icon: const Icon(Icons.add),
          label: const Text('New Algo'),
        ),
        body: Column(
          children: [
            CurvedHeader(
              title: 'Algos',
              subtitle: 'Linked scanners & signals',
              onBack: widget.showBackButton
                  ? () => Navigator.maybePop(context)
                  : null,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Saved Algos',
                    style: AppTypography.titleMedium.copyWith(
                      color: palette.textPrimary,
                    ),
                  ),
                  DropdownButton<int>(
                    value: _pageSize,
                    underline: const SizedBox.shrink(),
                    dropdownColor: palette.surface,
                    items: const [20, 50, 100, 200]
                        .map(
                          (n) => DropdownMenuItem(
                            value: n,
                            child: Text(
                              '$n/pg',
                              style: AppTypography.labelSmall.copyWith(
                                color: palette.textPrimary,
                              ),
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v == null) return;
                      setState(() => _pageSize = v);
                      ref
                          .read(algoListProvider.notifier)
                          .refresh(page: 1, pageSize: v);
                    },
                  ),
                ],
              ),
            ),
            Expanded(
              child: asyncAlgos.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$e',
                    textAlign: TextAlign.center,
                    style: AppTypography.bodyMedium.copyWith(
                      color: palette.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: () => ref
                        .read(algoListProvider.notifier)
                        .refresh(pageSize: _pageSize),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          ),
          data: (algos) => RefreshIndicator(
            onRefresh: () => ref
                .read(algoListProvider.notifier)
                .refresh(pageSize: _pageSize),
            child: algos.isEmpty
                ? ListView(
                    children: [
                      const SizedBox(height: 160),
                      Center(
                        child: Text(
                          'No algos yet. Tap New Algo to create one.',
                          style: AppTypography.bodyMedium.copyWith(
                            color: palette.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
                    itemCount: algos.length,
                    itemBuilder: (_, i) {
                      final a = algos[i];
                      final scannerName = scanners
                              .cast<ScannerModel?>()
                              .firstWhere(
                                (s) => s?.id == a.scannerId,
                                orElse: () => null,
                              )
                              ?.name ??
                          a.scannerId;

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: BoldCard(
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => AlgoDetailScreen(algoId: a.id),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      a.name,
                                      style:
                                          AppTypography.titleMedium.copyWith(
                                        color: palette.textPrimary,
                                      ),
                                    ),
                                  ),
                                  a.isActive
                                      ? StatusBadge.bullish('ACTIVE')
                                      : StatusBadge.neutral('PAUSED'),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Scanner: $scannerName',
                                style: AppTypography.bodySmall.copyWith(
                                  color: palette.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: [
                                  a.config.direction == AlgoDirection.buy
                                      ? StatusBadge.bullish('BUY')
                                      : StatusBadge.bearish('SELL'),
                                  StatusBadge.neutral(
                                      'Qty ${a.config.quantity}'),
                                ],
                              ),
                              Divider(height: 20, color: palette.divider),
                              Wrap(
                                alignment: WrapAlignment.end,
                                spacing: 4,
                                children: [
                                  TextButton.icon(
                                    onPressed: () => _toggleAlgo(a),
                                    icon: Icon(
                                      a.isActive
                                          ? Icons.pause_circle_outline
                                          : Icons.play_circle_outline,
                                      size: 18,
                                      color: a.isActive
                                          ? palette.warningText
                                          : palette.bullishText,
                                    ),
                                    label: Text(
                                      a.isActive ? 'Pause' : 'Activate',
                                      style: TextStyle(
                                        color: a.isActive
                                            ? palette.warningText
                                            : palette.bullishText,
                                      ),
                                    ),
                                  ),
                                  TextButton.icon(
                                    onPressed: () => Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => AlgoDetailScreen(
                                          algoId: a.id,
                                          initialTab: 0,
                                        ),
                                      ),
                                    ),
                                    icon: Icon(
                                      Icons.bolt_rounded,
                                      size: 18,
                                      color: palette.bullishText,
                                    ),
                                    label: Text(
                                      'Run',
                                      style: TextStyle(
                                        color: palette.bullishText,
                                      ),
                                    ),
                                  ),
                                  TextButton.icon(
                                    onPressed: () => Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            AlgoFormScreen(existing: a),
                                      ),
                                    ),
                                    icon: Icon(
                                      Icons.edit_outlined,
                                      size: 18,
                                      color: palette.textPrimary,
                                    ),
                                    label: Text(
                                      'Edit',
                                      style: TextStyle(
                                        color: palette.textPrimary,
                                      ),
                                    ),
                                  ),
                                  TextButton.icon(
                                    onPressed: () => _confirmDelete(a),
                                    icon: Icon(
                                      Icons.delete_outline_rounded,
                                      size: 18,
                                      color: palette.bearishText,
                                    ),
                                    label: Text(
                                      'Delete',
                                      style: TextStyle(
                                        color: palette.bearishText,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
            _buildPaginationBar(context),
          ],
        ),
      ),
    );
  }

  Widget _buildPaginationBar(BuildContext context) {
    final notifier = ref.read(algoListProvider.notifier);
    final page = notifier.currentPage;
    final total = notifier.total;
    final totalPages = (total / _pageSize).ceil().clamp(1, 9999);
    if (total <= _pageSize && page == 1) return const SizedBox.shrink();
    final palette = context.palette;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          TextButton(
            onPressed: page > 1
                ? () => notifier.refresh(page: page - 1, pageSize: _pageSize)
                : null,
            child: const Text('Previous'),
          ),
          Text(
            'Page $page of $totalPages',
            style: AppTypography.labelSmall.copyWith(
              color: palette.textSecondary,
            ),
          ),
          TextButton(
            onPressed: notifier.hasNextPage
                ? () => notifier.refresh(page: page + 1, pageSize: _pageSize)
                : null,
            child: const Text('Next'),
          ),
        ],
      ),
    );
  }
}
