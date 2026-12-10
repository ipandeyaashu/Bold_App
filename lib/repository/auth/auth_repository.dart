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

const _defaultLifetime = 45 * 60; // seconds, if the server sends no expires_in
const _sessionExpiredError = ApiException(
  'Session expired. Please log in again.',
  statusCode: 401,
);

class AuthRepository {
  AuthRepository({
    required ApiClient client,
    required SharedPreferences prefs,
    void Function()? onSessionExpired,
  })  : _client = client,
        _prefs = prefs,
        _onSessionExpired = onSessionExpired;

  final void Function()? _onSessionExpired;
  Future<String>? _refreshing;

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
      DateTime.now()
          .add(Duration(
          seconds: a.expiresIn > 0 ? a.expiresIn : _defaultLifetime))
          .millisecondsSinceEpoch,
    );
  }

  String? get accessToken => _prefs.getString(_kAccessToken);
  String? get refreshToken => _prefs.getString(_kRefreshToken);
  bool get isLoggedIn => (accessToken ?? '').isNotEmpty;

  bool get isAccessTokenExpired {
    final at = _prefs.getInt(_kExpiresAt);
    return at == null || DateTime.now().millisecondsSinceEpoch >= at;
  }

  // ── Session ───────────────────────────────────────────────────────────────

  /// True 30s early, so a token does not die while a request is in flight.
  bool get _expiresSoon {
    final at = _prefs.getInt(_kExpiresAt);
    return at == null ||
        DateTime.now().millisecondsSinceEpoch >= at - 30000;
  }

  /// Gets a new access token. Parallel callers share one request.
  Future<String> refreshSession() =>
      _refreshing ??= _refresh().whenComplete(() {
        _refreshing = null;
      });

  Future<String> _refresh() async {
    final used = refreshToken;
    if (used == null || used.isEmpty) return _expire();

    final AuthResponse auth;
    try {
      final json = await _client
          .postJson(ApiEndpoints.refresh, {'refresh_token': used});
      auth = AuthResponse.fromJson(json);
    } on ApiException catch (e) {
      // Only a rejected token ends the session. No internet, timeouts and
      // server errors keep the user logged in.
      final rejected = const [400, 401, 403].contains(e.statusCode);
      if (rejected && refreshToken == used) return _expire();
      rethrow;
    } on FormatException catch (e, st) {
      AppLogger.e('Refresh: unexpected response shape',
          error: e, stackTrace: st);
      throw const ApiException('Unexpected response from the server.');
    }

    // Logged out (or logged in again) while waiting: drop this result.
    if (refreshToken != used) throw _sessionExpiredError;

    await _saveTokens(AuthResponse(
      accessToken: auth.accessToken,
      // Keep the old refresh token if the server did not send a new one.
      refreshToken: auth.refreshToken.isEmpty ? used : auth.refreshToken,
      tokenType: auth.tokenType,
      expiresIn: auth.expiresIn,
    ));
    AppLogger.success('Session refreshed');
    return auth.accessToken;
  }

  Future<Never> _expire() async {
    final wasLoggedIn = isLoggedIn;
    await logout();
    if (wasLoggedIn) _onSessionExpired?.call();
    throw _sessionExpiredError;
  }

  /// Call on app start / resume.
  Future<void> checkSession() async {
    if (!isLoggedIn || !_expiresSoon) return;
    try {
      await refreshSession();
    } on ApiException catch (e) {
      AppLogger.w('Session check: ${e.message}');
    }
  }

  /// Runs an authenticated request: refreshes an expired token first, and on
  /// a 401 refreshes and retries once.
  Future<T> authorized<T>(
      Future<T> Function(Map<String, String> headers) call, {
        bool retryOn401 = true,
      }) async {
    var token = accessToken;
    if (token == null || token.isEmpty) throw _sessionExpiredError;
    if (_expiresSoon) token = await refreshSession();

    try {
      return await call({'Authorization': 'Bearer $token'});
    } on ApiException catch (e) {
      if (!retryOn401 || !e.isUnauthorized) rethrow;
      final latest = accessToken;
      final fresh = latest != null && latest != token
          ? latest
          : await refreshSession();
      return call({'Authorization': 'Bearer $fresh'});
    }
  }

  /// POST /auth/logout. Needs BOTH tokens: the access token in the
  /// Authorization header and the refresh token in the body
  /// ({"refresh_token": "..."}). The local session is cleared ONLY after the
  /// server confirms. On failure an [ApiException] is thrown and the user
  /// stays logged in (a 401 means the token is already dead – the caller
  /// then clears the session with [logout]).
  Future<void> logoutFromServer() async {
    if (isLoggedIn && (refreshToken ?? '').isNotEmpty) {
      await authorized((headers) => _client.postJson(
        ApiEndpoints.logout,
        // Read here: a refresh may have replaced the token.
        {'refresh_token': refreshToken},
        headers: headers,
      ));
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

/// Bumped when the refresh token is rejected; [BoldApp] opens the login screen.
class SessionExpiredNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void notify() => state++;
}

final sessionExpiredProvider =
NotifierProvider<SessionExpiredNotifier, int>(SessionExpiredNotifier.new);

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(
    client: ref.watch(apiClientProvider),
    prefs: ref.watch(sharedPreferencesProvider),
    onSessionExpired: () =>
        ref.read(sessionExpiredProvider.notifier).notify(),
  );
});