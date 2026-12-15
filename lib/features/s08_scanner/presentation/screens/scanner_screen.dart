import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/theme/app_system_ui.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/theme_palette.dart';
import '../../../../core/widgets/app_dialog.dart';
import '../../../../core/widgets/bold_card.dart';
import '../../../../core/widgets/gradient_background.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../../core/widgets/top_snackbar.dart';
import '../../../../model/scanner/scanner_models.dart';
import '../../providers/scanner_provider.dart';
import 'scanner_detail_screen.dart';
import 'scanner_form_screen.dart';

/// S08 — Scanner List backed by live `/api/v1/scanners`.
class ScannerScreen extends ConsumerStatefulWidget {
  const ScannerScreen({super.key});

  @override
  ConsumerState<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends ConsumerState<ScannerScreen> {
  int _pageSize = 50;

  Future<void> _confirmDelete(ScannerModel scanner) async {
    final ok = await AppDialogs.confirm(
      context,
      title: 'Delete scanner?',
      message: 'This removes "${scanner.name}" from your saved scanners.',
      confirmText: 'Delete',
      icon: Icons.delete_outline_rounded,
      destructive: true,
    );
    if (!ok || !mounted) return;
    try {
      await ref.read(scannerListProvider.notifier).delete(scanner.id);
    } on ApiException catch (e) {
      if (mounted) TopSnackBar.show(context, e.message, isError: true);
    }
  }

  Future<void> _toggleActive(ScannerModel scanner) async {
    try {
      await ref.read(scannerListProvider.notifier).toggleActive(scanner);
    } on ApiException catch (e) {
      if (mounted) TopSnackBar.show(context, e.message, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final asyncScanners = ref.watch(scannerListProvider);
    final df = DateFormat('dd MMM, HH:mm');

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppSystemUi.styleFor(context),
      child: Scaffold(
        backgroundColor: palette.background,
        appBar: AppBar(
          flexibleSpace: const GradientHeaderBackground(),
          backgroundColor: Colors.transparent,
          foregroundColor: palette.onGradient,
          title: const Text('Scanners'),
          actions: [
            DropdownButton<int>(
              value: _pageSize,
              underline: const SizedBox.shrink(),
              dropdownColor: palette.surface,
              iconEnabledColor: palette.onGradient,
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
                ref.read(scannerListProvider.notifier).refresh(pageSize: v);
              },
            ),
            const SizedBox(width: 8),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          backgroundColor: palette.bullish,
          foregroundColor: palette.surface,
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const ScannerFormScreen()),
          ),
          icon: const Icon(Icons.add),
          label: const Text('New Scanner'),
        ),
        body: asyncScanners.when(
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
                        .read(scannerListProvider.notifier)
                        .refresh(pageSize: _pageSize),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          ),
          data: (scanners) => RefreshIndicator(
            onRefresh: () => ref
                .read(scannerListProvider.notifier)
                .refresh(pageSize: _pageSize),
            child: scanners.isEmpty
                ? ListView(
                    children: [
                      const SizedBox(height: 160),
                      Center(
                        child: Text(
                          'No scanners yet. Tap New Scanner to create one.',
                          style: AppTypography.bodyMedium.copyWith(
                            color: palette.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
                    itemCount: scanners.length,
                    itemBuilder: (_, i) {
                      final s = scanners[i];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: BoldCard(
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  ScannerDetailScreen(scannerId: s.id),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      s.name,
                                      style:
                                          AppTypography.titleMedium.copyWith(
                                        color: palette.textPrimary,
                                      ),
                                    ),
                                  ),
                                  Switch(
                                    value: s.isActive,
                                    onChanged: (_) => _toggleActive(s),
                                  ),
                                ],
                              ),
                              if (s.description != null) ...[
                                const SizedBox(height: 2),
                                Text(
                                  s.description!,
                                  style: AppTypography.bodySmall.copyWith(
                                    color: palette.textSecondary,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: [
                                  if (s.criteria.segment != null)
                                    StatusBadge.neutral(
                                      s.criteria.segment!.label,
                                    ),
                                  if (s.criteria.exchange != null)
                                    StatusBadge.neutral(s.criteria.exchange!),
                                  if (s.criteria.optionType != null)
                                    StatusBadge.bullish(
                                      s.criteria.optionType!.apiValue,
                                    ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Text(
                                'Updated ${df.format(s.updatedAt)} · Created ${df.format(s.createdAt)}',
                                style: AppTypography.labelSmall.copyWith(
                                  color: palette.textSecondary,
                                ),
                              ),
                              Divider(height: 20, color: palette.divider),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  TextButton.icon(
                                    onPressed: () => Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => ScannerDetailScreen(
                                          scannerId: s.id,
                                          initialTab: 0,
                                        ),
                                      ),
                                    ),
                                    icon: Icon(
                                      Icons.play_arrow_rounded,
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
                                            ScannerFormScreen(existing: s),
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
                                    onPressed: () => _confirmDelete(s),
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
    );
  }
}
