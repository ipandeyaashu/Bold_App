/// Price history and company data of one instrument.
/// The JSON shapes are the ones asked for in the API document.
library;

double? _num(dynamic v) =>
    v is num ? v.toDouble() : (v is String ? double.tryParse(v) : null);

Map<String, dynamic> _map(dynamic v) =>
    v is Map ? v.map((k, v) => MapEntry('$k', v)) : <String, dynamic>{};

List<Map<String, dynamic>> _maps(dynamic v) =>
    v is List ? [for (final e in v) if (e is Map) _map(e)] : const [];

class Candle {
  final DateTime time;
  final double open, high, low, close, volume;

  const Candle({
    required this.time,
    required this.open,
    required this.high,
    required this.low,
    required this.close,
    this.volume = 0,
  });

  /// null when a price or the time is missing.
  static Candle? fromJson(Map<String, dynamic> json) {
    final time = DateTime.tryParse('${json['time']}');
    final o = _num(json['open']), h = _num(json['high']);
    final l = _num(json['low']), c = _num(json['close']);
    if (time == null || o == null || h == null || l == null || c == null) {
      return null;
    }
    return Candle(
      time: time.toLocal(),
      open: o,
      high: h,
      low: l,
      close: c,
      volume: _num(json['volume']) ?? 0,
    );
  }
}

/// Ranges under the chart. The server picks the candle size for each.
enum ChartRange {
  d1('1D'),
  w1('1W'),
  m1('1M'),
  m3('3M'),
  m6('6M'),
  y1('1Y'),
  y5('5Y'),
  all('ALL');

  final String apiValue;
  const ChartRange(this.apiValue);
}

class FinancialPoint {
  final String label;

  /// In crore rupees.
  final double revenue, profit;

  const FinancialPoint(this.label, this.revenue, this.profit);
}

class Shareholding {
  final String period;
  final Map<String, double> holders;

  const Shareholding(this.period, this.holders);
}

/// Response of GET /instruments/{id}/overview. Everything except the symbol
/// is optional; a section without data is not shown.
class InstrumentOverview {
  final String symbol, name, exchange;
  final double? ltp, prevClose, open, dayLow, dayHigh, yearLow, yearHigh;
  final double? volume, vwap, lowerCircuit, upperCircuit;

  /// Label → value text, in the order to show.
  final Map<String, String> fundamentals;
  final Map<String, String> about;
  final List<FinancialPoint> quarterly, yearly;
  final List<Shareholding> shareholding;

  const InstrumentOverview({
    required this.symbol,
    required this.name,
    this.exchange = '',
    this.ltp,
    this.prevClose,
    this.open,
    this.dayLow,
    this.dayHigh,
    this.yearLow,
    this.yearHigh,
    this.volume,
    this.vwap,
    this.lowerCircuit,
    this.upperCircuit,
    this.fundamentals = const {},
    this.about = const {},
    this.quarterly = const [],
    this.yearly = const [],
    this.shareholding = const [],
  });

  factory InstrumentOverview.fromJson(Map<String, dynamic> json) {
    final quote = _map(json['quote']);
    final financials = _map(json['financials']);

    Map<String, String> pairs(dynamic v) => {
          for (final e in _maps(v))
            if (e['label'] != null) '${e['label']}': '${e['value'] ?? '--'}',
        };

    List<FinancialPoint> points(dynamic v) => [
          for (final e in _maps(v))
            FinancialPoint('${e['period']}', _num(e['revenue']) ?? 0,
                _num(e['profit']) ?? 0),
        ];

    return InstrumentOverview(
      symbol: '${json['symbol'] ?? ''}',
      name: '${json['name'] ?? json['symbol'] ?? ''}',
      exchange: '${json['exchange'] ?? ''}',
      ltp: _num(quote['ltp']),
      prevClose: _num(quote['prev_close']),
      open: _num(quote['open']),
      dayLow: _num(quote['day_low']),
      dayHigh: _num(quote['day_high']),
      yearLow: _num(quote['year_low']),
      yearHigh: _num(quote['year_high']),
      volume: _num(quote['volume']),
      vwap: _num(quote['vwap']),
      lowerCircuit: _num(quote['lower_circuit']),
      upperCircuit: _num(quote['upper_circuit']),
      fundamentals: pairs(json['fundamentals']),
      about: pairs(json['about']),
      quarterly: points(financials['quarterly']),
      yearly: points(financials['yearly']),
      shareholding: [
        for (final e in _maps(json['shareholding']))
          Shareholding('${e['period']}', {
            for (final h in _maps(e['holders']))
              '${h['label']}': _num(h['percent']) ?? 0,
          }),
      ],
    );
  }
}
