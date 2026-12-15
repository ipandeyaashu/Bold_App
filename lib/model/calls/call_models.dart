// OpenAPI v1.0.0 models for Calls / Signals (S15) and Instrument Detail.

enum CallSentiment {
  bullish('bullish', 'Bullish'),
  bearish('bearish', 'Bearish'),
  neutral('neutral', 'Neutral');

  final String apiValue;
  final String label;
  const CallSentiment(this.apiValue, this.label);

  static CallSentiment fromApi(String? value) {
    for (final s in values) {
      if (s.apiValue == value?.toLowerCase()) return s;
    }
    return CallSentiment.neutral;
  }
}

enum CallStatus {
  live('live', 'Live'),
  exited('exited', 'Exited');

  final String apiValue;
  final String label;
  const CallStatus(this.apiValue, this.label);

  static CallStatus fromApi(String? value) {
    return value?.toLowerCase() == 'exited'
        ? CallStatus.exited
        : CallStatus.live;
  }
}

double? _toDouble(dynamic value) {
  if (value == null) return null;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value);
  return null;
}

int? _toInt(dynamic value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value);
  return null;
}

DateTime? _tryParseDate(dynamic value) {
  if (value is String && value.isNotEmpty) {
    return DateTime.tryParse(value);
  }
  return null;
}

class CallLegModel {
  final String instrumentId;
  final String instrumentType;
  final String action; // BUY or SELL
  final String? expiryDate;
  final double? strikePrice;
  final String? optionType;
  final double entryPrice;
  final double? targetPrice;
  final double? stopLoss;
  final double? currentPrice;
  final double? exitPrice;

  const CallLegModel({
    required this.instrumentId,
    required this.instrumentType,
    required this.action,
    this.expiryDate,
    this.strikePrice,
    this.optionType,
    required this.entryPrice,
    this.targetPrice,
    this.stopLoss,
    this.currentPrice,
    this.exitPrice,
  });

  factory CallLegModel.fromJson(Map<String, dynamic> json) {
    return CallLegModel(
      instrumentId: json['instrument_id']?.toString() ?? '',
      instrumentType: json['instrument_type']?.toString() ?? '',
      action: json['action']?.toString() ?? 'BUY',
      expiryDate: json['expiry_date'] as String?,
      strikePrice: _toDouble(json['strike_price']),
      optionType: json['option_type'] as String?,
      entryPrice: _toDouble(json['entry_price']) ?? 0.0,
      targetPrice: _toDouble(json['target_price']),
      stopLoss: _toDouble(json['stop_loss']),
      currentPrice: _toDouble(json['current_price']),
      exitPrice: _toDouble(json['exit_price']),
    );
  }
}

class CallModel {
  final String id;
  final String strategy;
  final CallSentiment sentiment;
  final CallStatus status;
  final String symbol;
  final String? logoUrl;
  final List<CallLegModel> legs;
  final double? pnl;
  final double? returnPct;
  final String? timeHorizon;
  final String? rationale;
  final DateTime? priceUpdatedAt;
  final DateTime recommendedAt;
  final DateTime? exitedAt;
  final String source;

  const CallModel({
    required this.id,
    required this.strategy,
    required this.sentiment,
    required this.status,
    required this.symbol,
    this.logoUrl,
    required this.legs,
    this.pnl,
    this.returnPct,
    this.timeHorizon,
    this.rationale,
    this.priceUpdatedAt,
    required this.recommendedAt,
    this.exitedAt,
    this.source = 'engine',
  });

  factory CallModel.fromJson(Map<String, dynamic> json) {
    final rawLegs = json['legs'];
    return CallModel(
      id: json['id']?.toString() ?? '',
      strategy: json['strategy']?.toString() ?? '',
      sentiment: CallSentiment.fromApi(json['sentiment'] as String?),
      status: CallStatus.fromApi(json['status'] as String?),
      symbol: json['symbol']?.toString() ?? '',
      logoUrl: json['logo_url'] as String?,
      legs: rawLegs is List
          ? rawLegs
              .whereType<Map<String, dynamic>>()
              .map(CallLegModel.fromJson)
              .toList()
          : const [],
      pnl: _toDouble(json['pnl']),
      returnPct: _toDouble(json['return_pct']),
      timeHorizon: json['time_horizon'] as String?,
      rationale: json['rationale'] as String?,
      priceUpdatedAt: _tryParseDate(json['price_updated_at']),
      recommendedAt: _tryParseDate(json['recommended_at']) ?? DateTime.now(),
      exitedAt: _tryParseDate(json['exited_at']),
      source: json['source']?.toString() ?? 'engine',
    );
  }
}

class CallListPage {
  final int total;
  final int page;
  final int pageSize;
  final List<CallModel> data;

  const CallListPage({
    required this.total,
    required this.page,
    required this.pageSize,
    required this.data,
  });

  factory CallListPage.fromJson(Map<String, dynamic> json) {
    final raw = json['data'];
    return CallListPage(
      total: _toInt(json['total']) ?? 0,
      page: _toInt(json['page']) ?? 1,
      pageSize: _toInt(json['page_size']) ?? 50,
      data: raw is List
          ? raw
              .whereType<Map<String, dynamic>>()
              .map(CallModel.fromJson)
              .toList()
          : const [],
    );
  }
}

class InstrumentDetailModel {
  final String id;
  final String exchange;
  final String symbol;
  final String tradingSymbol;
  final String? name;
  final String segment;
  final String instrumentType;
  final int lotSize;
  final String tickSize;
  final String? expiryDate;
  final String? strikePrice;
  final String? optionType;
  final String? underlyingSymbol;
  final bool isActive;

  const InstrumentDetailModel({
    required this.id,
    required this.exchange,
    required this.symbol,
    required this.tradingSymbol,
    this.name,
    required this.segment,
    required this.instrumentType,
    required this.lotSize,
    required this.tickSize,
    this.expiryDate,
    this.strikePrice,
    this.optionType,
    this.underlyingSymbol,
    required this.isActive,
  });

  factory InstrumentDetailModel.fromJson(Map<String, dynamic> json) {
    return InstrumentDetailModel(
      id: json['id']?.toString() ?? '',
      exchange: json['exchange']?.toString() ?? '',
      symbol: json['symbol']?.toString() ?? '',
      tradingSymbol: json['trading_symbol']?.toString() ?? '',
      name: json['name'] as String?,
      segment: json['segment']?.toString() ?? '',
      instrumentType: json['instrument_type']?.toString() ?? '',
      lotSize: _toInt(json['lot_size']) ?? 1,
      tickSize: json['tick_size']?.toString() ?? '',
      expiryDate: json['expiry_date'] as String?,
      strikePrice: json['strike_price']?.toString(),
      optionType: json['option_type'] as String?,
      underlyingSymbol: json['underlying_symbol'] as String?,
      isActive: json['is_active'] as bool? ?? true,
    );
  }
}
