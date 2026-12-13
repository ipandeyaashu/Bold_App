import 'subscription_plan.dart';

/// One item of GET /api/v1/subscriptions/me.
/// status: active | pending | cancelled | expired
class UserSubscription {
  final String id;
  final String userId;
  final SubscriptionPlan? plan;
  final String status;
  final String source;
  final String? paymentReference;
  final DateTime? startsAt;
  final DateTime? expiresAt;
  final DateTime? createdAt;

  const UserSubscription({
    required this.id,
    required this.userId,
    required this.status,
    this.plan,
    this.source = '',
    this.paymentReference,
    this.startsAt,
    this.expiresAt,
    this.createdAt,
  });

  bool get isPending => status == 'pending';

  /// Active on the server AND not past its expiry date.
  bool get isActiveNow {
    if (status != 'active') return false;
    final end = expiresAt;
    return end == null || end.isAfter(DateTime.now());
  }

  factory UserSubscription.fromJson(Map<String, dynamic> json) {
    final planJson = json['plan'];
    SubscriptionPlan? plan;
    if (planJson is Map<String, dynamic>) {
      try {
        plan = SubscriptionPlan.fromJson(planJson);
      } on FormatException {
        plan = null; // the status matters more than the plan details
      }
    }
    return UserSubscription(
      id: json['id']?.toString() ?? '',
      userId: json['user_id']?.toString() ?? '',
      plan: plan,
      status: (json['status'] as String? ?? '').trim().toLowerCase(),
      source: json['source'] as String? ?? '',
      paymentReference: json['payment_reference'] as String?,
      startsAt: _date(json['starts_at']),
      expiresAt: _date(json['expires_at']),
      createdAt: _date(json['created_at']),
    );
  }

  static DateTime? _date(dynamic v) =>
      v is String ? DateTime.tryParse(v) : null;
}