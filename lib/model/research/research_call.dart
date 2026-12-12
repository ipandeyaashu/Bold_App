/// Response of GET /api/v1/instruments/{equity|fo|commodities}
/// { success, total, page, page_size, data: [ResearchCall] }
///
/// The same shape is used for exited and live calls ([ResearchCall.status]).
library;

enum CallSentiment { bullish, bearish }

enum CallStatus {
  live,
  exited;

  /// Value of the `status` query parameter.
  String get apiValue => name;
}

/// One page of calls.
class ResearchCallsPage {
  final int total;
  final int page;
  final int pageSize;
  final List<ResearchCall> calls;

  const ResearchCallsPage({
    required this.total,
    required this.page,
    required this.pageSize,
    required this.calls,
  });

  factory ResearchCallsPage.fromJson(Map<String, dynamic> json) {
    final data = json['data'];
    if (data is! List) throw const FormatException('data missing');
    return ResearchCallsPage(
      total: _int(json['total']) ?? data.length,
      page: _int(json['page']) ?? 1,
      pageSize: _int(json['page_size']) ?? data.length,
      calls: [
        for (final item in data)
          if (item is Map<String, dynamic>) ResearchCall.fromJson(item),
      ],
    );
  }
}

/// One recommendation (call) with one or more legs.
class ResearchCall {
  final String id;
  final String strategy;
  final CallSentiment sentiment;
  final CallStatus status;
  final String symbol;
  final String? logoUrl;
  final List<ResearchLeg> legs;
  final double pnl;
  final double returnPct;
  final String? timeHorizon;
  final String? rationale;
  final DateTime? priceUpdatedAt;
  final DateTime? recommendedAt;
  final DateTime? exitedAt;

  const ResearchCall({
    required this.id,
    required this.strategy,
    required this.sentiment,
    required this.status,
    required this.symbol,
    required this.legs,
    required this.pnl,
    required this.returnPct,
    this.logoUrl,
    this.timeHorizon,
    this.rationale,
    this.priceUpdatedAt,
    this.recommendedAt,
    this.exitedAt,
  });

  factory ResearchCall.fromJson(Map<String, dynamic> json) {
    final id = json['id']?.toString();
    if (id == null || id.isEmpty) throw const FormatException('id missing');

    final sentiment = (json['sentiment'] as String? ?? '').toLowerCase();
    final status = (json['status'] as String? ?? '').toLowerCase();
    final legs = json['legs'];

    return ResearchCall(
      id: id,
      strategy: (json['strategy'] as String? ?? '').trim(),
      sentiment: sentiment.contains('bear')
          ? CallSentiment.bearish
          : CallSentiment.bullish,
      status: status == 'live' ? CallStatus.live : CallStatus.exited,
      symbol: (json['symbol'] as String? ?? '').trim(),
      logoUrl: _text(json['logo_url']),
      legs: [
        if (legs is List)
          for (final l in legs)
            if (l is Map<String, dynamic>) ResearchLeg.fromJson(l),
      ],
      pnl: _double(json['pnl']) ?? 0,
      returnPct: _double(json['return_pct']) ?? 0,
      timeHorizon: _text(json['time_horizon']),
      rationale: _text(json['rationale']),
      priceUpdatedAt: _date(json['price_updated_at']),
      recommendedAt: _date(json['recommended_at']),
      exitedAt: _date(json['exited_at']),
    );
  }

  bool get isLive => status == CallStatus.live;
  bool get isProfit => pnl >= 0;

  /// 2+ legs → blue header strip, single leg → teal.
  bool get isMultiLeg => legs.length > 1;

  // ── Display text ──────────────────────────────────────────────────────────

  /// ₹1040 / -₹475
  String get pnlText => '${pnl < 0 ? '-' : ''}₹${_group(pnl.abs().round())}';

  /// 64.0% / -19.0%
  String get returnText => '${returnPct.toStringAsFixed(1)}%';

  /// 17 Nov 2026 (live calls also show the time)
  String get recommendedText =>
      _formatDate(recommendedAt, withTime: isLive) ?? '-';

  String get exitedText => _formatDate(exitedAt) ?? '-';

  String? get updatedText => _formatDate(priceUpdatedAt, withTime: true);

  /// Whole days from recommendation to exit (or to now for a live call).
  /// A same-day trade counts as 1.
  String get durationText {
    final start = recommendedAt?.toLocal();
    if (start == null) return '-';
    final end = (exitedAt ?? DateTime.now()).toLocal();
    final days = DateTime(end.year, end.month, end.day)
        .difference(DateTime(start.year, start.month, start.day))
        .inDays;
    return (days < 1 ? 1 : days).toString();
  }
}

/// One buy / sell of a call.
class ResearchLeg {
  final String instrumentId;
  final String instrumentType;
  final bool isBuy;
  final DateTime? expiryDate;
  final double? strikePrice;
  final String? optionType; // CE / PE, null for futures and equity
  final double? entryPrice;
  final double? targetPrice;
  final double? stopLoss;
  final double? currentPrice;
  final double? exitPrice;

  const ResearchLeg({
    required this.instrumentId,
    required this.instrumentType,
    required this.isBuy,
    this.expiryDate,
    this.strikePrice,
    this.optionType,
    this.entryPrice,
    this.targetPrice,
    this.stopLoss,
    this.currentPrice,
    this.exitPrice,
  });

  factory ResearchLeg.fromJson(Map<String, dynamic> json) {
    return ResearchLeg(
      instrumentId: json['instrument_id']?.toString() ?? '',
      instrumentType: (json['instrument_type'] as String? ?? '').trim(),
      isBuy: (json['action'] as String? ?? '').trim().toUpperCase() == 'BUY',
      expiryDate: _date(json['expiry_date']),
      strikePrice: _double(json['strike_price']),
      optionType: _text(json['option_type'])?.toUpperCase(),
      entryPrice: _double(json['entry_price']),
      targetPrice: _double(json['target_price']),
      stopLoss: _double(json['stop_loss']),
      currentPrice: _double(json['current_price']),
      exitPrice: _double(json['exit_price']),
    );
  }

  bool get _isOption => optionType != null;
  bool get _isFuture => !_isOption && expiryDate != null;

  /// "BUY 17TH NOV 25450 PE" (option), "BUY NIFTY NOV FUT" (future) or
  /// "BUY RELIANCE" (equity).
  String label(String symbol) {
    final action = isBuy ? 'BUY' : 'SELL';
    final expiry = expiryDate;
    if (_isOption && expiry != null) {
      final strike = strikePrice == null ? '' : ' ${_plain(strikePrice!)}';
      return '$action ${_ordinal(expiry.day)} ${_months[expiry.month - 1]}'
          '$strike $optionType';
    }
    if (_isFuture) {
      return '$action $symbol ${_months[expiry!.month - 1]} FUT';
    }
    return '$action $symbol';
  }

  String get entryText => _price(entryPrice);
  String get targetText => _price(targetPrice);
  String get stopLossText => _price(stopLoss);

  /// Second price column: current price (live) or exit price (exited).
  String valueText({required bool live}) =>
      _price(live ? currentPrice : exitPrice);

  bool get hasTargetOrStop => targetPrice != null || stopLoss != null;

  // Option premiums show two decimals (₹25.00); other prices drop ".00".
  String _price(double? v) {
    if (v == null) return '-';
    if (_isOption || v != v.roundToDouble()) return '₹${v.toStringAsFixed(2)}';
    return '₹${_group(v.round())}';
  }
}

// ── Helpers ─────────────────────────────────────────────────────────────────

const _months = [
  'JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUN',
  'JUL', 'AUG', 'SEP', 'OCT', 'NOV', 'DEC',
];

const _monthsTitle = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

String _ordinal(int day) {
  if (day >= 11 && day <= 13) return '${day}TH';
  return switch (day % 10) {
    1 => '${day}ST',
    2 => '${day}ND',
    3 => '${day}RD',
    _ => '${day}TH',
  };
}

/// 104000 → 1,04,000 (Indian grouping)
String _group(int n) {
  final s = n.toString();
  if (s.length <= 3) return s;
  final head = s.substring(0, s.length - 3);
  final tail = s.substring(s.length - 3);
  final out = StringBuffer();
  for (var i = 0; i < head.length; i++) {
    if (i > 0 && (head.length - i) % 2 == 0) out.write(',');
    out.write(head[i]);
  }
  return '$out,$tail';
}

/// 25450.0 → "25450", 5200.5 → "5200.5"
String _plain(double v) =>
    v == v.roundToDouble() ? v.round().toString() : v.toString();

/// 17 Nov 2026  /  17 Nov 2026, 9:30 AM (device time zone)
String? _formatDate(DateTime? value, {bool withTime = false}) {
  if (value == null) return null;
  final d = value.toLocal();
  final date = '${d.day} ${_monthsTitle[d.month - 1]} ${d.year}';
  if (!withTime) return date;
  final hour = d.hour % 12 == 0 ? 12 : d.hour % 12;
  final minute = d.minute.toString().padLeft(2, '0');
  return '$date, $hour:$minute ${d.hour < 12 ? 'AM' : 'PM'}';
}

int? _int(dynamic v) => v is num ? v.toInt() : int.tryParse('${v ?? ''}');

/// Numbers can arrive as numbers or strings ("25450.00").
double? _double(dynamic v) {
  if (v is num) return v.toDouble();
  if (v is String) return double.tryParse(v.trim());
  return null;
}

String? _text(dynamic v) {
  final s = v?.toString().trim();
  return (s == null || s.isEmpty || s == 'null') ? null : s;
}

DateTime? _date(dynamic v) => v is String ? DateTime.tryParse(v) : null;