import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../../../helper/logger/app_logger.dart';
import '../../../repository/auth/auth_repository.dart';

/// What the 3 forgot-password screens share:
/// the email, the OTP resend countdown and (after verifying) the reset token.
class ForgotPasswordState {
  final String identifier;
  final String? resetToken;
  final int resendLeft;

  const ForgotPasswordState({
    this.identifier = '',
    this.resetToken,
    this.resendLeft = 0,
  });

  ForgotPasswordState copyWith({
    String? identifier,
    String? resetToken,
    int? resendLeft,
  }) =>
      ForgotPasswordState(
        identifier: identifier ?? this.identifier,
        resetToken: resetToken ?? this.resetToken,
        resendLeft: resendLeft ?? this.resendLeft,
      );
}

/// Outcome of one step. [error] is the server's own message when it fails.
class StepResult {
  final String? error;
  final String? mockOtp;

  const StepResult.success({this.mockOtp}) : error = null;
  const StepResult.failure(this.error) : mockOtp = null;

  bool get ok => error == null;

  /// Text for the top snackbar after an OTP was generated.
  String get otpMessage => (mockOtp != null && mockOtp!.isNotEmpty)
      ? 'Your OTP is $mockOtp. Enter it on the Verify OTP page to verify.'
      : 'OTP sent. Enter it on the Verify OTP page to verify.';
}

class ForgotPasswordNotifier extends Notifier<ForgotPasswordState> {
  static const int otpLength = 6;
  static const int resendSeconds = 60;

  Timer? _timer;

  @override
  ForgotPasswordState build() {
    ref.onDispose(() => _timer?.cancel());
    return const ForgotPasswordState();
  }

  AuthRepository get _repo => ref.read(authRepositoryProvider);

  /// Step 1 — POST /auth/forgot-password. Also used to resend the OTP.
  Future<StepResult> sendOtp(String identifier) async {
    final id = identifier.trim();
    try {
      final res = await _repo.forgotPassword(id);
      if (!ref.mounted) return const StepResult.success();
      state = ForgotPasswordState(identifier: id); // fresh flow, no old token
      _startResendTimer();
      return StepResult.success(mockOtp: res.mockOtp);
    } on ApiException catch (e) {
      AppLogger.w('Forgot password failed: ${e.message}');
      return StepResult.failure(e.message);
    } catch (e, st) {
      AppLogger.e('Forgot password: unexpected error',
          error: e, stackTrace: st);
      return const StepResult.failure('Something went wrong. Please try again.');
    }
  }

  Future<StepResult> resendOtp() => sendOtp(state.identifier);

  /// Step 2 — POST /auth/verify-otp. Keeps the reset token on success.
  Future<StepResult> verifyOtp(String otp) async {
    try {
      final res = await _repo.verifyForgotPasswordOtp(
        identifier: state.identifier,
        otp: otp,
      );
      if (!ref.mounted) return const StepResult.success();
      _timer?.cancel();
      state = state.copyWith(resetToken: res.resetToken, resendLeft: 0);
      return const StepResult.success();
    } on ApiException catch (e) {
      AppLogger.w('Verify OTP failed: ${e.message}');
      return StepResult.failure(e.message);
    } catch (e, st) {
      AppLogger.e('Verify OTP: unexpected error', error: e, stackTrace: st);
      return const StepResult.failure('Something went wrong. Please try again.');
    }
  }

  /// Step 3 — POST /auth/reset-password.
  Future<StepResult> resetPassword(String newPassword) async {
    final token = state.resetToken;
    if (token == null || token.isEmpty) {
      return const StepResult.failure(
          'Your reset session expired. Please start again.');
    }
    try {
      await _repo.resetPassword(resetToken: token, newPassword: newPassword);
      if (ref.mounted) state = const ForgotPasswordState(); // drop the token
      return const StepResult.success();
    } on ApiException catch (e) {
      AppLogger.w('Reset password failed: ${e.message}');
      return StepResult.failure(e.message);
    } catch (e, st) {
      AppLogger.e('Reset password: unexpected error',
          error: e, stackTrace: st);
      return const StepResult.failure('Something went wrong. Please try again.');
    }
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

/// autoDispose: lives while any of the 3 screens is open, then resets itself
/// (so the email / token never linger after the flow is closed).
final forgotPasswordProvider =
NotifierProvider.autoDispose<ForgotPasswordNotifier, ForgotPasswordState>(
  ForgotPasswordNotifier.new,
);