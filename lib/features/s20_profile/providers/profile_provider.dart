import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../model/user/user_profile.dart';
import '../../../repository/auth/auth_repository.dart';
import '../../../repository/user/user_repository.dart';

/// S20 — loads the signed-in user from GET /api/v1/users/me and exposes
/// save / delete / logout actions for the profile screen.
class ProfileNotifier extends AsyncNotifier<UserProfile> {
  @override
  Future<UserProfile> build() => ref.read(userRepositoryProvider).fetchMe();

  /// Saves the editable fields. Throws [ApiException] on failure.
  ///
  /// [preferences] are the full preferences object to send; null keeps the
  /// ones that were loaded (they are always re-sent so nothing is wiped).
  Future<UserProfile> save({
    required String fullName,
    required int age,
    required String mobile,
    String? profileImageBase64,
    UserPreferences? preferences,
  }) async {
    final current = await future;
    final updated = await ref.read(userRepositoryProvider).updateMe(
      fullName: fullName,
      age: age,
      mobile: mobile,
      profileImageBase64: profileImageBase64,
      preferences: preferences ?? current.preferences,
    );
    if (ref.mounted) state = AsyncData(updated);
    return updated;
  }

  /// Saves only the preferences (used by Workspace Setup). Name / age / mobile
  /// are re-sent unchanged from the loaded profile. Throws [ApiException].
  Future<UserProfile> savePreferences({
    required List<String> exchanges,
    required List<String> segments,
    required List<String> watchlists,
    required String defaultTimeframe,
    required Map<String, bool> alerts,
  }) async {
    final current = await future;
    final updated = await ref.read(userRepositoryProvider).updateMe(
      fullName: current.fullName,
      age: current.age ?? 18,
      mobile: current.mobile ?? '',
      preferences: current.preferences.copyWith(
        exchanges: exchanges,
        segments: segments,
        watchlists: watchlists,
        defaultTimeframe: defaultTimeframe,
        alerts: alerts,
        notificationsEnabled: alerts.values.any((v) => v),
      ),
    );
    if (ref.mounted) state = AsyncData(updated);
    return updated;
  }

  /// Deletes the account on the server, then clears the local session.
  /// Throws [ApiException] (with the server's message) if the password is
  /// wrong or the request fails; the local session is kept in that case.
  Future<void> deleteAccount({required String currentPassword}) async {
    await ref
        .read(userRepositoryProvider)
        .deleteMe(currentPassword: currentPassword);
    await ref.read(authRepositoryProvider).logout();
  }

  /// Normal logout: calls POST /api/v1/auth/logout, then clears the session.
  Future<void> logout() =>
      ref.read(authRepositoryProvider).logoutFromServer();

  /// Clears the session on this device only (token already invalid/expired).
  Future<void> clearSession() => ref.read(authRepositoryProvider).logout();
}

final profileProvider =
AsyncNotifierProvider.autoDispose<ProfileNotifier, UserProfile>(
  ProfileNotifier.new,
  retry: (retryCount, error) => null, // show errors immediately, no auto-retry
);