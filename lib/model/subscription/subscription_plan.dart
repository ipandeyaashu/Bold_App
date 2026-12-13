/// One purchasable subscription plan (S19).
///
/// Response item of GET /api/v1/subscriptions/plans:
/// ```
/// {
///   "id": "uuid", "segment": "FO", "plan_type": "basic" | "combo",
///   "billing_period": "monthly", "name": "Monthly", "duration_days": 30,
///   "list_price": "3500.00", "price": "1750.00", "discount_percent": 50,
///   "currency": "INR", "coupon_code": "DISCOUNT50",
///   "is_best_selling": false, "description": "...", "is_active": true
/// }
/// ```
/// Prices arrive as strings and are kept as whole rupees here.
class SubscriptionPlan {
  /// Plan UUID – this is what POST /subscriptions/checkout expects.
  final String id;

  /// "Monthly", "Quarterly", "Yearly" …
  final String name;

  /// Raw segment from the API: EQUITY, FO or COMMODITY.
  final String segmentCode;

  /// "basic" or "combo".
  final String planType;

  /// "monthly", "quarterly", "yearly" …
  final String billingPeriod;

  final int durationDays;

  /// Struck-through price. Equals [price] when the API sends none.
  final int listPrice;

  /// What the user pays.
  final int price;

  /// Percent off as sent by the backend; calculated only when it is missing.
  final int discountPercent;

  final String currency;

  /// Coupon code shown on the card. null → the label is hidden.
  final String? code;

  final bool bestSelling;
  final String description;
  final bool isActive;

  const SubscriptionPlan({
    required this.id,
    required this.name,
    required this.segmentCode,
    required this.planType,
    required this.billingPeriod,
    required this.durationDays,
    required this.listPrice,
    required this.price,
    required this.discountPercent,
    required this.currency,
    this.code,
    this.bestSelling = false,
    this.description = '',
    this.isActive = true,
  });

  /// Combo plans are listed under "Combo Yearly plans".
  bool get isCombo => planType == 'combo';

  /// Chip in the bottom bar: FO → "FnO", EQUITY → "Equity" …
  String get segment => switch (segmentCode.toUpperCase()) {
    'FO' => 'FnO',
    'EQUITY' => 'Equity',
    'COMMODITY' => 'Commodity',
    final other => other,
  };

  /// Length of the plan in months (used for the "₹/month" line).
  int get months {
    if (durationDays > 0) {
      final m = (durationDays / 30).round();
      return m < 1 ? 1 : m;
    }
    return switch (billingPeriod.toLowerCase()) {
      'quarterly' => 3,
      'half_yearly' || 'halfyearly' || 'half-yearly' => 6,
      'yearly' || 'annual' => 12,
      _ => 1,
    };
  }

  int get savings => (listPrice - price).clamp(0, listPrice);

  int get perMonth => months <= 0 ? price : (price / months).round();

  factory SubscriptionPlan.fromJson(Map<String, dynamic> json) {
    final id = json['id']?.toString() ?? '';
    final name = (json['name'] as String? ?? '').trim();
    if (id.isEmpty || name.isEmpty) {
      throw const FormatException('plan id/name missing');
    }

    final price = _toInt(json['price']) ?? 0;
    final rawList = _toInt(json['list_price']);
    final listPrice = (rawList == null || rawList < price) ? price : rawList;

    // Backend value wins; calculate only when it is not sent.
    final sent = _toInt(json['discount_percent']);
    final discount = sent ??
        (listPrice <= 0
            ? 0
            : ((listPrice - price) * 100 / listPrice).round());

    final coupon = (json['coupon_code'] as String?)?.trim();

    return SubscriptionPlan(
      id: id,
      name: name,
      segmentCode: (json['segment'] as String? ?? '').trim(),
      planType: (json['plan_type'] as String? ?? 'basic').trim().toLowerCase(),
      billingPeriod: (json['billing_period'] as String? ?? '').trim(),
      durationDays: _toInt(json['duration_days']) ?? 0,
      listPrice: listPrice,
      price: price,
      discountPercent: discount.clamp(0, 100),
      currency: (json['currency'] as String? ?? 'INR').trim(),
      code: (coupon == null || coupon.isEmpty) ? null : coupon,
      bestSelling: json['is_best_selling'] == true,
      description: (json['description'] as String? ?? '').trim(),
      isActive: json['is_active'] as bool? ?? true,
    );
  }

  /// Reads a number sent either as a number or as a string ("1750.00").
  static int? _toInt(dynamic v) {
    if (v is num) return v.round();
    if (v is String) return double.tryParse(v.trim())?.round();
    return null;
  }
}