import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../theme/app_typography.dart';
import '../theme/theme_palette.dart';
import 'bold_card.dart';

final _num = NumberFormat('#,##0.##');

/// "min_price" -> "Min Price"
String prettyKey(String k) => k
    .split('_')
    .where((w) => w.isNotEmpty)
    .map((w) => w[0].toUpperCase() + w.substring(1))
    .join(' ');

String prettyValue(dynamic v) {
  if (v is num) return _num.format(v);
  if (v is bool) return v ? 'Yes' : 'No';
  if (v is List) return v.join(', ');
  return '$v';
}

String _prettyQuoteSummaryValue(String key, dynamic value) {
  if (key == 'quote_received_at' && value is String) {
    final timestamp = DateTime.tryParse(value);
    if (timestamp != null) {
      return DateFormat('dd MMM, HH:mm').format(timestamp.toLocal());
    }
  }
  return prettyValue(value);
}

String runStatus(String s) {
  final l = s.toLowerCase();
  if (l.contains('stale')) return 'Earlier data';
  if (l == 'success' || l == 'completed' || l == 'ok') return 'Completed';
  if (l.contains('fail') || l == 'error') return 'Failed';
  return l.isEmpty ? 'Unknown' : l[0].toUpperCase() + l.substring(1);
}

Color runStatusColor(BuildContext c, String s) {
  final p = c.palette;
  final l = s.toLowerCase();
  if (l.contains('fail') || l == 'error') return p.bearishText;
  if (l.contains('stale')) return p.warningText;
  return p.bullishText;
}

double? _d(dynamic v) =>
    v is num ? v.toDouble() : (v is String ? double.tryParse(v) : null);

dynamic _pick(Map<String, dynamic> m, List<String> keys) {
  for (final k in keys) {
    if (m[k] != null) return m[k];
  }
  return null;
}

/// One matched instrument / signal, read defensively because the API
/// returns free-form JSON for results and signals.
class ResultRow {
  final String title;
  final double? price, change, volume;
  final String? action;
  final int? qty;
  const ResultRow(this.title, this.price, this.change, this.volume,
      this.action, this.qty);

  factory ResultRow.from(Map<String, dynamic> m) {
    String? title = _pick(m, const [
      'symbol', 'trading_symbol', 'name', 'underlying_symbol'
    ])?.toString();
    title ??= m.values.whereType<String>().firstOrNull ?? 'Result';
    return ResultRow(
      title,
      _d(_pick(m, const ['ltp', 'last_price', 'price', 'close'])),
      _d(_pick(m, const [
        'change_percent', 'percent_change', 'pct_change', 'change_pct'
      ])),
      _d(_pick(m, const ['volume', 'total_volume', 'traded_volume'])),
      _pick(m, const ['action', 'direction', 'side'])?.toString().toUpperCase(),
      _d(_pick(m, const ['quantity', 'qty']))?.toInt(),
    );
  }
}

class InsightCard extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget child;
  const InsightCard(
      {super.key, required this.title, this.subtitle, required this.child});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: BoldCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: AppTypography.titleMedium.copyWith(color: p.textPrimary)),
            if (subtitle != null)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(subtitle!,
                    style: AppTypography.bodySmall
                        .copyWith(color: p.textSecondary)),
              ),
            const SizedBox(height: 14),
            child,
          ],
        ),
      ),
    );
  }
}

class StatTile extends StatelessWidget {
  final String label, value;
  final Color? color;
  const StatTile(this.label, this.value, {super.key, this.color});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Expanded(
      child: Column(
        children: [
          Text(value,
              style: AppTypography.titleMedium
                  .copyWith(color: color ?? p.textPrimary, fontSize: 20)),
          const SizedBox(height: 2),
          Text(label,
              textAlign: TextAlign.center,
              style: AppTypography.labelSmall.copyWith(color: p.textSecondary)),
        ],
      ),
    );
  }
}

class Pill extends StatelessWidget {
  final String text;
  final Color color;
  final IconData? icon;
  const Pill(this.text, this.color, {super.key, this.icon});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: color.withValues(alpha: .12),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: color.withValues(alpha: .35)),
    ),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      if (icon != null) ...[
        Icon(icon, size: 12, color: color),
        const SizedBox(width: 4)
      ],
      Text(text,
          style: AppTypography.labelSmall
              .copyWith(color: color, fontWeight: FontWeight.w700)),
    ]),
  );
}

class FilterChips extends StatelessWidget {
  final List<String> items;
  final int max;
  const FilterChips(this.items, {super.key, this.max = 99});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final shown = items.take(max).toList();
    final extra = items.length - shown.length;
    return Wrap(spacing: 8, runSpacing: 8, children: [
      for (final t in [...shown, if (extra > 0) '+$extra more'])
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: p.elevatedSurface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: p.border),
          ),
          child: Text(t,
              style: AppTypography.labelSmall.copyWith(color: p.textPrimary)),
        ),
    ]);
  }
}

/// Line chart of a series, oldest on the left.
class TrendChart extends StatelessWidget {
  final List<double> values;
  final Color color;
  final String leftLabel, rightLabel;
  const TrendChart(
      {super.key,
        required this.values,
        required this.color,
        required this.leftLabel,
        required this.rightLabel});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final style = AppTypography.labelSmall.copyWith(color: p.textSecondary);
    return Column(children: [
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text('Low ${_num.format(values.reduce(math.min))}', style: style),
        Text('High ${_num.format(values.reduce(math.max))}', style: style),
      ]),
      const SizedBox(height: 6),
      SizedBox(
        height: 110,
        width: double.infinity,
        child: CustomPaint(painter: _TrendPainter(values, color, p.border)),
      ),
      const SizedBox(height: 6),
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [Text(leftLabel, style: style), Text(rightLabel, style: style)]),
    ]);
  }
}

class _TrendPainter extends CustomPainter {
  final List<double> v;
  final Color color, grid;
  _TrendPainter(this.v, this.color, this.grid);

  @override
  void paint(Canvas c, Size s) {
    for (var i = 0; i < 3; i++) {
      final y = (s.height - 1) * i / 2;
      c.drawLine(Offset(0, y), Offset(s.width, y),
          Paint()..color = grid..strokeWidth = 1);
    }
    final lo = v.reduce(math.min), hi = v.reduce(math.max);
    double dy(double x) => hi == lo
        ? s.height / 2
        : s.height - 8 - ((x - lo) / (hi - lo)) * (s.height - 16);
    final pts = [
      for (var i = 0; i < v.length; i++)
        Offset(v.length == 1 ? s.width / 2 : s.width * i / (v.length - 1),
            dy(v[i]))
    ];
    if (pts.length > 1) {
      final line = Path()..moveTo(pts.first.dx, pts.first.dy);
      for (final o in pts.skip(1)) {
        line.lineTo(o.dx, o.dy);
      }
      final fill = Path.from(line)
        ..lineTo(pts.last.dx, s.height)
        ..lineTo(pts.first.dx, s.height)
        ..close();
      c.drawPath(
          fill,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [color.withValues(alpha: .28), color.withValues(alpha: 0)],
            ).createShader(Offset.zero & s));
      c.drawPath(
          line,
          Paint()
            ..color = color
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.4
            ..strokeJoin = StrokeJoin.round);
    }
    c.drawCircle(pts.last, 4.5, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_TrendPainter o) => o.v != v || o.color != color;
}

/// Horizontal bars, green for gains and red for losses.
class MoverBars extends StatelessWidget {
  final List<MapEntry<String, double>> items;
  const MoverBars(this.items, {super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final maxAbs = items.map((e) => e.value.abs()).fold<double>(0, math.max);
    return Column(children: [
      for (final e in items)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Row(children: [
            SizedBox(
              width: 92,
              child: Text(e.key,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.labelSmall.copyWith(color: p.textPrimary)),
            ),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: Stack(children: [
                  Container(height: 12, color: p.elevatedSurface),
                  FractionallySizedBox(
                    widthFactor: maxAbs == 0 ? 0 : e.value.abs() / maxAbs,
                    child: Container(
                        height: 12,
                        color: e.value >= 0 ? p.bullish : p.bearish),
                  ),
                ]),
              ),
            ),
            SizedBox(
              width: 62,
              child: Text('${e.value >= 0 ? '+' : ''}${_num.format(e.value)}%',
                  textAlign: TextAlign.right,
                  style: AppTypography.labelSmall.copyWith(
                      color: e.value >= 0 ? p.bullishText : p.bearishText,
                      fontWeight: FontWeight.w700)),
            ),
          ]),
        ),
    ]);
  }
}

/// Buy vs sell share.
class SplitBar extends StatelessWidget {
  final int buy, sell;
  const SplitBar(this.buy, this.sell, {super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = AppTypography.labelSmall;
    return Column(children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Row(children: [
          if (buy > 0) Expanded(flex: buy, child: Container(height: 14, color: p.bullish)),
          if (sell > 0) Expanded(flex: sell, child: Container(height: 14, color: p.bearish)),
        ]),
      ),
      const SizedBox(height: 8),
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text('Buy $buy', style: t.copyWith(color: p.bullishText)),
        Text('Sell $sell', style: t.copyWith(color: p.bearishText)),
      ]),
    ]);
  }
}

/// One matched instrument or signal, as a compact row.
class ResultTile extends StatelessWidget {
  final ResultRow r;
  const ResultTile(this.r, {super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final up = (r.change ?? 0) >= 0;
    final sub = [
      if (r.volume != null) 'Vol ${NumberFormat.compact().format(r.volume)}',
      if (r.qty != null) 'Qty ${r.qty}',
    ].join('  ·  ');
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: p.elevatedSurface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(children: [
        if (r.action != null) ...[
          Pill(r.action!, r.action == 'SELL' ? p.bearishText : p.bullishText),
          const SizedBox(width: 10),
        ],
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(r.title,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.bodyMedium.copyWith(
                    color: p.textPrimary, fontWeight: FontWeight.w700)),
            if (sub.isNotEmpty)
              Text(sub,
                  style: AppTypography.labelSmall.copyWith(color: p.textSecondary)),
          ]),
        ),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          if (r.price != null)
            Text('₹${_num.format(r.price)}',
                style: AppTypography.bodyMedium.copyWith(color: p.textPrimary)),
          if (r.change != null)
            Text('${up ? '+' : ''}${_num.format(r.change)}%',
                style: AppTypography.labelSmall.copyWith(
                    color: up ? p.bullishText : p.bearishText,
                    fontWeight: FontWeight.w700)),
        ]),
      ]),
    );
  }
}

/// Label / value rows for free-form maps such as quote_summary.
class KeyValueList extends StatelessWidget {
  final Map<String, dynamic> data;
  const KeyValueList(this.data, {super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final rows = data.entries.where((e) => e.value is! Map && e.value != null);
    return Column(children: [
      for (final e in rows)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text(prettyKey(e.key),
                style: AppTypography.bodySmall.copyWith(color: p.textSecondary)),
            Flexible(
              child: Text(_prettyQuoteSummaryValue(e.key, e.value),
                  textAlign: TextAlign.right,
                  style: AppTypography.bodySmall.copyWith(
                      color: p.textPrimary, fontWeight: FontWeight.w600)),
            ),
          ]),
        ),
    ]);
  }
}

class RunHistory extends StatelessWidget {
  /// (time, count, status), newest first.
  final List<(DateTime, int, String)> runs;
  final String countLabel;
  const RunHistory(this.runs, {super.key, required this.countLabel});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final df = DateFormat('dd MMM, HH:mm');
    return Column(children: [
      for (final r in runs.take(10))
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(children: [
            Expanded(
              child: Text(df.format(r.$1.toLocal()),
                  style: AppTypography.bodySmall.copyWith(color: p.textPrimary)),
            ),
            Text('${r.$2} $countLabel',
                style: AppTypography.bodySmall.copyWith(color: p.textSecondary)),
            const SizedBox(width: 10),
            Pill(runStatus(r.$3), runStatusColor(context, r.$3)),
          ]),
        ),
    ]);
  }
}
