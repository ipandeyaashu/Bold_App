// import 'dart:async'; // OTP: needed for the resend timer (uncomment with OTP)
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../../../helper/logger/app_logger.dart';
import '../../../model/auth/login_request.dart';
import '../../../repository/auth/auth_repository.dart';

/// State of the login flow (S02).
///
/// ACTIVE   : email + password login.
/// COMMENTED: mobile-number login + phone/OTP login (kept so they can be
///            switched back on later).
class AuthState {
  final String email;
  // final String phone; // MOBILE LOGIN (commented): restore with the phone field
  final String password;
  final bool isLoading;
  final String? error;

  const AuthState({
    this.email = '',
    // this.phone = '', // MOBILE LOGIN (commented)
    this.password = '',
    this.isLoading = false,
    this.error,
  });

  bool get emailComplete => AuthNotifier.emailRegex.hasMatch(email.trim());
  // bool get phoneComplete => phone.length == AuthNotifier.phoneLength; // MOBILE LOGIN (commented)
  bool get passwordComplete => password.isNotEmpty;
  bool get canLogin => emailComplete && passwordComplete;

  AuthState copyWith({
    String? email,
    // String? phone, // MOBILE LOGIN (commented)
    String? password,
    bool? isLoading,
    String? error,
    bool clearError = false,
  }) {
    return AuthState(
      email: email ?? this.email,
      // phone: phone ?? this.phone, // MOBILE LOGIN (commented)
      password: password ?? this.password,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class AuthNotifier extends Notifier<AuthState> {
  static final RegExp emailRegex = RegExp(r'^[\w.+\-]+@[\w\-]+(\.[\w\-]+)+$');
  // static const int phoneLength = 10; // MOBILE LOGIN (commented)

  @override
  AuthState build() => const AuthState();

  // ── Input ─────────────────────────────────────────────────────────────────

  void setEmail(String value) =>
      state = state.copyWith(email: value, clearError: true);

  // MOBILE LOGIN (commented):
  // void setPhone(String value) =>
  //     state = state.copyWith(phone: value, clearError: true);

  void setPassword(String value) =>
      state = state.copyWith(password: value, clearError: true);

  // ── Password login ────────────────────────────────────────────────────────

  /// Validates and logs the user in. Returns true when login succeeded.
  Future<bool> loginWithPassword() async {
    if (!emailRegex.hasMatch(state.email.trim())) {
      state = state.copyWith(error: 'Enter a valid email address.');
      return false;
    }
    // MOBILE LOGIN (commented):
    // if (!RegExp(r'^[6-9]\d{9}$').hasMatch(state.phone)) {
    //   state = state.copyWith(error: 'Enter a valid 10-digit mobile number.');
    //   return false;
    // }
    if (state.password.isEmpty) {
      state = state.copyWith(error: 'Enter your password.');
      return false;
    }
    state = state.copyWith(isLoading: true, clearError: true);

    try {
      await ref.read(authRepositoryProvider).login(
        LoginRequest(email: state.email.trim(), password: state.password),
      );
      if (!ref.mounted) return false;
      state = state.copyWith(isLoading: false);
      return true;
    } on ApiException catch (e) {
      AppLogger.w('Login failed: ${e.message}');
      if (!ref.mounted) return false;
      state = state.copyWith(isLoading: false, error: e.message);
      return false;
    } catch (e, st) {
      AppLogger.e('Login: unexpected error', error: e, stackTrace: st);
      if (!ref.mounted) return false;
      state = state.copyWith(
          isLoading: false, error: 'Something went wrong. Please try again.');
      return false;
    }
  }

// ===========================================================================
// OTP LOGIC — kept for later. To restore OTP login:
//   1. Uncomment the block below + the `dart:async` import at the top.
//   2. Add these fields back to AuthState (and its copyWith):
//        final String otp;  final bool otpSent;  final int resendLeft;
//        bool get otpComplete => otp.length == AuthNotifier.otpLength;
// ===========================================================================
/*
  static const int otpLength = 4;
  static const int resendSeconds = 60;

  Timer? _timer;

  // in build():  ref.onDispose(() => _timer?.cancel());

  void setOtp(String value) =>
      state = state.copyWith(otp: value, clearError: true);

  /// Step 1 → validates the number and "sends" the OTP.
  Future<void> sendOtp() async {
    if (!RegExp(r'^[6-9]\d{9}$').hasMatch(state.phone)) {
      state = state.copyWith(error: 'Enter a valid 10-digit mobile number.');
      return;
    }
    state = state.copyWith(isLoading: true, clearError: true);

    // TODO: call the real "send OTP" API here.
    await Future<void>.delayed(const Duration(milliseconds: 600));
    if (!ref.mounted) return;

    state = state.copyWith(isLoading: false, otpSent: true, otp: '');
    _startResendTimer();
  }

  /// Re-sends the OTP once the countdown has finished.
  void resendOtp() {
    if (state.resendLeft > 0) return;
    state = state.copyWith(otp: '', clearError: true);
    // TODO: call the real "resend OTP" API here.
    _startResendTimer();
  }

  /// Step 2 → verifies the OTP. Returns true when login succeeded.
  Future<bool> verifyOtp() async {
    if (!state.otpComplete) {
      state = state.copyWith(error: 'Enter the $otpLength-digit code.');
      return false;
    }
    state = state.copyWith(isLoading: true, clearError: true);

    // TODO: call the real "verify OTP" API here.
    await Future<void>.delayed(const Duration(milliseconds: 600));
    if (!ref.mounted) return false;

    state = state.copyWith(isLoading: false);
    return true;
  }

  /// Back from the OTP step to phone entry.
  void backToPhone() {
    _timer?.cancel();
    state = state.copyWith(
      otpSent: false,
      otp: '',
      resendLeft: 0,
      clearError: true,
    );
  }

  void _startResendTimer() {
    _timer?.cancel();
    state = state.copyWith(resendLeft: resendSeconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!ref.mounted) return t.cancel();
      final left = state.resendLeft - 1;
      state = state.copyWith(resendLeft: left < 0 ? 0 : left);
      if (left <= 0) t.cancel();
    });
  }
  */
}

final authProvider =
NotifierProvider.autoDispose<AuthNotifier, AuthState>(AuthNotifier.new);