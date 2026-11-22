import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// State of the phone + OTP login flow (S02).
class AuthState {
  final String phone;
  final String otp;
  final bool otpSent;
  final bool isLoading;
  final String? error;
  final int resendLeft;

  const AuthState({
    this.phone = '',
    this.otp = '',
    this.otpSent = false,
    this.isLoading = false,
    this.error,
    this.resendLeft = 0,
  });

  bool get phoneComplete => phone.length == AuthNotifier.phoneLength;
  bool get otpComplete => otp.length == AuthNotifier.otpLength;

  AuthState copyWith({
    String? phone,
    String? otp,
    bool? otpSent,
    bool? isLoading,
    String? error,
    bool clearError = false,
    int? resendLeft,
  }) {
    return AuthState(
      phone: phone ?? this.phone,
      otp: otp ?? this.otp,
      otpSent: otpSent ?? this.otpSent,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
      resendLeft: resendLeft ?? this.resendLeft,
    );
  }
}

class AuthNotifier extends Notifier<AuthState> {
  static const int phoneLength = 10;
  static const int otpLength = 4;
  static const int resendSeconds = 60;

  Timer? _timer;

  @override
  AuthState build() {
    ref.onDispose(() => _timer?.cancel());
    return const AuthState();
  }

  // ── Input ─────────────────────────────────────────────────────────────────

  void setPhone(String value) =>
      state = state.copyWith(phone: value, clearError: true);

  void setOtp(String value) =>
      state = state.copyWith(otp: value, clearError: true);

  // ── Flow ──────────────────────────────────────────────────────────────────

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
}

final authProvider =
NotifierProvider.autoDispose<AuthNotifier, AuthState>(AuthNotifier.new);