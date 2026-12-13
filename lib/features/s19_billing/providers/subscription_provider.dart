import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/shared_prefs_provider.dart';
import '../../../model/subscription/subscription_plan.dart';
import '../../../repository/subscription/subscription_repository.dart';
import '../../../repository/user/user_repository.dart';

/// Plans shown on the subscription screen.
final subscriptionPlansProvider =
FutureProvider.autoDispose<List<SubscriptionPlan>>(
      (ref) => ref.watch(subscriptionRepositoryProvider).fetchPlans(),
);

/// Whether the signed-in user has an active subscription.
///
///  • The server's answer (GET /users/me) wins when it gives one.
///  • Otherwise the app's own record (saved after a successful purchase) is used.
///  • Not subscribed is the default.
///
/// Research watches this: when it turns true the live calls load by themselves.
class SubscriptionNotifier extends AsyncNotifier<bool> {
  static String _key(String userId) => 'subscription_active_$userId';

  @override
  Future<bool> build() async {
    final me = await ref.read(userRepositoryProvider).fetchMe();
    final remote = me.isSubscribed;
    if (remote != null) return remote;
    return ref.read(sharedPreferencesProvider).getBool(_key(me.id)) ?? false;
  }

  /// Pays for [plan]; on success the state turns true.
  /// Throws [ApiException] when the payment fails (state stays as it was).
  Future<void> subscribe(SubscriptionPlan plan) async {
    final me = await ref.read(userRepositoryProvider).fetchMe();
    await ref.read(subscriptionRepositoryProvider).purchase(plan);
    await ref.read(sharedPreferencesProvider).setBool(_key(me.id), true);
    if (ref.mounted) state = const AsyncData(true);
  }
}

final subscriptionProvider =
AsyncNotifierProvider.autoDispose<SubscriptionNotifier, bool>(
  SubscriptionNotifier.new,
);