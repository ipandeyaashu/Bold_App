import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/theme_palette.dart';
import '../../../../core/widgets/bold_card.dart';
import '../../../../core/widgets/gradient_background.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../../model/calls/call_models.dart';
import '../../providers/calls_provider.dart';
import '../../../../core/theme/app_colors.dart';

/// Call Detail screen (S15) showing rationale, time horizon, legs, and instrument lookup.
class CallDetailScreen extends StatelessWidget {
  final CallModel call;

  const CallDetailScreen({super.key, required this.call});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final df = DateFormat('dd MMM yyyy, HH:mm');
    final isPositive = (call.pnl ?? 0) >= 0;
    final pnlColor = isPositive ? palette.bullishText : palette.bearishText;

    return Scaffold(
      appBar: AppBar(
        flexibleSpace: const GradientHeaderBackground(),
        backgroundColor: AppColors.transparent,
        foregroundColor: palette.onGradient,
        title: Text(call.symbol),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          BoldCard(
            elevated: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        call.strategy,
                        style: AppTypography.titleMedium.copyWith(
                          color: palette.textPrimary,
                        ),
                      ),
                    ),
                    switch (call.sentiment) {
                      CallSentiment.bullish => StatusBadge.bullish('BULLISH'),
                      CallSentiment.bearish => StatusBadge.bearish('BEARISH'),
                      CallSentiment.neutral => StatusBadge.neutral('NEUTRAL'),
                    },
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _infoCol(
                      context,
                      'Status',
                      call.status.label.toUpperCase(),
                      call.status == CallStatus.live
                          ? palette.bullishText
                          : palette.textSecondary,
                    ),
                    _infoCol(
                      context,
                      'P&L',
                      call.pnl == null
                          ? '—'
                          : '${call.pnl! >= 0 ? '+' : '-'}₹${call.pnl!.abs().toStringAsFixed(0)}',
                      pnlColor,
                    ),
                    _infoCol(
                      context,
                      'Return',
                      call.returnPct == null
                          ? '—'
                          : '${call.returnPct! >= 0 ? '+' : ''}${call.returnPct!.toStringAsFixed(2)}%',
                      pnlColor,
                    ),
                  ],
                ),
                Divider(height: 24, color: palette.divider),
                _metaRow(context, 'Time horizon', call.timeHorizon ?? '—'),
                const SizedBox(height: 6),
                _metaRow(context, 'Source', call.source),
                const SizedBox(height: 6),
                _metaRow(
                  context,
                  'Recommended',
                  df.format(call.recommendedAt),
                ),
                if (call.priceUpdatedAt != null) ...[
                  const SizedBox(height: 6),
                  _metaRow(
                    context,
                    'Last price update',
                    df.format(call.priceUpdatedAt!),
                  ),
                ],
                if (call.exitedAt != null) ...[
                  const SizedBox(height: 6),
                  _metaRow(context, 'Exited at', df.format(call.exitedAt!)),
                ],
              ],
            ),
          ),
          if (call.rationale != null && call.rationale!.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              'Rationale',
              style: AppTypography.titleMedium.copyWith(
                color: palette.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            BoldCard(
              child: Text(
                call.rationale!,
                style: AppTypography.bodyMedium.copyWith(
                  color: palette.textSecondary,
                  height: 1.5,
                ),
              ),
            ),
          ],
          const SizedBox(height: 16),
          Text(
            'Legs (${call.legs.length})',
            style: AppTypography.titleMedium.copyWith(
              color: palette.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          for (final leg in call.legs) ...[
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: BoldCard(
                onTap: () => _showInstrumentSheet(context, leg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            leg.action == 'BUY'
                                ? StatusBadge.bullish('BUY')
                                : StatusBadge.bearish('SELL'),
                            const SizedBox(width: 8),
                            Text(
                              leg.instrumentType,
                              style: AppTypography.titleMedium.copyWith(
                                color: palette.textPrimary,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                        Text(
                          'Instrument →',
                          style: AppTypography.labelSmall.copyWith(
                            color: palette.bullishText,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    if (leg.expiryDate != null || leg.strikePrice != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        [
                          if (leg.expiryDate != null) 'Exp ${leg.expiryDate}',
                          if (leg.strikePrice != null)
                            'Strike ${leg.strikePrice!.toStringAsFixed(0)}',
                          if (leg.optionType != null) leg.optionType!,
                        ].join(' · '),
                        style: AppTypography.bodySmall.copyWith(
                          color: palette.textSecondary,
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _priceCol(
                          context,
                          'Entry',
                          '₹${leg.entryPrice.toStringAsFixed(2)}',
                        ),
                        _priceCol(
                          context,
                          'Target',
                          leg.targetPrice == null
                              ? '—'
                              : '₹${leg.targetPrice!.toStringAsFixed(2)}',
                          color: palette.bullishText,
                        ),
                        _priceCol(
                          context,
                          'Stop Loss',
                          leg.stopLoss == null
                              ? '—'
                              : '₹${leg.stopLoss!.toStringAsFixed(2)}',
                          color: palette.bearishText,
                        ),
                        _priceCol(
                          context,
                          call.status == CallStatus.exited ? 'Exit' : 'Current',
                          (call.status == CallStatus.exited
                              ? leg.exitPrice
                              : leg.currentPrice) ==
                              null
                              ? '—'
                              : '₹${(call.status == CallStatus.exited ? leg.exitPrice : leg.currentPrice)!.toStringAsFixed(2)}',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _infoCol(
      BuildContext context,
      String label,
      String value,
      Color color,
      ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTypography.labelSmall),
        const SizedBox(height: 2),
        Text(
          value,
          style: AppTypography.tabularFigures.copyWith(
            color: color,
            fontSize: 15,
          ),
        ),
      ],
    );
  }

  Widget _priceCol(
      BuildContext context,
      String label,
      String value, {
        Color? color,
      }) {
    final palette = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTypography.labelSmall),
        const SizedBox(height: 2),
        Text(
          value,
          style: AppTypography.tabularFigures.copyWith(
            fontSize: 12.5,
            color: color ?? palette.textPrimary,
          ),
        ),
      ],
    );
  }

  Widget _metaRow(BuildContext context, String label, String value) {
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
          style: AppTypography.bodySmall.copyWith(
            color: palette.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  void _showInstrumentSheet(BuildContext context, CallLegModel leg) {
    final palette = context.palette;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: palette.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _InstrumentSheetContent(instrumentId: leg.instrumentId),
    );
  }
}

class _InstrumentSheetContent extends ConsumerWidget {
  final String instrumentId;
  const _InstrumentSheetContent({required this.instrumentId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.palette;
    final asyncDetail = ref.watch(instrumentDetailProvider(instrumentId));

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
        child: asyncDetail.when(
          loading: () => const SizedBox(
            height: 140,
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (e, _) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '$e',
                style: AppTypography.bodyMedium.copyWith(
                  color: palette.bearishText,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () =>
                    ref.invalidate(instrumentDetailProvider(instrumentId)),
                child: const Text('Retry'),
              ),
            ],
          ),
          data: (detail) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      detail.tradingSymbol,
                      style: AppTypography.titleLarge.copyWith(
                        color: palette.textPrimary,
                      ),
                    ),
                  ),
                  detail.isActive
                      ? StatusBadge.bullish('ACTIVE')
                      : StatusBadge.neutral('INACTIVE'),
                ],
              ),
              if (detail.name != null) ...[
                const SizedBox(height: 4),
                Text(
                  detail.name!,
                  style: AppTypography.bodySmall.copyWith(
                    color: palette.textSecondary,
                  ),
                ),
              ],
              Divider(height: 24, color: palette.divider),
              _sheetRow(context, 'Exchange', detail.exchange),
              _sheetRow(context, 'Symbol', detail.symbol),
              _sheetRow(context, 'Segment', detail.segment),
              _sheetRow(context, 'Instrument Type', detail.instrumentType),
              _sheetRow(context, 'Lot Size', '${detail.lotSize}'),
              _sheetRow(context, 'Tick Size', detail.tickSize),
              if (detail.underlyingSymbol != null)
                _sheetRow(context, 'Underlying', detail.underlyingSymbol!),
              if (detail.expiryDate != null)
                _sheetRow(context, 'Expiry', detail.expiryDate!),
              if (detail.strikePrice != null)
                _sheetRow(context, 'Strike', detail.strikePrice!),
              if (detail.optionType != null)
                _sheetRow(context, 'Option Type', detail.optionType!),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sheetRow(BuildContext context, String label, String value) {
    final palette = context.palette;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: AppTypography.bodySmall.copyWith(
              color: palette.textSecondary,
            ),
          ),
          Text(
            value,
            style: AppTypography.bodyMedium.copyWith(
              color: palette.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}