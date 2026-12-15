import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_system_ui.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/theme_palette.dart';
import '../../../../core/widgets/app_drawer.dart';
import '../../../../core/widgets/curved_header.dart';
import '../../../s08_scanner/providers/scanner_provider.dart';
import '../widgets/call_card.dart';
import 'call_detail_screen.dart';

/// S15 — Calls / Signals Feed backed by live `/api/v1/scanners/{id}/calls`.
///
/// The API v1.0.0 scopes calls per scanner or algo; this screen lets the user
/// pick a scanner and browse its live/exited calls.
class SignalsFeedScreen extends ConsumerStatefulWidget {
  final bool showBackButton;

  const SignalsFeedScreen({super.key, this.showBackButton = false});

  @override
  ConsumerState<SignalsFeedScreen> createState() => _SignalsFeedScreenState();
}

class _SignalsFeedScreenState extends ConsumerState<SignalsFeedScreen> {
  String? _selectedScannerId;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final asyncScanners = ref.watch(scannerListProvider);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppSystemUi.styleFor(context),
      child: Scaffold(
        backgroundColor: palette.background,
        drawer: const AppDrawer(),
        body: Column(
          children: [
            CurvedHeader(
              title: 'Signals & Calls',
              subtitle: 'Live & exited calls',
              onBack: widget.showBackButton
                  ? () => Navigator.maybePop(context)
                  : null,
            ),
            Expanded(
              child: asyncScanners.when(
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
                    onPressed: () =>
                        ref.read(scannerListProvider.notifier).refresh(),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          ),
          data: (scanners) {
            if (scanners.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'Create a scanner to view live and exited calls here.',
                    textAlign: TextAlign.center,
                    style: AppTypography.bodyMedium.copyWith(
                      color: palette.textSecondary,
                    ),
                  ),
                ),
              );
            }

            final activeId = scanners.any((s) => s.id == _selectedScannerId)
                ? _selectedScannerId!
                : scanners.first.id;
            final asyncCalls = ref.watch(scannerCallsProvider(activeId));

            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                  child: DropdownButtonFormField<String>(
                    initialValue: activeId,
                    decoration: InputDecoration(
                      labelText: 'Scanner',
                      filled: true,
                      fillColor: palette.elevatedSurface,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(color: palette.border),
                      ),
                    ),
                    dropdownColor: palette.surface,
                    items: [
                      for (final s in scanners)
                        DropdownMenuItem(value: s.id, child: Text(s.name)),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => _selectedScannerId = v);
                    },
                  ),
                ),
                Expanded(
                  child: asyncCalls.when(
                    loading: () =>
                        const Center(child: CircularProgressIndicator()),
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
                              onPressed: () =>
                                  ref.invalidate(scannerCallsProvider(activeId)),
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      ),
                    ),
                    data: (calls) => CallsListView(
                      calls: calls,
                      onCallTap: (call) => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => CallDetailScreen(call: call),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
            ),
          ],
        ),
      ),
    );
  }
}
