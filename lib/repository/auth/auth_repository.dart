import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/constants/api_endpoints.dart';
import '../../core/network/api_client.dart';
import '../../core/providers/shared_prefs_provider.dart';
import '../../helper/logger/app_logger.dart';
import '../../model/auth/auth_response.dart';
import '../../model/auth/login_request.dart';
import '../../model/auth/password_reset.dart';
import '../../model/auth/signup_request.dart';

const _kAccessToken = 'auth_accessToken';
const _kRefreshToken = 'auth_refreshToken';
const _kTokenType = 'auth_tokenType';
const _kExpiresAt = 'auth_expiresAt'; // epoch millis

class AuthRepository {
  AuthRepository({required ApiClient client, required SharedPreferences prefs})
      : _client = client,
        _prefs = prefs;

  final ApiClient _client;
  final SharedPreferences _prefs;

  /// POST /auth/signup. Throws [ApiException] on failure.
  Future<void> signup(SignupRequest request) async {
    AppLogger.i('Signup: sending request');
    await _client.postJson(ApiEndpoints.signup, request.toJson());
    AppLogger.success('Signup: account created');
  }

  /// POST /auth/login. Saves the tokens and returns them.
  Future<AuthResponse> login(LoginRequest request) async {
    AppLogger.i('Login: sending request');
    final json = await _client.postJson(ApiEndpoints.login, request.toJson());
    try {
      final auth = AuthResponse.fromJson(json);
      await _saveTokens(auth);
      // Never log the tokens themselves.
      AppLogger.success('Login: tokens saved (expires in ${auth.expiresIn}s)');
      return auth;
    } on FormatException catch (e, st) {
      AppLogger.e('Login: unexpected response shape', error: e, stackTrace: st);
      throw const ApiException('Unexpected response from the server.');
    }
  }

  // ── Forgot password ───────────────────────────────────────────────────────

  /// POST /auth/forgot-password. The server generates an OTP (the mock server
  /// returns it as `mock_otp`). Throws [ApiException] on failure.
  Future<ForgotPasswordResponse> forgotPassword(String identifier) async {
    AppLogger.i('Forgot password: requesting OTP');
    final json = await _client.postJson(
      ApiEndpoints.forgotPassword,
      ForgotPasswordRequest(identifier: identifier).toJson(),
    );
    AppLogger.success('Forgot password: OTP generated');
    return ForgotPasswordResponse.fromJson(json);
  }

  /// POST /auth/verify-otp → returns the short-lived reset token.
  Future<VerifyOtpResponse> verifyForgotPasswordOtp({
    required String identifier,
    required String otp,
  }) async {
    AppLogger.i('Forgot password: verifying OTP');
    final json = await _client.postJson(
      ApiEndpoints.forgotPasswordVerifyOtp,
      VerifyOtpRequest(identifier: identifier, otp: otp).toJson(),
    );
    try {
      final res = VerifyOtpResponse.fromJson(json);
      // The reset token is never logged.
      AppLogger.success('Forgot password: OTP verified');
      return res;
    } on FormatException catch (e, st) {
      AppLogger.e('Verify OTP: unexpected response shape',
          error: e, stackTrace: st);
      throw const ApiException('Unexpected response from the server.');
    }
  }

  /// POST /auth/reset-password.
  Future<void> resetPassword({
    required String resetToken,
    required String newPassword,
  }) async {
    AppLogger.i('Forgot password: resetting password');
    await _client.postJson(
      ApiEndpoints.resetPassword,
      ResetPasswordRequest(resetToken: resetToken, newPassword: newPassword)
          .toJson(),
    );
    AppLogger.success('Forgot password: password reset');
  }

  Future<void> _saveTokens(AuthResponse a) async {
    await _prefs.setString(_kAccessToken, a.accessToken);
    await _prefs.setString(_kRefreshToken, a.refreshToken);
    await _prefs.setString(_kTokenType, a.tokenType);
    await _prefs.setInt(
      _kExpiresAt,
      DateTime.now().add(Duration(seconds: a.expiresIn)).millisecondsSinceEpoch,
    );
  }

  String? get accessToken => _prefs.getString(_kAccessToken);
  String? get refreshToken => _prefs.getString(_kRefreshToken);
  bool get isLoggedIn => (accessToken ?? '').isNotEmpty;

  bool get isAccessTokenExpired {
    final at = _prefs.getInt(_kExpiresAt);
    return at == null || DateTime.now().millisecondsSinceEpoch >= at;
  }

  /// POST /auth/logout. Needs BOTH tokens: the access token in the
  /// Authorization header and the refresh token in the body
  /// ({"refresh_token": "..."}). The local session is cleared ONLY after the
  /// server confirms. On failure an [ApiException] is thrown and the user
  /// stays logged in (a 401 means the token is already dead – the caller
  /// then clears the session with [logout]).
  Future<void> logoutFromServer() async {
    final access = accessToken;
    final refresh = refreshToken;
    if (access != null && access.isNotEmpty &&
        refresh != null && refresh.isNotEmpty) {
      await _client.postJson(
        ApiEndpoints.logout,
        {'refresh_token': refresh},
        headers: {'Authorization': 'Bearer $access'},
      );
      AppLogger.success('Logout: server session ended');
    }
    await logout();
  }

  /// Clears the saved tokens on this device only (no API call).
  Future<void> logout() async {
    await _prefs.remove(_kAccessToken);
    await _prefs.remove(_kRefreshToken);
    await _prefs.remove(_kTokenType);
    await _prefs.remove(_kExpiresAt);
  }
}

final apiClientProvider = Provider<ApiClient>((ref) {
  final c = ApiClient();
  ref.onDispose(c.dispose);
  return c;
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(
    client: ref.watch(apiClientProvider),
    prefs: ref.watch(sharedPreferencesProvider),
  );
});