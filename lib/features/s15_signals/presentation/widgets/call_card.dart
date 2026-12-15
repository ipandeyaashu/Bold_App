import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/theme_palette.dart';
import '../../../../core/widgets/bold_card.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../../model/calls/call_models.dart';

/// Shared card for displaying a Call object across S08, S12, and S15.
class CallSummaryCard extends StatelessWidget {
  final CallModel call;
  final VoidCallback onTap;

  const CallSummaryCard({
    super.key,
    required this.call,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final pnl = call.pnl;
    final returnPct = call.returnPct;
    final isPositive = (pnl ?? 0) >= 0;
    final pnlColor = isPositive ? palette.bullishText : palette.bearishText;
    final timeText = DateFormat('dd MMM, HH:mm').format(call.recommendedAt);

    final sentimentBadge = switch (call.sentiment) {
      CallSentiment.bullish => StatusBadge.bullish('BULLISH'),
      CallSentiment.bearish => StatusBadge.bearish('BEARISH'),
      CallSentiment.neutral => StatusBadge.neutral('NEUTRAL'),
    };

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: BoldCard(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: palette.elevatedSurface,
                  child: (call.logoUrl != null && call.logoUrl!.isNotEmpty)
                      ? ClipOval(
                    child: Image.network(
                      call.logoUrl!,
                      width: 36,
                      height: 36,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Text(
                        call.symbol.isNotEmpty ? call.symbol[0] : '?',
                        style: AppTypography.titleMedium.copyWith(
                          color: palette.textPrimary,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  )
                      : Text(
                    call.symbol.isNotEmpty ? call.symbol[0] : '?',
                    style: AppTypography.titleMedium.copyWith(
                      color: palette.textPrimary,
                      fontSize: 14,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        call.symbol,
                        style: AppTypography.titleMedium.copyWith(
                          color: palette.textPrimary,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        call.strategy,
                        style: AppTypography.bodySmall.copyWith(
                          color: palette.textSecondary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                sentimentBadge,
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _metric(
                  label: 'P&L',
                  value: pnl == null
                      ? '—'
                      : '${pnl >= 0 ? '+' : '-'}₹${pnl.abs().toStringAsFixed(0)}',
                  color: pnl == null ? palette.textSecondary : pnlColor,
                ),
                _metric(
                  label: 'Return',
                  value: returnPct == null
                      ? '—'
                      : '${returnPct >= 0 ? '+' : ''}${returnPct.toStringAsFixed(2)}%',
                  color: returnPct == null ? palette.textSecondary : pnlColor,
                ),
                _metric(
                  label: 'Status',
                  value: call.status.label.toUpperCase(),
                  color: call.status == CallStatus.live
                      ? palette.bullishText
                      : palette.textSecondary,
                ),
              ],
            ),
            Divider(height: 20, color: palette.divider),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Recommended $timeText',
                  style: AppTypography.labelSmall.copyWith(
                    color: palette.textSecondary,
                  ),
                ),
                Text(
                  'View details →',
                  style: AppTypography.labelSmall.copyWith(
                    color: palette.bullishText,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _metric({
    required String label,
    required String value,
    required Color color,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTypography.labelSmall),
        const SizedBox(height: 2),
        Text(
          value,
          style: AppTypography.tabularFigures.copyWith(
            color: color,
            fontSize: 13.5,
          ),
        ),
      ],
    );
  }
}

/// Tabbed Live / Exited calls list usable from S08, S12, and S15.
class CallsListView extends StatefulWidget {
  final List<CallModel> calls;
  final ValueChanged<CallModel> onCallTap;

  /// Shown when there are no calls for the selected status. Defaults to
  /// "No live calls yet." / "No exited calls yet."
  final String? emptyMessage;

  const CallsListView({
    super.key,
    required this.calls,
    required this.onCallTap,
    this.emptyMessage,
  });

  @override
  State<CallsListView> createState() => _CallsListViewState();
}

class _CallsListViewState extends State<CallsListView> {
  CallStatus _selectedStatus = CallStatus.live;
  int _pageSize = 50;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final filtered = widget.calls
        .where((c) => c.status == _selectedStatus)
        .take(_pageSize)
        .toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: SegmentedButton<CallStatus>(
                  segments: const [
                    ButtonSegment(
                      value: CallStatus.live,
                      label: Text('Live'),
                    ),
                    ButtonSegment(
                      value: CallStatus.exited,
                      label: Text('Exited'),
                    ),
                  ],
                  selected: {_selectedStatus},
                  onSelectionChanged: (s) =>
                      setState(() => _selectedStatus = s.first),
                ),
              ),
              const SizedBox(width: 10),
              DropdownButton<int>(
                value: _pageSize,
                underline: const SizedBox.shrink(),
                dropdownColor: palette.surface,
                items: const [20, 50, 100, 500]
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
                  if (v != null) setState(() => _pageSize = v);
                },
              ),
            ],
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? Center(
            child: Text(
              widget.emptyMessage ??
                  'No ${_selectedStatus.label.toLowerCase()} calls yet.',
              textAlign: TextAlign.center,
              style: AppTypography.bodyMedium.copyWith(
                color: palette.textSecondary,
              ),
            ),
          )
              : ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            itemCount: filtered.length,
            itemBuilder: (_, i) => CallSummaryCard(
              call: filtered[i],
              onTap: () => widget.onCallTap(filtered[i]),
            ),
          ),
        ),
      ],
    );
  }
}