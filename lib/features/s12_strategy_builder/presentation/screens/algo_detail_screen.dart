import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/theme/app_system_ui.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/theme_palette.dart';
import '../../../../core/widgets/bold_button.dart';
import '../../../../core/widgets/bold_card.dart';
import '../../../../core/widgets/gradient_background.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../../core/widgets/top_snackbar.dart';
import '../../../../model/algo/algo_models.dart';
import '../../../../model/scanner/scanner_models.dart';
import '../../../../repository/algo/algo_repository.dart';
import '../../../s08_scanner/providers/scanner_provider.dart';
import '../../../s15_signals/presentation/screens/call_detail_screen.dart';
import '../../../s15_signals/presentation/widgets/call_card.dart';
import '../../providers/algo_provider.dart';
import 'algo_form_screen.dart';

/// Algo Detail screen (S12) showing state, run results, history, and calls.
class AlgoDetailScreen extends ConsumerStatefulWidget {
  final String algoId;
  final int initialTab;

  const AlgoDetailScreen({
    super.key,
    required this.algoId,
    this.initialTab = 0,
  });

  @override
  ConsumerState<AlgoDetailScreen> createState() => _AlgoDetailScreenState();
}

class _AlgoDetailScreenState extends ConsumerState<AlgoDetailScreen> {
  int _limit = 200;
  bool _running = false;
  AlgoRunModel? _latestRun;

  Future<void> _run(AlgoModel algo) async {
    setState(() => _running = true);
    try {
      final result = await ref
          .read(algoRepositoryProvider)
          .runAlgo(algo.id, limit: _limit);
      ref.invalidate(algoRunsListProvider(algo.id));
      if (mounted) setState(() => _latestRun = result);
    } on ApiException catch (e) {
      if (e.isTimeout) {
        // The server may still finish the run: reload history shortly.
        ref.invalidate(algoRunsListProvider(algo.id));
        if (mounted) {
          TopSnackBar.show(
            context,
            'The run is taking longer than usual. Check History in a moment.',
          );
        }
      } else if (mounted) {
        TopSnackBar.show(context, e.message, isError: true);
      }
    } finally {
      if (mounted) setState(() => _running = false);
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
    final algos = ref.watch(algoListProvider).value ?? const [];
    final algo = algos.cast<AlgoModel?>().firstWhere(
          (a) => a?.id == widget.algoId,
      orElse: () => null,
    );

    if (algo == null) {
      return Scaffold(
        backgroundColor: palette.background,
        appBar: AppBar(title: const Text('Algo')),
        body: const Center(child: Text('Algo not found.')),
      );
    }

    final scanners = ref.watch(scannerListProvider).value ?? const [];
    final scannerName = scanners
        .cast<ScannerModel?>()
        .firstWhere((s) => s?.id == algo.scannerId, orElse: () => null)
        ?.name ??
        algo.scannerId;

    final asyncRuns = ref.watch(algoRunsListProvider(algo.id));
    final runs = asyncRuns.value ?? const [];
    final activeRun = _latestRun ?? (runs.isNotEmpty ? runs.first : null);
    final asyncCalls = ref.watch(algoCallsProvider(algo.id));

    return DefaultTabController(
      length: 3,
      initialIndex: widget.initialTab,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: AppSystemUi.styleFor(context),
        child: Scaffold(
          backgroundColor: palette.background,
          appBar: AppBar(
            flexibleSpace: const GradientHeaderBackground(),
            backgroundColor: Colors.transparent,
            foregroundColor: palette.onGradient,
            title: Text(algo.name),
            actions: [
              IconButton(
                icon: const Icon(Icons.edit_outlined),
                tooltip: 'Edit',
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => AlgoFormScreen(existing: algo),
                  ),
                ),
              ),
            ],
            bottom: TabBar(
              labelColor: palette.onGradient,
              unselectedLabelColor: palette.onGradient.withValues(alpha: 0.72),
              indicatorColor: palette.onGradient,
              tabs: const [
                Tab(text: 'Overview'),
                Tab(text: 'History'),
                Tab(text: 'Calls'),
              ],
            ),
          ),
          body: TabBarView(
            children: [
              _buildOverviewTab(context, algo, scannerName, activeRun),
              asyncRuns.when(
                loading: () =>
                const Center(child: CircularProgressIndicator()),
                error: (e, _) => Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('$e', style: AppTypography.bodyMedium),
                      TextButton(
                        onPressed: () =>
                            ref.invalidate(algoRunsListProvider(algo.id)),
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
                data: (data) => _buildHistoryTab(context, data),
              ),
              asyncCalls.when(
                loading: () =>
                const Center(child: CircularProgressIndicator()),
                error: (e, _) => Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('$e', style: AppTypography.bodyMedium),
                      TextButton(
                        onPressed: () =>
                            ref.invalidate(algoCallsProvider(algo.id)),
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
                data: (calls) => CallsListView(
                  calls: calls,
                  emptyMessage:
                  'No RA calls yet. This algo is signal-only: it does not '
                      'place orders or create calls until stop-loss and target '
                      'rules are configured. See its signals in Overview and '
                      'History.',
                  onCallTap: (call) => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => CallDetailScreen(call: call),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOverviewTab(
      BuildContext context,
      AlgoModel algo,
      String scannerName,
      AlgoRunModel? run,
      ) {
    final palette = context.palette;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        BoldCard(
          elevated: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Current State',
                    style: AppTypography.titleMedium.copyWith(
                      color: palette.textPrimary,
                    ),
                  ),
                  algo.isActive
                      ? StatusBadge.bullish('ACTIVE')
                      : StatusBadge.neutral('PAUSED'),
                ],
              ),
              const SizedBox(height: 12),
              _row(context, 'Linked Scanner', scannerName),
              const SizedBox(height: 6),
              _row(context, 'Direction', algo.config.direction.apiValue),
              const SizedBox(height: 6),
              _row(context, 'Quantity', '${algo.config.quantity}'),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: BoldButton(
                      text: algo.isActive ? 'Pause' : 'Activate',
                      variant: algo.isActive
                          ? BoldButtonVariant.secondary
                          : BoldButtonVariant.primary,
                      onPressed: () => _toggleAlgo(algo),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: BoldButton(
                      text: 'Run Now',
                      icon: Icons.play_arrow_rounded,
                      isLoading: _running,
                      variant: BoldButtonVariant.outlined,
                      onPressed: () => _run(algo),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        BoldCard(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Run Limit (1–1000)', style: AppTypography.bodySmall),
              DropdownButton<int>(
                value: _limit,
                underline: const SizedBox.shrink(),
                dropdownColor: palette.surface,
                items: const [50, 100, 200, 500, 1000]
                    .map(
                      (n) => DropdownMenuItem(
                    value: n,
                    child: Text(
                      '$n',
                      style: AppTypography.bodyMedium.copyWith(
                        color: palette.textPrimary,
                      ),
                    ),
                  ),
                )
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _limit = v);
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text(
          run == null
              ? 'Latest Run Result'
              : 'Latest Run · ${run.signalCount} Signals',
          style: AppTypography.titleMedium.copyWith(
            color: palette.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        if (run == null || run.signals.isEmpty)
          BoldCard(
            child: Text(
              'No signals returned yet. Tap Run Now to execute.',
              style: AppTypography.bodySmall.copyWith(
                color: palette.textSecondary,
              ),
            ),
          )
        else
          for (final sig in run.signals)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: BoldCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final e in sig.entries)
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
                            Text(
                              '${e.value}',
                              style: AppTypography.tabularFigures.copyWith(
                                color: palette.textPrimary,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
      ],
    );
  }

  Widget _buildHistoryTab(BuildContext context, List<AlgoRunModel> runs) {
    final palette = context.palette;
    final df = DateFormat('dd MMM yyyy, HH:mm');
    if (runs.isEmpty) {
      return Center(
        child: Text(
          'No run history yet.',
          style: AppTypography.bodyMedium.copyWith(
            color: palette.textSecondary,
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: runs.length,
      itemBuilder: (_, i) {
        final r = runs[i];
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: BoldCard(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${r.signalCount} signals',
                      style: AppTypography.titleMedium.copyWith(
                        color: palette.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      df.format(r.createdAt),
                      style: AppTypography.bodySmall.copyWith(
                        color: palette.textSecondary,
                      ),
                    ),
                  ],
                ),
                StatusBadge.runStatus(r.status),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _row(BuildContext context, String label, String value) {
    final palette = context.palette;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: AppTypography.bodySmall.copyWith(color: palette.textSecondary),
        ),
        Text(
          value,
          style: AppTypography.bodyMedium.copyWith(
            color: palette.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}