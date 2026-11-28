import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/api_endpoints.dart';
import '../../core/network/api_client.dart';
import '../../helper/logger/app_logger.dart';
import '../../model/user/delete_account_request.dart';
import '../../model/user/update_profile_request.dart';
import '../../model/user/user_profile.dart';
import '../auth/auth_repository.dart';

class UserRepository {
  UserRepository({required ApiClient client, required AuthRepository auth})
      : _client = client,
        _auth = auth;

  final ApiClient _client;
  final AuthRepository _auth;

  Map<String, String> get _headers {
    final token = _auth.accessToken;
    if (token == null || token.isEmpty) {
      throw const ApiException(
        'Session expired. Please log in again.',
        statusCode: 401,
      );
    }
    return {'Authorization': 'Bearer $token'};
  }

  /// GET /api/v1/users/me
  Future<UserProfile> fetchMe() async {
    final json = await _guard(() => _client.getJson(
      ApiEndpoints.userMe,
      headers: _headers,
    ));
    return _parse(json);
  }

  /// PATCH /api/v1/users/me/profile  → returns the updated profile.
  ///
  /// [profileImageBase64] is the photo as a data URI
  /// ("data:image/jpeg;base64,..."); only sent when a new photo was picked.
  /// [preferences] is only sent when given (profile screen passes the current
  /// ones so they are never wiped; Workspace Setup passes the new ones).
  Future<UserProfile> updateMe({
    required String fullName,
    required int age,
    required String mobile,
    String? profileImageBase64, // data URI; null = unchanged
    UserPreferences? preferences,
  }) async {
    final body = UpdateProfileRequest(
      fullName: fullName,
      mobile: mobile,
      age: age,
      profileImage: profileImageBase64,
      preferences: preferences,
    );
    final json = await _guard(() => _client.patchJson(
      ApiEndpoints.userProfile,
      body.toJson(),
      headers: _headers,
    ));
    // If the server answers with the user, use it; otherwise re-fetch.
    if (json['email'] is String) return _parse(json);
    return fetchMe();
  }

  /// DELETE /api/v1/users/me with body {"current_password": "..."}.
  ///
  /// Not wrapped in [_guard] on purpose: a wrong password can come back as
  /// 400 / 401 / 403 / 422, and the UI must show the server's own message
  /// exactly as sent ([ApiClient] already extracts it from "detail" /
  /// "message"). Throws [ApiException] on failure.
  Future<void> deleteMe({required String currentPassword}) async {
    final body = DeleteAccountRequest(currentPassword: currentPassword);
    await _client.deleteJson(
      ApiEndpoints.userMe,
      body: body.toJson(),
      headers: _headers,
    );
    AppLogger.success('Account deleted');
  }

  UserProfile _parse(Map<String, dynamic> json) {
    try {
      return UserProfile.fromJson(json);
    } on FormatException catch (e, st) {
      AppLogger.e('Profile: unexpected response shape',
          error: e, stackTrace: st);
      throw const ApiException('Unexpected response from the server.');
    }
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

final userRepositoryProvider = Provider<UserRepository>((ref) {
  return UserRepository(
    client: ref.watch(apiClientProvider),
    auth: ref.watch(authRepositoryProvider),
  );
});