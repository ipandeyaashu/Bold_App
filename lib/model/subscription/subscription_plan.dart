class SubscriptionPlan {
  final String id;

  final String name;

  final String segmentCode;

  final String planType;

  final String billingPeriod;

  final int durationDays;

  final int listPrice;

  final int price;

  final String priceText;

  final String listPriceText;

  final int discountPercent;

  final String currency;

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
    required this.priceText,
    required this.listPriceText,
    required this.discountPercent,
    required this.currency,
    this.code,
    this.bestSelling = false,
    this.description = '',
    this.isActive = true,
  });

  bool get isCombo => planType == 'combo';

  String get segment => switch (segmentCode.toUpperCase()) {
    'FO' => 'FnO',
    'EQUITY' => 'Equity',
    'COMMODITY' => 'Commodity',
    final other => other,
  };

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

  bool get hasDiscount {
    final list = double.tryParse(listPriceText);
    final now = double.tryParse(priceText);
    if (list == null || now == null) return false;
    return list > now;
  }

  factory SubscriptionPlan.fromJson(Map<String, dynamic> json) {
    final id = json['id']?.toString() ?? '';
    final name = (json['name'] as String? ?? '').trim();
    if (id.isEmpty || name.isEmpty) {
      throw const FormatException('plan id/name missing');
    }

    final priceText = _text(json['price']);
    final rawListText = _text(json['list_price']);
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
      priceText: priceText,
      listPriceText: rawListText.isEmpty ? priceText : rawListText,
      discountPercent: discount.clamp(0, 100),
      currency: (json['currency'] as String? ?? 'INR').trim(),
      code: (coupon == null || coupon.isEmpty) ? null : coupon,
      bestSelling: json['is_best_selling'] == true,
      description: (json['description'] as String? ?? '').trim(),
      isActive: json['is_active'] as bool? ?? true,
    );
  }

  static String _text(dynamic v) => v == null ? '' : v.toString().trim();

  static int? _toInt(dynamic v) {
    if (v is num) return v.round();
    if (v is String) return double.tryParse(v.trim())?.round();
    return null;
  }
}