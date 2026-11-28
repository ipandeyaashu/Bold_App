import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../../../helper/logger/app_logger.dart';
import '../../../model/auth/signup_request.dart';
import '../../../repository/auth/auth_repository.dart';

/// Where the user is in the sign-up flow.
///   form        → details form
///   verifyEmail → OTP sent to the email address
///   verifyPhone → OTP sent to the mobile number
enum SignupStep { form, verifyEmail, verifyPhone }

/// State of the sign-up flow (S02).
///
/// ACTIVE flow : personal details  →  workspace details (personalization)
///               →  signup API  →  login screen.
/// OTP steps (email / mobile) are DISCONNECTED for now: the code below is kept
/// so they can be switched back on later, but nothing navigates into them.
/// The account is created from the personalization screen because the signup
/// API also needs the workspace choices ([SignupNotifier.createAccount]).
class SignupState {
  final String name;
  final String email;
  final String age;
  final String phone;
  final String password;
  final String confirmPassword;
  final bool isLoading;
  final String? error;
  final SignupStep step;
  final String otp;
  final int resendLeft;

  const SignupState({
    this.name = '',
    this.email = '',
    this.age = '',
    this.phone = '',
    this.password = '',
    this.confirmPassword = '',
    this.isLoading = false,
    this.error,
    this.step = SignupStep.form,
    this.otp = '',
    this.resendLeft = 0,
  });

  // ── Per-field validation (null = valid) ───────────────────────────────────
  String? get nameError =>
      name.trim().length >= 2 ? null : 'Enter your full name.';

  String? get emailError =>
      RegExp(r'^[\w.+\-]+@[\w\-]+(\.[\w\-]+)+$').hasMatch(email.trim())
          ? null
          : 'Enter a valid email address.';

  String? get ageError {
    final v = int.tryParse(age);
    return (v != null && v >= 18 && v <= 100)
        ? null
        : 'Age must be between 18 and 100.';
  }

  String? get phoneError => RegExp(r'^[6-9]\d{9}$').hasMatch(phone)
      ? null
      : 'Enter a valid 10-digit mobile number.';

  String? get passwordError {
    if (password.length < 8) return 'Use at least 8 characters.';
    if (!RegExp(r'[A-Za-z]').hasMatch(password) ||
        !RegExp(r'\d').hasMatch(password)) {
      return 'Include at least one letter and one number.';
    }
    return null;
  }

  String? get confirmError =>
      confirmPassword == password ? null : 'Passwords do not match.';

  bool get isValid =>
      nameError == null &&
          emailError == null &&
          ageError == null &&
          phoneError == null &&
          passwordError == null &&
          confirmError == null;

  bool get otpComplete => otp.length == SignupNotifier.otpLength;

  /// Where the current OTP was sent (for the UI text).
  String get otpTarget =>
      step == SignupStep.verifyEmail ? email.trim() : '+91 $phone';

  SignupState copyWith({
    String? name,
    String? email,
    String? age,
    String? phone,
    String? password,
    String? confirmPassword,
    bool? isLoading,
    String? error,
    SignupStep? step,
    String? otp,
    int? resendLeft,
    bool clearError = false,
  }) {
    return SignupState(
      name: name ?? this.name,
      email: email ?? this.email,
      age: age ?? this.age,
      phone: phone ?? this.phone,
      password: password ?? this.password,
      confirmPassword: confirmPassword ?? this.confirmPassword,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
      step: step ?? this.step,
      otp: otp ?? this.otp,
      resendLeft: resendLeft ?? this.resendLeft,
    );
  }
}

class SignupNotifier extends Notifier<SignupState> {
  static const int otpLength = 4;
  static const int resendSeconds = 60;

  Timer? _timer;

  @override
  SignupState build() {
    ref.onDispose(() => _timer?.cancel());
    return const SignupState();
  }

  void setName(String v) => state = state.copyWith(name: v, clearError: true);
  void setEmail(String v) => state = state.copyWith(email: v, clearError: true);
  void setAge(String v) => state = state.copyWith(age: v, clearError: true);
  void setPhone(String v) => state = state.copyWith(phone: v, clearError: true);
  void setPassword(String v) =>
      state = state.copyWith(password: v, clearError: true);
  void setConfirmPassword(String v) =>
      state = state.copyWith(confirmPassword: v, clearError: true);
  void setOtp(String v) => state = state.copyWith(otp: v, clearError: true);

  // ── ACTIVE: details form → workspace screen ───────────────────────────────

  /// Validates the personal details. Returns true when the user may continue
  /// to the workspace (personalization) screen.
  bool validateDetails() {
    if (!state.isValid) {
      AppLogger.w('Signup: personal details invalid');
      state = state.copyWith(error: 'Please fix the highlighted fields.');
      return false;
    }
    AppLogger.i('Signup: personal details OK → workspace screen');
    state = state.copyWith(clearError: true);
    return true;
  }

  // ── OTP FLOW (DISCONNECTED — kept for later) ──────────────────────────────
  // Step 1: details → send email OTP

  /// Validates the form and sends the OTP to the email address.
  Future<void> submit() async {
    if (!state.isValid) {
      state = state.copyWith(error: 'Please fix the highlighted fields.');
      return;
    }
    state = state.copyWith(isLoading: true, clearError: true);

    // TODO: call the real "send email OTP" API here (state.email).
    await Future<void>.delayed(const Duration(milliseconds: 700));
    if (!ref.mounted) return;

    state = state.copyWith(
      isLoading: false,
      step: SignupStep.verifyEmail,
      otp: '',
    );
    _startResendTimer();
  }

  // ── Step 2 / 3: verify OTP ────────────────────────────────────────────────

  /// (OTP flow — disconnected.) Verifies the current OTP. Email → moves on to
  /// the mobile OTP. Mobile → returns true once both contacts are verified.
  Future<bool> verifyOtp() async {
    if (!state.otpComplete) {
      state = state.copyWith(error: 'Enter the $otpLength-digit code.');
      return false;
    }
    state = state.copyWith(isLoading: true, clearError: true);

    if (state.step == SignupStep.verifyEmail) {
      // TODO: call the real "verify email OTP" API here (state.email, state.otp).
      await Future<void>.delayed(const Duration(milliseconds: 600));
      if (!ref.mounted) return false;

      // TODO: call the real "send mobile OTP" API here (state.phone).
      state = state.copyWith(
        isLoading: false,
        step: SignupStep.verifyPhone,
        otp: '',
      );
      _startResendTimer();
      return false;
    }

    // verifyPhone
    // TODO: call the real "verify mobile OTP" API here (state.phone, state.otp).
    await Future<void>.delayed(const Duration(milliseconds: 600));
    if (!ref.mounted) return false;

    // Contact details are verified. The account is created on the next
    // screen (personalization) because the signup API also needs those choices.
    state = state.copyWith(isLoading: false);
    return true;
  }

  // ── Final step: create the account (called from personalization) ──────────

  /// True when the personal details were completed in this session
  /// (i.e. there is a pending sign-up to finish).
  bool get hasPendingSignup => state.isValid;

  /// Calls POST /auth/signup with the personal details + [preferences].
  /// Returns true when the account was created (next: login screen).
  Future<bool> createAccount(SignupPreferences preferences) async {
    state = state.copyWith(isLoading: true, clearError: true);
    AppLogger.i('Signup: creating account');

    try {
      await ref.read(authRepositoryProvider).signup(
        SignupRequest(
          fullName: state.name.trim(),
          email: state.email.trim(),
          mobile: state.phone,
          age: int.parse(state.age),
          password: state.password,
          preferences: preferences,
        ),
      );
    } on ApiException catch (e) {
      AppLogger.w('Signup failed: ${e.message}');
      if (!ref.mounted) return false;
      state = state.copyWith(isLoading: false, error: e.message);
      return false;
    } catch (e, st) {
      AppLogger.e('Signup: unexpected error', error: e, stackTrace: st);
      if (!ref.mounted) return false;
      state = state.copyWith(
          isLoading: false, error: 'Something went wrong. Please try again.');
      return false;
    }

    if (!ref.mounted) return true;
    reset(); // clear the password and form data from memory
    return true;
  }

  /// Clears everything (fresh sign-up form).
  void reset() {
    _timer?.cancel();
    state = const SignupState();
  }

  /// Re-sends the OTP once the countdown has finished.
  void resendOtp() {
    if (state.resendLeft > 0) return;
    state = state.copyWith(otp: '', clearError: true);
    // TODO: call the real "resend OTP" API here (email or mobile by state.step).
    _startResendTimer();
  }

  /// Back to the details form (edit email / mobile).
  void backToForm() {
    _timer?.cancel();
    state = state.copyWith(
      step: SignupStep.form,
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

/// Not autoDispose: the form data must survive the move from the signup
/// screen to the personalization screen. Cleared by [SignupNotifier.reset]
/// (on entering the signup screen and after the account is created).
final signupProvider = NotifierProvider<SignupNotifier, SignupState>(
    SignupNotifier.new);