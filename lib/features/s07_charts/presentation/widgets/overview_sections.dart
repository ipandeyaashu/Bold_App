import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show NumberFormat;

import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/theme_palette.dart';
import '../../../../model/market/market_models.dart';

final _number = NumberFormat.decimalPatternDigits(
    locale: 'en_IN', decimalDigits: 2);
final _whole = NumberFormat.decimalPattern('en_IN');

/// Performance, fundamentals, financials, company and shareholding.
/// A section without data is left out.
class OverviewSections extends StatelessWidget {
  const OverviewSections({super.key, required this.data, required this.ltp});

  final InstrumentOverview data;
  final double? ltp;

  @override
  Widget build(BuildContext context) {
    final stats = <String, String>{
      if (data.open != null) 'Open': _number.format(data.open),
      if (data.prevClose != null)
        'Prev. close': _number.format(data.prevClose),
      if (data.volume != null) 'Volume': _whole.format(data.volume),
      if (data.lowerCircuit != null)
        'Lower circuit': _number.format(data.lowerCircuit),
      if (data.upperCircuit != null)
        'Upper circuit': _number.format(data.upperCircuit),
      if (data.vwap != null) 'VWAP': _number.format(data.vwap),
    };
    final hasDay = data.dayLow != null && data.dayHigh != null;
    final hasYear = data.yearLow != null && data.yearHigh != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (hasDay || hasYear || stats.isNotEmpty)
          _Section('Performance', [
            if (hasDay)
              _RangeBar("Today's low", "Today's high", data.dayLow!,
                  data.dayHigh!, ltp),
            if (hasYear)
              _RangeBar('52 week low', '52 week high', data.yearLow!,
                  data.yearHigh!, ltp),
            _Grid(stats, columns: 3),
          ]),
        if (data.fundamentals.isNotEmpty)
          _Section('Fundamentals', [_Grid(data.fundamentals, columns: 2)]),
        if (data.quarterly.isNotEmpty || data.yearly.isNotEmpty)
          _Section('Financial performance', [
            _Financials(quarterly: data.quarterly, yearly: data.yearly),
          ]),
        if (data.about.isNotEmpty)
          _Section('About company', [_Grid(data.about, columns: 1)]),
        if (data.shareholding.isNotEmpty)
          _Section('Shareholding pattern', [_Holders(data.shareholding)]),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.title, this.children);

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title,
                style: AppTypography.titleMedium
                    .copyWith(color: context.palette.textPrimary)),
            const SizedBox(height: 14),
            ...children,
            const SizedBox(height: 12),
            Divider(height: 1, color: context.palette.divider),
          ],
        ),
      );
}

class _RangeBar extends StatelessWidget {
  const _RangeBar(
      this.lowLabel, this.highLabel, this.low, this.high, this.value);

  final String lowLabel, highLabel;
  final double low, high;
  final double? value;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    Widget end(String label, double v, CrossAxisAlignment align) => Column(
          crossAxisAlignment: align,
          children: [
            Text(label,
                style: AppTypography.bodySmall
                    .copyWith(color: palette.textSecondary)),
            Text(_number.format(v),
                style: AppTypography.tabularFigures
                    .copyWith(color: palette.textPrimary)),
          ],
        );
    final at = value == null || high <= low
        ? null
        : ((value! - low) / (high - low)).clamp(0.0, 1.0);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              end(lowLabel, low, CrossAxisAlignment.start),
              end(highLabel, high, CrossAxisAlignment.end),
            ],
          ),
          const SizedBox(height: 8),
          Container(height: 4, color: palette.border),
          if (at != null)
            Align(
              alignment: Alignment(at * 2 - 1, 0),
              child: Icon(Icons.arrow_drop_up_rounded,
                  color: palette.textPrimary),
            ),
        ],
      ),
    );
  }
}

class _Grid extends StatelessWidget {
  const _Grid(this.values, {required this.columns});

  final Map<String, String> values;
  final int columns;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return LayoutBuilder(
      builder: (context, box) => Wrap(
        spacing: 16,
        runSpacing: 14,
        children: [
          for (final e in values.entries)
            SizedBox(
              width: (box.maxWidth - 16 * (columns - 1)) / columns,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(e.key,
                      style: AppTypography.bodySmall
                          .copyWith(color: palette.textSecondary)),
                  Text(e.value,
                      style: AppTypography.tabularFigures
                          .copyWith(color: palette.textPrimary)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Financials extends StatefulWidget {
  const _Financials({required this.quarterly, required this.yearly});

  final List<FinancialPoint> quarterly, yearly;

  @override
  State<_Financials> createState() => _FinancialsState();
}

class _FinancialsState extends State<_Financials> {
  bool _yearly = true;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final wanted = _yearly ? widget.yearly : widget.quarterly;
    final points = wanted.isNotEmpty
        ? wanted
        : (_yearly ? widget.quarterly : widget.yearly);
    var top = 0.0, bottom = 0.0;
    for (final p in points) {
      top = math.max(top, math.max(p.revenue, p.profit));
      bottom = math.min(bottom, math.min(p.revenue, p.profit));
    }
    final scale = 120 / math.max(1.0, top - bottom);
    final small =
        AppTypography.labelSmall.copyWith(color: palette.textSecondary);

    Widget bar(double v, Color color) => Positioned(
          left: 0,
          right: 0,
          top: (top - math.max(v, 0)) * scale,
          height: math.max(1.0, v.abs() * scale),
          child: ColoredBox(color: color),
        );

    return Column(
      children: [
        Row(
          children: [
            for (final (label, yearly) in [
              ('Quarterly', false),
              ('Yearly', true),
            ])
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(label),
                  selected: _yearly == yearly,
                  onSelected: (_) => setState(() => _yearly = yearly),
                ),
              ),
            const Spacer(),
            Text('₹ Cr:  revenue | profit', style: small),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            for (final p in points)
              Expanded(
                child: Column(
                  children: [
                    Text(
                        '${_whole.format(p.revenue)} | '
                        '${_whole.format(p.profit)}',
                        maxLines: 1,
                        style: small),
                    const SizedBox(height: 4),
                    SizedBox(
                      height: 120,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (final (v, color) in [
                            (p.revenue, palette.textDisabled),
                            (
                              p.profit,
                              p.profit >= 0 ? palette.bullish : palette.bearish
                            ),
                          ])
                            SizedBox(
                              width: 14,
                              height: 120,
                              child: Stack(children: [bar(v, color)]),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(p.label, style: small),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _Holders extends StatefulWidget {
  const _Holders(this.periods);

  final List<Shareholding> periods;

  @override
  State<_Holders> createState() => _HoldersState();
}

class _HoldersState extends State<_Holders> {
  int? _index;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final last = widget.periods.length - 1;
    final index = math.min(_index ?? last, last);
    final style =
        AppTypography.bodySmall.copyWith(color: palette.textPrimary);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          children: [
            for (var i = 0; i <= last; i++)
              ChoiceChip(
                label: Text(widget.periods[i].period),
                selected: i == index,
                onSelected: (_) => setState(() => _index = i),
              ),
          ],
        ),
        for (final e in widget.periods[index].holders.entries)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Row(
              children: [
                SizedBox(width: 90, child: Text(e.key, style: style)),
                Expanded(
                  child: LinearProgressIndicator(
                    value: (e.value / 100).clamp(0.0, 1.0),
                    minHeight: 6,
                    color: palette.bullishText,
                    backgroundColor: palette.border,
                  ),
                ),
                SizedBox(
                  width: 64,
                  child: Text('${e.value.toStringAsFixed(2)}%',
                      textAlign: TextAlign.end, style: style),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
