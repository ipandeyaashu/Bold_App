import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_system_ui.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/theme_palette.dart';
import '../../../../core/widgets/app_drawer.dart';
import '../../../../core/widgets/curved_header.dart';
import '../../../../model/scanner/scanner_models.dart';
import '../../providers/scanner_provider.dart';
import 'scanner_builder_view.dart';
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

/// Scanners tab: build a scan, or open a saved one.
class ScannerScreen extends ConsumerStatefulWidget {
  final bool showBackButton;
  const ScannerScreen({super.key, this.showBackButton = false});

  @override
  ConsumerState<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends ConsumerState<ScannerScreen> {
  final _builder = GlobalKey<ScannerBuilderViewState>();
  int _tab = 0;
  ScannerSegment _market = ScannerSegment.equity;

  void _openInBuilder(ScannerModel s) {
    setState(() => _tab = 0);
    _builder.currentState?.load(s);
  }

  Future<void> _delete(ScannerModel s) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete scan?'),
        content: Text('“${s.name}” will be removed.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Keep')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Delete')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await ref.read(scannerListProvider.notifier).delete(s.id);
      _builder.currentState?.reset(ifEditing: s.id);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Could not delete the scan. It may be in use.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppSystemUi.styleFor(context),
      child: Scaffold(
        backgroundColor: p.background,
        drawer: const AppDrawer(),
        body: Column(children: [
          CurvedHeader(
            title: 'Scanners',
            subtitle: 'Find stocks that match your rules',
            onBack: widget.showBackButton
                ? () => Navigator.maybePop(context)
                : null,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(children: [
              for (final (i, label) in const [(0, 'Scan'), (1, 'Saved')])
                Expanded(
                  child: InkWell(
                    onTap: () {
                      FocusScope.of(context).unfocus();
                      setState(() => _tab = i);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(
                              color: _tab == i ? p.bullish : p.divider,
                              width: 2),
                        ),
                      ),
                      child: Text(label,
                          style: AppTypography.titleMedium.copyWith(
                              color: _tab == i
                                  ? p.textPrimary
                                  : p.textSecondary)),
                    ),
                  ),
                ),
            ]),
          ),
          Expanded(
            // Keeps the builder's conditions while Saved is open.
            child: IndexedStack(index: _tab, children: [
              Column(children: [
                Align(
                  alignment: Alignment.centerRight,
                  child: Padding(
                    padding: const EdgeInsets.only(right: 12, top: 4),
                    child: TextButton.icon(
                      onPressed: _showMyScans,
                      style: TextButton.styleFrom(
                          foregroundColor: p.bullishText),
                      icon: const Icon(Icons.bookmarks_outlined, size: 18),
                      label: const Text('My scans'),
                    ),
                  ),
                ),
                Expanded(child: ScannerBuilderView(key: _builder)),
              ]),
              _savedList(),
            ]),
          ),
        ]),
      ),
    );
  }

  /// Badges for the ready-made scans; the selected one's results below.
  Widget _savedList() {
    final p = context.palette;
    final scanners = ref.watch(scannerListProvider);
    Future<void> reload() => ref.read(scannerListProvider.notifier).refresh();

    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 2),
        child: Row(children: [
          for (final s in ScannerSegment.values)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(s.label),
                selected: _market == s,
                showCheckmark: false,
                backgroundColor: p.surface,
                selectedColor: p.bullishText,
                side: BorderSide(
                    color: _market == s ? p.bullishText : p.border),
                labelStyle: AppTypography.bodySmall.copyWith(
                    color: _market == s ? p.surface : p.textPrimary,
                    fontWeight: FontWeight.w700),
                onSelected: (_) => setState(() => _market = s),
              ),
            ),
        ]),
      ),
      Expanded(
        child: scanners.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, __) => RefreshIndicator(
            onRefresh: reload,
            child: const _Message(
              icon: Icons.cloud_off_rounded,
              text: 'Could not load scanners.\nPull down to try again.',
            ),
          ),
          data: (list) {
            // Ready-made scanners have no owner.
            final match = list
                .where((s) =>
            s.ownerId.isEmpty && s.criteria.segment == _market)
                .firstOrNull;
            if (match == null) {
              return RefreshIndicator(
                onRefresh: reload,
                child: _Message(
                  icon: Icons.radar_rounded,
                  text: 'No ${_market.label} scan is available yet.',
                ),
              );
            }
            // A new key per market resets search, filter and tab.
            return ScannerResults(key: ValueKey(match.id), scanner: match);
          },
        ),
      ),
    ]);
  }

  /// The user's own scans: open, past results, delete.
  void _showMyScans() {
    FocusScope.of(context).unfocus();
    final p = context.palette;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: p.surface,
      isScrollControlled: true,
      builder: (sheet) => Consumer(builder: (_, ref, __) {
        final scanners = ref.watch(scannerListProvider);
        final mine = (scanners.value ?? const <ScannerModel>[])
            .where((s) => s.ownerId.isNotEmpty)
            .toList();
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(sheet).height * .7),
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.symmetric(vertical: 12),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                  child: Text('My scans',
                      style: AppTypography.titleMedium
                          .copyWith(color: p.textPrimary)),
                ),
                if (mine.isEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                    child: Text(
                        scanners.hasError
                            ? 'Could not load your scans.'
                            : 'Scans you save appear here.',
                        style: AppTypography.bodySmall
                            .copyWith(color: p.textSecondary)),
                  ),
                for (final s in mine)
                  ListTile(
                    contentPadding:
                    const EdgeInsets.symmetric(horizontal: 20),
                    title: Text(s.name,
                        style: AppTypography.bodyMedium.copyWith(
                            color: p.textPrimary,
                            fontWeight: FontWeight.w700)),
                    subtitle: Text(s.criteria.segment?.label ?? 'All markets',
                        style: AppTypography.bodySmall
                            .copyWith(color: p.textSecondary)),
                    onTap: () {
                      Navigator.pop(sheet);
                      _openInBuilder(s);
                    },
                    trailing: PopupMenuButton<String>(
                      icon: Icon(Icons.more_vert_rounded,
                          color: p.textSecondary),
                      onSelected: (v) {
                        Navigator.pop(sheet);
                        if (v == 'edit') _openInBuilder(s);
                        if (v == 'delete') _delete(s);
                        if (v == 'history') {
                          Navigator.push(
                              context,
                              MaterialPageRoute<void>(
                                  builder: (_) =>
                                      ScannerDetailScreen(scanner: s)));
                        }
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(value: 'edit', child: Text('Edit')),
                        PopupMenuItem(
                            value: 'history', child: Text('Past results')),
                        PopupMenuItem(value: 'delete', child: Text('Delete')),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        );
      }),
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