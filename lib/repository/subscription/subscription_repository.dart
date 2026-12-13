import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/api_endpoints.dart';
import '../../core/network/api_client.dart';
import '../../helper/logger/app_logger.dart';
import '../../model/subscription/checkout_response.dart';
import '../../model/subscription/subscription_plan.dart';
import '../../model/subscription/user_subscription.dart';
import '../auth/auth_repository.dart';

class SubscriptionRepository {
  SubscriptionRepository({required ApiClient client, required AuthRepository auth})
      : _client = client,
        _auth = auth;

  final ApiClient _client;
  final AuthRepository _auth;

  /// GET /api/v1/subscriptions/plans[?segment=EQUITY|FO|COMMODITY]
  ///
  /// Inactive plans are dropped; the rest are sorted shortest plan first.
  Future<List<SubscriptionPlan>> fetchPlans({String? segment}) async {
    final url = segment == null
        ? ApiEndpoints.subscriptionPlans
        : Uri.parse(ApiEndpoints.subscriptionPlans)
        .replace(queryParameters: {'segment': segment}).toString();

    final list = await _guard(() => _auth.authorized(
          (headers) => _client.getJsonList(url, headers: headers),
    ));

    try {
      final plans = list
          .whereType<Map<String, dynamic>>()
          .map(SubscriptionPlan.fromJson)
          .where((p) => p.isActive)
          .toList()
        ..sort((a, b) => a.months.compareTo(b.months));
      return plans;
    } on FormatException catch (e, st) {
      AppLogger.e('Plans: unexpected response shape', error: e, stackTrace: st);
      throw const ApiException('Unexpected response from the server.');
    }
  }

  /// POST /api/v1/subscriptions/checkout  {"plan_id": "<UUID>"}
  ///
  /// In development the backend skips payment and activates the plan at once.
  /// order / payment link, then confirm with the backend.
  Future<CheckoutResponse> checkout(String planId) async {
    final json = await _guard(() => _auth.authorized(
          (headers) => _client.postJson(
        ApiEndpoints.subscriptionCheckout,
        {'plan_id': planId},
        headers: headers,
      ),
    ));
    try {
      return CheckoutResponse.fromJson(json);
    } on FormatException catch (e, st) {
      AppLogger.e('Checkout: unexpected response shape',
          error: e, stackTrace: st);
      throw const ApiException('Unexpected response from the server.');
    }
  }

  /// GET /api/v1/subscriptions/me  → every subscription of the signed-in user.
  Future<List<UserSubscription>> fetchMySubscriptions() async {
    final list = await _guard(() => _auth.authorized(
          (headers) =>
          _client.getJsonList(ApiEndpoints.subscriptionMe, headers: headers),
    ));
    return list
        .whereType<Map<String, dynamic>>()
        .map(UserSubscription.fromJson)
        .toList();
  }

  /// Segments (EQUITY / FO / COMMODITY) the user has an active plan for.
  Future<Set<String>> activeSegments() async {
    final subs = await fetchMySubscriptions();
    return {
      for (final s in subs)
        if (s.isActiveNow && s.plan != null) s.plan!.segmentCode.toUpperCase(),
    };
  }

  /// True when any subscription is active and not yet expired.
  Future<bool> hasActiveSubscription() async {
    final subs = await fetchMySubscriptions();
    return subs.any((s) => s.isActiveNow);
  }

  /// The client's default 401 text is about login; here it means the token
  /// is no longer valid.
  Future<T> _guard<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on ApiException catch (e) {
      if (e.isUnauthorized) {
        throw const ApiException(
          'Session expired. Please log in again.',
          statusCode: 401,
        );
      }
      rethrow;
    }
  }
}

final subscriptionRepositoryProvider = Provider<SubscriptionRepository>((ref) {
  return SubscriptionRepository(
    client: ref.watch(apiClientProvider),
    auth: ref.watch(authRepositoryProvider),
  );
});