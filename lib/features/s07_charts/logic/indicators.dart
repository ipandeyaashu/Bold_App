/// Technical indicators, worked out on the phone from the candles.
/// Every list has the length of its input; null where there is not yet
/// enough history.
library;

import 'dart:math' as math;

import '../../../model/market/market_models.dart';

typedef Series = List<double?>;

Series sma(List<double> v, int period) {
  final out = List<double?>.filled(v.length, null);
  var sum = 0.0;
  for (var i = 0; i < v.length; i++) {
    sum += v[i];
    if (i >= period) sum -= v[i - period];
    if (i >= period - 1) out[i] = sum / period;
  }
  return out;
}

/// Starts from the simple average of the first [period] values.
Series ema(List<double> v, int period) {
  final out = List<double?>.filled(v.length, null);
  if (v.length < period) return out;
  var prev = 0.0;
  for (var i = 0; i < period; i++) {
    prev += v[i];
  }
  prev /= period;
  out[period - 1] = prev;
  final k = 2 / (period + 1);
  for (var i = period; i < v.length; i++) {
    prev = v[i] * k + prev * (1 - k);
    out[i] = prev;
  }
  return out;
}

({Series upper, Series middle, Series lower}) bollinger(
  List<double> v, {
  int period = 20,
  double width = 2,
}) {
  final middle = sma(v, period);
  final upper = List<double?>.filled(v.length, null);
  final lower = List<double?>.filled(v.length, null);
  for (var i = period - 1; i < v.length; i++) {
    final mean = middle[i]!;
    var sq = 0.0;
    for (var j = i - period + 1; j <= i; j++) {
      sq += (v[j] - mean) * (v[j] - mean);
    }
    final sd = math.sqrt(sq / period);
    upper[i] = mean + width * sd;
    lower[i] = mean - width * sd;
  }
  return (upper: upper, middle: middle, lower: lower);
}

/// Volume weighted average price, restarting every day.
Series vwap(List<Candle> c) {
  final out = List<double?>.filled(c.length, null);
  var money = 0.0, volume = 0.0;
  for (var i = 0; i < c.length; i++) {
    final t = c[i].time;
    if (i > 0) {
      final p = c[i - 1].time;
      if (p.year != t.year || p.month != t.month || p.day != t.day) {
        money = 0;
        volume = 0;
      }
    }
    money += (c[i].high + c[i].low + c[i].close) / 3 * c[i].volume;
    volume += c[i].volume;
    if (volume > 0) out[i] = money / volume;
  }
  return out;
}

/// Wilder's RSI.
Series rsi(List<double> v, [int period = 14]) {
  final out = List<double?>.filled(v.length, null);
  if (v.length <= period) return out;
  var gain = 0.0, loss = 0.0;
  for (var i = 1; i < v.length; i++) {
    final d = v[i] - v[i - 1];
    final up = d > 0 ? d : 0.0, down = d < 0 ? -d : 0.0;
    if (i <= period) {
      gain += up / period;
      loss += down / period;
    } else {
      gain = (gain * (period - 1) + up) / period;
      loss = (loss * (period - 1) + down) / period;
    }
    if (i >= period) {
      out[i] = loss == 0
          ? (gain == 0 ? 50 : 100)
          : 100 - 100 / (1 + gain / loss);
    }
  }
  return out;
}

({Series macd, Series signal, Series histogram}) macd(List<double> v) {
  final fast = ema(v, 12), slow = ema(v, 26);
  final line = <double?>[
    for (var i = 0; i < v.length; i++)
      fast[i] == null || slow[i] == null ? null : fast[i]! - slow[i]!,
  ];
  final signal = List<double?>.filled(v.length, null);
  final start = line.indexWhere((e) => e != null);
  if (start >= 0) {
    final s = ema([for (final e in line.skip(start)) e!], 9);
    for (var i = 0; i < s.length; i++) {
      signal[start + i] = s[i];
    }
  }
  return (
    macd: line,
    signal: signal,
    histogram: [
      for (var i = 0; i < v.length; i++)
        line[i] == null || signal[i] == null ? null : line[i]! - signal[i]!,
    ],
  );
}

/// Supertrend line and, per candle, whether the trend is up.
({Series line, List<bool> up}) supertrend(
  List<Candle> c, {
  int period = 10,
  double factor = 3,
}) {
  final line = List<double?>.filled(c.length, null);
  final up = List<bool>.filled(c.length, true);
  var atr = 0.0, upper = 0.0, lower = 0.0;
  for (var i = 0; i < c.length; i++) {
    final tr = i == 0
        ? c[i].high - c[i].low
        : [
            c[i].high - c[i].low,
            (c[i].high - c[i - 1].close).abs(),
            (c[i].low - c[i - 1].close).abs(),
          ].reduce(math.max);
    if (i < period) {
      atr += tr / period;
      if (i < period - 1) continue;
    } else {
      atr = (atr * (period - 1) + tr) / period;
    }
    final mid = (c[i].high + c[i].low) / 2;
    final basicUpper = mid + factor * atr, basicLower = mid - factor * atr;
    final first = i == period - 1;
    final prevClose = i == 0 ? c[i].close : c[i - 1].close;
    upper = first || basicUpper < upper || prevClose > upper
        ? basicUpper
        : upper;
    lower = first || basicLower > lower || prevClose < lower
        ? basicLower
        : lower;
    if (first) {
      up[i] = c[i].close >= mid;
    } else {
      up[i] = up[i - 1] ? c[i].close >= lower : c[i].close > upper;
    }
    line[i] = up[i] ? lower : upper;
  }
  return (line: line, up: up);
}
