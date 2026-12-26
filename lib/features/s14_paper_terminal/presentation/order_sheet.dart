import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show NumberFormat;

import '../../../core/theme/app_typography.dart';
import '../../../core/theme/theme_palette.dart';
import '../../../core/widgets/bold_button.dart';
import '../../../core/widgets/top_snackbar.dart';
import '../../../model/watchlist/watchlist_models.dart';
import '../../s07_charts/providers/market_provider.dart';
import '../logic/paper_engine.dart';
import '../providers/paper_provider.dart';

final paperMoney = NumberFormat.currency(locale: 'en_IN', symbol: '₹');

/// Opens the Buy / Sell ticket for [item].
Future<void> showOrderSheet(
  BuildContext context,
  WatchInstrument item, {
  required bool isBuy,
}) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: context.palette.surface,
      builder: (_) => _OrderSheet(item: item, isBuy: isBuy),
    );

class _OrderSheet extends ConsumerStatefulWidget {
  const _OrderSheet({required this.item, required this.isBuy});

  final WatchInstrument item;
  final bool isBuy;

  @override
  ConsumerState<_OrderSheet> createState() => _OrderSheetState();
}

class _OrderSheetState extends ConsumerState<_OrderSheet> {
  late bool _isBuy = widget.isBuy;
  bool _limit = false;
  final _quantity = TextEditingController(text: '1');
  final _price = TextEditingController();
  String? _problem;

  @override
  void dispose() {
    _quantity.dispose();
    _price.dispose();
    super.dispose();
  }

  void _submit(double market) {
    final quantity = int.tryParse(_quantity.text) ?? 0;
    final limit = _limit ? double.tryParse(_price.text) ?? 0 : null;
    final problem = ref.read(paperProvider.notifier).place(
          instrumentId: widget.item.instrumentId,
          symbol: widget.item.symbol,
          isBuy: _isBuy,
          quantity: quantity,
          marketPrice: market,
          limitPrice: limit,
        );
    if (problem != null) {
      setState(() => _problem = problem);
      return;
    }
    // Ids are placing times, so the largest one is this order.
    final status = ref
        .read(paperProvider)
        .orders
        .reduce((a, b) => int.parse(a.id) > int.parse(b.id) ? a : b)
        .status;
    TopSnackBar.show(
      context,
      status == OrderStatus.executed
          ? 'Paper order executed.'
          : 'Paper limit order is waiting.',
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final id = widget.item.instrumentId;
    final account = ref.watch(paperProvider);
    final market = ref.watch(overviewProvider(id)).value?.ltp ??
        ref.watch(watchedInstrumentProvider(id))?.price ??
        widget.item.price ??
        0;
    final quantity = int.tryParse(_quantity.text) ?? 0;
    final price =
        _limit ? double.tryParse(_price.text) ?? 0 : market.toDouble();

    Widget line(String label, String value) => Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label,
                  style: AppTypography.bodySmall
                      .copyWith(color: palette.textSecondary)),
              Text(value,
                  style: AppTypography.tabularFigures
                      .copyWith(color: palette.textPrimary)),
            ],
          ),
        );

    InputDecoration field(String label) => InputDecoration(
          labelText: label,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        );

    return Padding(
      padding: EdgeInsets.fromLTRB(
          20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('${widget.item.symbol}  ·  ${paperMoney.format(market)}',
                style: AppTypography.titleMedium
                    .copyWith(color: palette.textPrimary)),
            const SizedBox(height: 14),
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: true, label: Text('Buy')),
                ButtonSegment(value: false, label: Text('Sell')),
              ],
              selected: {_isBuy},
              onSelectionChanged: (s) => setState(() {
                _isBuy = s.first;
                _problem = null;
              }),
            ),
            const SizedBox(height: 10),
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: false, label: Text('Market')),
                ButtonSegment(value: true, label: Text('Limit')),
              ],
              selected: {_limit},
              onSelectionChanged: (s) => setState(() {
                _limit = s.first;
                _problem = null;
              }),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _quantity,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(7),
              ],
              decoration: field('Quantity (shares)'),
              onChanged: (_) => setState(() => _problem = null),
            ),
            if (_limit) ...[
              const SizedBox(height: 12),
              TextField(
                controller: _price,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(
                      RegExp(r'^\d*\.?\d{0,2}')),
                ],
                decoration: field('Limit price (₹)'),
                onChanged: (_) => setState(() => _problem = null),
              ),
            ],
            const SizedBox(height: 8),
            line('Order value', paperMoney.format(quantity * price)),
            line('Available virtual cash',
                paperMoney.format(account.availableCash)),
            line('Shares you can sell', '${account.sellable(id)}'),
            if (_problem != null) ...[
              const SizedBox(height: 10),
              Text(_problem!,
                  style: AppTypography.bodySmall
                      .copyWith(color: palette.bearishText)),
            ],
            const SizedBox(height: 16),
            BoldButton(
              text: _isBuy ? 'Place paper BUY' : 'Place paper SELL',
              variant: _isBuy
                  ? BoldButtonVariant.primary
                  : BoldButtonVariant.danger,
              onPressed: () => _submit(market.toDouble()),
            ),
            const SizedBox(height: 8),
            Text('Practice money only. No real order is sent.',
                textAlign: TextAlign.center,
                style: AppTypography.bodySmall
                    .copyWith(color: palette.textSecondary)),
          ],
        ),
      ),
    );
  }
}
