/// Watchlist models. Field names are ASSUMED until the API doc is confirmed.
library;

double? _num(dynamic v) => v is num ? v.toDouble() : double.tryParse('$v');

class Watchlist {
  final String id;
  final String name;
  final List<WatchInstrument> items;

  const Watchlist({
    required this.id,
    required this.name,
    this.items = const [],
  });

  factory Watchlist.fromJson(Map<String, dynamic> json) => Watchlist(
    id: '${json['id']}',
    name: '${json['name'] ?? ''}',
    items: [
      if (json['items'] is List)
        for (final i in json['items'] as List)
          if (i is Map<String, dynamic>) WatchInstrument.fromJson(i),
    ],
  );

  /// "Aashu's Watchlist" → "AW".
  String get initials => name
      .trim()
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty)
      .take(2)
      .map((w) => w[0].toUpperCase())
      .join();

  bool contains(String instrumentId) =>
      items.any((i) => i.instrumentId == instrumentId);
}

class WatchInstrument {
  final String instrumentId;
  final String symbol;
  final String name;
  final double? price;
  final double? change;
  final double? changePct;
  final List<double> sparkline;

  const WatchInstrument({
    required this.instrumentId,
    required this.symbol,
    required this.name,
    this.price,
    this.change,
    this.changePct,
    this.sparkline = const [],
  });

  factory WatchInstrument.fromJson(Map<String, dynamic> json) {
    final symbol = '${json['symbol'] ?? ''}';
    return WatchInstrument(
      instrumentId: '${json['instrument_id'] ?? json['id']}',
      symbol: symbol,
      name: '${json['name'] ?? symbol}',
      price: _num(json['ltp']),
      change: _num(json['change']),
      changePct: _num(json['change_pct']),
      sparkline: [
        if (json['sparkline'] is List)
          for (final v in json['sparkline'] as List)
            if (v is num) v.toDouble(),
      ],
    );
  }

  Map<String, dynamic> toJson() => {
    'instrument_id': instrumentId,
    'symbol': symbol,
    'name': name,
  };
}