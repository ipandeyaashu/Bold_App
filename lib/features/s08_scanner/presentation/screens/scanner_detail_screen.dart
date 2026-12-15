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
import '../../../../model/scanner/scanner_models.dart';
import '../../../../repository/scanner/scanner_repository.dart';
import '../../../s15_signals/presentation/screens/call_detail_screen.dart';
import '../../../s15_signals/presentation/widgets/call_card.dart';
import '../../providers/scanner_provider.dart';
import 'scanner_form_screen.dart';

/// Scanner Detail screen (S08) with Run Results, Run History, and Scanner Calls tabs.
class ScannerDetailScreen extends ConsumerStatefulWidget {
  final String scannerId;
  final int initialTab;

  const ScannerDetailScreen({
    super.key,
    required this.scannerId,
    this.initialTab = 0,
  });

  @override
  ConsumerState<ScannerDetailScreen> createState() =>
      _ScannerDetailScreenState();
}

class _ScannerDetailScreenState extends ConsumerState<ScannerDetailScreen> {
  int _limit = 200;
  bool _running = false;
  ScannerRunModel? _latestRun;

  Future<void> _run(ScannerModel scanner) async {
    setState(() => _running = true);
    try {
      final result = await ref
          .read(scannerRepositoryProvider)
          .runScanner(scanner.id, limit: _limit);
      ref.invalidate(scannerRunsListProvider(scanner.id));
      if (mounted) setState(() => _latestRun = result);
    } on ApiException catch (e) {
      if (e.isTimeout) {
        // The server may still finish the run: reload history shortly.
        ref.invalidate(scannerRunsListProvider(scanner.id));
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

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final scanners = ref.watch(scannerListProvider).value ?? const [];
    final scanner = scanners.cast<ScannerModel?>().firstWhere(
          (s) => s?.id == widget.scannerId,
      orElse: () => null,
    );

    if (scanner == null) {
      return Scaffold(
        backgroundColor: palette.background,
        appBar: AppBar(title: const Text('Scanner')),
        body: const Center(child: Text('Scanner not found.')),
      );
    }

    final asyncRuns = ref.watch(scannerRunsListProvider(scanner.id));
    final runs = asyncRuns.value ?? const [];
    final activeRun = _latestRun ?? (runs.isNotEmpty ? runs.first : null);
    final asyncCalls = ref.watch(scannerCallsProvider(scanner.id));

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
            title: Text(scanner.name),
            actions: [
              IconButton(
                icon: const Icon(Icons.edit_outlined),
                tooltip: 'Edit',
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ScannerFormScreen(existing: scanner),
                  ),
                ),
              ),
            ],
            bottom: TabBar(
              labelColor: palette.onGradient,
              unselectedLabelColor: palette.onGradient.withValues(alpha: 0.72),
              indicatorColor: palette.onGradient,
              tabs: const [
                Tab(text: 'Results'),
                Tab(text: 'History'),
                Tab(text: 'Calls'),
              ],
            ),
          ),
          body: TabBarView(
            children: [
              _buildResultsTab(context, scanner, activeRun),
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
                            ref.invalidate(scannerRunsListProvider(scanner.id)),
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
                            ref.invalidate(scannerCallsProvider(scanner.id)),
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
                data: (calls) => CallsListView(
                  calls: calls,
                  emptyMessage:
                  'No RA calls are linked to this scanner. Scanner runs '
                      'only filter market data; see matches in Results and '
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

  Widget _buildResultsTab(
      BuildContext context,
      ScannerModel scanner,
      ScannerRunModel? run,
      ) {
    final palette = context.palette;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        BoldCard(
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Run Limit (1–1000)', style: AppTypography.labelSmall),
                    const SizedBox(height: 6),
                    DropdownButton<int>(
                      value: _limit,
                      isExpanded: true,
                      dropdownColor: palette.surface,
                      underline: const SizedBox.shrink(),
                      items: const [50, 100, 200, 500, 1000]
                          .map(
                            (n) => DropdownMenuItem(
                          value: n,
                          child: Text(
                            '$n instruments',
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
              const SizedBox(width: 12),
              BoldButton(
                text: 'Run',
                icon: Icons.play_arrow_rounded,
                isLoading: _running,
                onPressed: () => _run(scanner),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (run == null)
          BoldCard(
            child: Text(
              'No runs yet. Tap Run to execute this scanner.',
              style: AppTypography.bodyMedium.copyWith(
                color: palette.textSecondary,
              ),
            ),
          )
        else ...[
          BoldCard(
            elevated: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Matched: ${run.matchedCount}',
                      style: AppTypography.titleLarge.copyWith(
                        color: palette.bullishText,
                      ),
                    ),
                    StatusBadge.runStatus(run.status),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  'Quote Summary',
                  style: AppTypography.labelSmall.copyWith(
                    color: palette.textSecondary,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final entry in run.quoteSummary.entries)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: palette.surface,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: palette.border),
                        ),
                        child: Text(
                          '${entry.key}: ${entry.value}',
                          style: AppTypography.labelSmall.copyWith(
                            color: palette.textPrimary,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Result Rows (${run.results.length})',
            style: AppTypography.titleMedium.copyWith(
              color: palette.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          if (run.results.isEmpty)
            BoldCard(
              child: Text(
                'No result payload rows returned for this run.',
                style: AppTypography.bodySmall.copyWith(
                  color: palette.textSecondary,
                ),
              ),
            )
          else
            for (final row in run.results)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: BoldCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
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
      ],
    );
  }

  Widget _buildHistoryTab(BuildContext context, List<ScannerRunModel> runs) {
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
                      '${r.matchedCount} matched',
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
}