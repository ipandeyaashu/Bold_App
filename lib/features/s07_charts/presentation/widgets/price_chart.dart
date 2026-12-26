import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat;

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/theme_palette.dart';
import '../../../../model/market/market_models.dart';
import '../../logic/indicators.dart';

enum Indicator {
  sma20('SMA 20', true),
  ema20('EMA 20', true),
  ema50('EMA 50', true),
  bollinger('Bollinger Bands (20, 2)', true),
  vwap('VWAP', true),
  supertrend('Supertrend (10, 3)', true),
  volume('Volume', false),
  rsi('RSI (14)', false),
  macd('MACD (12, 26, 9)', false);

  final String label;

  /// Drawn on the price itself rather than in its own strip below.
  final bool overlay;
  const Indicator(this.label, this.overlay);

  Color get color => switch (this) {
        Indicator.sma20 => AppColors.accentBlue,
        Indicator.ema20 => AppColors.planSegment,
        Indicator.ema50 => AppColors.warningTextLight,
        Indicator.bollinger => AppColors.planBlue,
        Indicator.vwap => AppColors.planBrown,
        Indicator.supertrend => AppColors.planTeal,
        Indicator.volume => AppColors.lightDisabledText,
        Indicator.rsi => AppColors.planSegment,
        Indicator.macd => AppColors.accentBlue,
      };
}

/// One line on the chart, over the whole history.
class _Line {
  const _Line(this.values, this.color);
  final Series values;
  final Color color;
}

/// Price chart. Pinch to zoom, drag to move back in time, long press to read
/// a candle.
class PriceChart extends StatefulWidget {
  const PriceChart({
    super.key,
    required this.candles,
    required this.candlesticks,
    required this.indicators,
    required this.intraday,
    this.prevClose,
  });

  final List<Candle> candles;
  final bool candlesticks;
  final Set<Indicator> indicators;
  final bool intraday;

  /// Shown as a dashed line.
  final double? prevClose;

  @override
  State<PriceChart> createState() => _PriceChartState();
}

class _PriceChartState extends State<PriceChart> {
  static const _minVisible = 20;

  int? _visible; // null = everything
  double _offset = 0; // candles hidden on the right
  int _startVisible = 0;
  int? _cursor;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final all = widget.candles;
    final count = math.min(_visible ?? all.length, all.length);
    final end = all.length - _offset.round().clamp(0, all.length - count);
    final start = end - count;
    final cursor = _cursor?.clamp(start, end - 1);
    final read = cursor == null ? null : all[cursor];

    final closes = [for (final c in all) c.close];
    final lines = <_Line>[];
    ({Series line, List<bool> up})? trend;
    for (final i in widget.indicators) {
      switch (i) {
        case Indicator.sma20:
          lines.add(_Line(sma(closes, 20), i.color));
        case Indicator.ema20:
          lines.add(_Line(ema(closes, 20), i.color));
        case Indicator.ema50:
          lines.add(_Line(ema(closes, 50), i.color));
        case Indicator.bollinger:
          final b = bollinger(closes);
          lines.addAll([
            _Line(b.upper, i.color),
            _Line(b.middle, i.color.withAlpha(110)),
            _Line(b.lower, i.color),
          ]);
        case Indicator.vwap:
          if (widget.intraday) lines.add(_Line(vwap(all), i.color));
        case Indicator.supertrend:
          trend = supertrend(all);
        case Indicator.volume:
        case Indicator.rsi:
        case Indicator.macd:
          break;
      }
    }

    final date = DateFormat(widget.intraday ? 'd MMM, h:mm a' : 'd MMM yyyy');
    final small =
        AppTypography.labelSmall.copyWith(color: palette.textSecondary);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 18,
          child: read == null
              ? null
              : FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '${date.format(read.time)}   '
                    'O ${read.open.toStringAsFixed(2)}  '
                    'H ${read.high.toStringAsFixed(2)}  '
                    'L ${read.low.toStringAsFixed(2)}  '
                    'C ${read.close.toStringAsFixed(2)}',
                    style: small,
                  ),
                ),
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, box) {
              final step = box.maxWidth / count;
              void point(Offset at) => setState(() => _cursor =
                  (start + (at.dx / step).floor()).clamp(start, end - 1));
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onScaleStart: (_) => _startVisible = count,
                onScaleUpdate: (d) => setState(() {
                  _cursor = null;
                  if (d.pointerCount > 1) {
                    final low = math.min(_minVisible, all.length);
                    _visible = (_startVisible / d.horizontalScale)
                        .round()
                        .clamp(low, all.length);
                  } else {
                    _offset = (_offset + d.focalPointDelta.dx / step)
                        .clamp(0.0, (all.length - count).toDouble());
                  }
                }),
                onDoubleTap: () => setState(() {
                  _visible = null;
                  _offset = 0;
                }),
                onLongPressStart: (d) => point(d.localPosition),
                onLongPressMoveUpdate: (d) => point(d.localPosition),
                onLongPressEnd: (_) => setState(() => _cursor = null),
                child: CustomPaint(
                  size: Size(box.maxWidth, box.maxHeight),
                  painter: _ChartPainter(
                    candles: all,
                    start: start,
                    end: end,
                    candlesticks: widget.candlesticks,
                    lines: lines,
                    trend: trend,
                    panes: [
                      for (final i in Indicator.values)
                        if (!i.overlay && widget.indicators.contains(i)) i,
                    ],
                    prevClose: widget.prevClose,
                    cursor: cursor,
                    palette: palette,
                    labelStyle: small,
                  ),
                ),
              );
            },
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(date.format(all[start].time), style: small),
            Text(date.format(all[end - 1].time), style: small),
          ],
        ),
      ],
    );
  }
}

class _ChartPainter extends CustomPainter {
  _ChartPainter({
    required this.candles,
    required this.start,
    required this.end,
    required this.candlesticks,
    required this.lines,
    required this.trend,
    required this.panes,
    required this.prevClose,
    required this.cursor,
    required this.palette,
    required this.labelStyle,
  });

  final List<Candle> candles;
  final int start, end;
  final bool candlesticks;
  final List<_Line> lines;
  final ({Series line, List<bool> up})? trend;
  final List<Indicator> panes;
  final double? prevClose;
  final int? cursor;
  final AppPalette palette;
  final TextStyle labelStyle;

  double _step = 0;
  double _x(int i) => (i - start + 0.5) * _step;

  static Paint _stroke(Color color, [double width = 1.4]) => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeJoin = StrokeJoin.round;

  void _label(Canvas canvas, String text, Offset at, Color color) {
    final p = TextPainter(
      text: TextSpan(text: text, style: labelStyle.copyWith(color: color)),
      textDirection: TextDirection.ltr,
    )..layout();
    p.paint(canvas, at);
  }

  void _series(Canvas canvas, Series v, double Function(double) y, Paint p) {
    final path = Path();
    var drawing = false;
    for (var i = start; i < end; i++) {
      final value = v[i];
      if (value == null) {
        drawing = false;
        continue;
      }
      drawing
          ? path.lineTo(_x(i), y(value))
          : path.moveTo(_x(i), y(value));
      drawing = true;
    }
    canvas.drawPath(path, p);
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (end - start < 1) return;
    _step = size.width / (end - start);
    final paneHeight = panes.isEmpty
        ? 0.0
        : math.min(72.0, size.height * 0.5 / panes.length);
    final priceHeight = size.height - paneHeight * panes.length;

    _paintPrice(canvas, Size(size.width, priceHeight));
    var top = priceHeight;
    for (final pane in panes) {
      canvas.drawLine(Offset(0, top), Offset(size.width, top),
          _stroke(palette.border, 1));
      _paintPane(canvas, pane, top + 16, top + paneHeight - 2, size.width);
      top += paneHeight;
    }

    final c = cursor;
    if (c != null) {
      final paint = _stroke(palette.textSecondary, 1);
      canvas.drawLine(Offset(_x(c), 0), Offset(_x(c), size.height), paint);
      canvas.drawCircle(Offset(_x(c), _priceY(candles[c].close)), 3.5,
          Paint()..color = palette.textPrimary);
    }
  }

  late double Function(double) _priceY;

  void _paintPrice(Canvas canvas, Size size) {
    var low = double.infinity, high = -double.infinity;
    void include(double? v) {
      if (v == null) return;
      low = math.min(low, v);
      high = math.max(high, v);
    }

    for (var i = start; i < end; i++) {
      include(candlesticks ? candles[i].low : candles[i].close);
      include(candlesticks ? candles[i].high : candles[i].close);
      for (final l in lines) {
        include(l.values[i]);
      }
      include(trend?.line[i]);
    }
    include(prevClose);
    final range = high == low ? 1.0 : high - low;
    double y(double v) => 14 + (size.height - 28) * (high - v) / range;
    _priceY = y;

    final close = prevClose;
    if (close != null) {
      final paint = _stroke(palette.textDisabled, 1);
      for (var x = 0.0; x < size.width; x += 8) {
        canvas.drawLine(Offset(x, y(close)), Offset(x + 3, y(close)), paint);
      }
    }

    final rising = candles[end - 1].close >= (prevClose ?? candles[start].open);
    final trendColor = rising ? palette.bullishText : palette.bearishText;

    if (candlesticks) {
      final body = math.max(1.0, _step * 0.65);
      for (var i = start; i < end; i++) {
        final c = candles[i];
        final color =
            c.close >= c.open ? palette.bullishText : palette.bearishText;
        canvas.drawLine(Offset(_x(i), y(c.high)), Offset(_x(i), y(c.low)),
            _stroke(color, 1));
        final a = y(math.max(c.open, c.close));
        final b = y(math.min(c.open, c.close));
        canvas.drawRect(
          Rect.fromLTRB(
              _x(i) - body / 2, a, _x(i) + body / 2, math.max(b, a + 1)),
          Paint()..color = color,
        );
      }
    } else {
      _series(canvas, [for (final c in candles) c.close], y,
          _stroke(trendColor, 1.8));
    }

    for (final l in lines) {
      _series(canvas, l.values, y, _stroke(l.color));
    }

    final t = trend;
    if (t != null) {
      for (var i = start + 1; i < end; i++) {
        final a = t.line[i - 1], b = t.line[i];
        // No joining line where the trend flips.
        if (a == null || b == null || t.up[i] != t.up[i - 1]) continue;
        canvas.drawLine(
          Offset(_x(i - 1), y(a)),
          Offset(_x(i), y(b)),
          _stroke(t.up[i] ? palette.bullishText : palette.bearishText, 2),
        );
      }
    }

    _label(canvas, high.toStringAsFixed(2), Offset.zero, palette.textSecondary);
    _label(canvas, low.toStringAsFixed(2), Offset(0, size.height - 14),
        palette.textSecondary);
  }

  void _paintPane(
      Canvas canvas, Indicator pane, double top, double bottom, double width) {
    _label(canvas, pane.label, Offset(0, top - 14), palette.textSecondary);
    final height = bottom - top;
    final bar = math.max(1.0, _step * 0.65);

    switch (pane) {
      case Indicator.volume:
        var max = 0.0;
        for (var i = start; i < end; i++) {
          max = math.max(max, candles[i].volume);
        }
        if (max == 0) return;
        for (var i = start; i < end; i++) {
          final c = candles[i];
          canvas.drawRect(
            Rect.fromLTRB(_x(i) - bar / 2, bottom - height * c.volume / max,
                _x(i) + bar / 2, bottom),
            Paint()
              ..color = (c.close >= c.open ? palette.bullish : palette.bearish)
                  .withAlpha(130),
          );
        }
      case Indicator.rsi:
        double y(double v) => bottom - height * v / 100;
        for (final level in [30.0, 70.0]) {
          canvas.drawLine(Offset(0, y(level)), Offset(width, y(level)),
              _stroke(palette.border, 1));
        }
        _series(canvas, rsi([for (final c in candles) c.close]), y,
            _stroke(pane.color));
      case Indicator.macd:
        final m = macd([for (final c in candles) c.close]);
        var max = 0.0;
        for (var i = start; i < end; i++) {
          for (final v in [m.macd[i], m.signal[i], m.histogram[i]]) {
            if (v != null) max = math.max(max, v.abs());
          }
        }
        if (max == 0) return;
        double y(double v) => top + height / 2 - height / 2 * v / max;
        for (var i = start; i < end; i++) {
          final h = m.histogram[i];
          if (h == null) continue;
          canvas.drawRect(
            Rect.fromPoints(
                Offset(_x(i) - bar / 2, y(0)), Offset(_x(i) + bar / 2, y(h))),
            Paint()
              ..color =
                  (h >= 0 ? palette.bullish : palette.bearish).withAlpha(130),
          );
        }
        _series(canvas, m.macd, y, _stroke(pane.color));
        _series(canvas, m.signal, y, _stroke(palette.warningText));
      default:
        break;
    }
  }

  // Everything is rebuilt by the parent only when something changed.
  @override
  bool shouldRepaint(_ChartPainter old) => true;
}
