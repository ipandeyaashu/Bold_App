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
  Future<UserProfile> save({
    required String fullName,
    required int age,
    required String mobile,
    String? profileImageBase64,
  }) async {
    final updated = await ref.read(userRepositoryProvider).updateMe(
      fullName: fullName,
      age: age,
      mobile: mobile,
      profileImageBase64: profileImageBase64,
    );
    if (ref.mounted) state = AsyncData(updated);
    return updated;
  }

  /// Deletes the account on the server, then clears the local session.
  Future<void> deleteAccount() async {
    await ref.read(userRepositoryProvider).deleteMe();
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