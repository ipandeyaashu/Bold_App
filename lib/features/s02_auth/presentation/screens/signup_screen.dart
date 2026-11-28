import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/gradient_background.dart';
import '../../providers/signup_provider.dart';
import '../../../../core/theme/app_text.dart';

/// S02 — Sign up ("Tell us more about you")
///
/// Flow:  personal details  →  workspace details (personalization)  →  signup  →  login.
/// The email / mobile OTP steps below are kept but disconnected (not reachable).
/// Fields: Full Name, Email, Age, Mobile Number, Password, Confirm Password.
/// State lives in [signupProvider]; this widget only owns the controllers
/// and the show/hide-password toggles.
class SignupScreen extends ConsumerStatefulWidget {
  const SignupScreen({super.key});

  @override
  ConsumerState<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends ConsumerState<SignupScreen> {
  bool _hidePassword = true;
  bool _hideConfirm = true;
  late final TapGestureRecognizer _loginTap;

  // Controllers keep the form text when the user goes back from the OTP step.
  final _nameC = TextEditingController();
  final _emailC = TextEditingController();
  final _ageC = TextEditingController();
  final _phoneC = TextEditingController();
  final _passC = TextEditingController();
  final _confirmC = TextEditingController();
  final _otpController = TextEditingController();
  final _otpFocus = FocusNode();

  SignupNotifier get _signup => ref.read(signupProvider.notifier);

  @override
  void initState() {
    super.initState();
    _loginTap = TapGestureRecognizer()..onTap = _goToLogin;
    _otpFocus.addListener(() {
      if (mounted) setState(() {}); // re-draw the active OTP box
    });
    // Always start with a clean form (the provider is kept alive between
    // this screen and personalization).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _signup.reset();
    });
  }

  @override
  void dispose() {
    _loginTap.dispose();
    for (final c in [_nameC, _emailC, _ageC, _phoneC, _passC, _confirmC]) {
      c.dispose();
    }
    _otpController.dispose();
    _otpFocus.dispose();
    super.dispose();
  }

  void _goToLogin() => Navigator.pushReplacementNamed(context, '/login');

  /// Details form → validates and moves on to the workspace screen.
  /// (The account is created there, together with the preferences.)
  void _handleDone() {
    FocusScope.of(context).unfocus();
    if (_signup.validateDetails()) {
      Navigator.pushNamed(context, '/personalization');
    }
  }

  /// Verifies the OTP. Email OTP → mobile OTP → personalization
  /// (the account is created there, together with the preferences).
  Future<void> _handleVerify() async {
    final wasEmailStep =
        ref.read(signupProvider).step == SignupStep.verifyEmail;
    final ok = await _signup.verifyOtp();
    if (!mounted) return;
    if (ok) {
      Navigator.pushNamedAndRemoveUntil(
        context,
        '/personalization',
            (route) => false,
      );
    } else if (wasEmailStep &&
        ref.read(signupProvider).step == SignupStep.verifyPhone) {
      _otpController.clear(); // fresh boxes for the mobile OTP
    }
  }

  void _handleResend() {
    _signup.resendOtp();
    _otpController.clear();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('A new OTP has been sent.')),
    );
  }

  void _backToForm() {
    _signup.backToForm();
    _otpController.clear();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(signupProvider);
    final mq = MediaQuery.of(context);

    // Back from the OTP steps returns to the details form.
    return PopScope(
      canPop: s.step == SignupStep.form,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _backToForm();
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark.copyWith(
          statusBarColor: Colors.transparent,
        ),
        child: Scaffold(
          resizeToAvoidBottomInset: false,
          backgroundColor: AppColors.gradientBase,
          body: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => FocusScope.of(context).unfocus(),
            child: Stack(
              children: [
                const Positioned.fill(child: GradientBackground()),
                Positioned(
                  top: mq.padding.top + 24,
                  left: 21,
                  child: _buildLogo(),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: _buildSheet(mq, s),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// App logo (top-left). Asset has padding around the tile, so scale + clip.
  Widget _buildLogo() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: SizedBox(
        width: 40,
        height: 40,
        child: Transform.scale(
          scale: 1.68,
          child: Image.asset(
            'assets/icon/app_logo.png',
            fit: BoxFit.cover,
          ),
        ),
      ),
    );
  }

  Widget _buildSheet(MediaQueryData mq, SignupState s) {
    final keyboard = mq.viewInsets.bottom;
    final bottomPad = keyboard > 0 ? keyboard + 16 : 24 + mq.padding.bottom;
    // Leave room for the logo/status bar so the sheet never covers them.
    final maxHeight = mq.size.height - mq.padding.top - 80;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: Container(
        width: double.infinity,
        decoration: frostedSheetDecoration,
        child: SingleChildScrollView(
          padding: EdgeInsets.only(top: 34, bottom: bottomPad),
          child: AnimatedSize(
            duration: const Duration(milliseconds: 220),
            alignment: Alignment.bottomCenter,
            child: s.step == SignupStep.form
                ? _buildFormStep(s)
                : _buildOtpStep(s),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Step 1 — details form
  // ---------------------------------------------------------------------------

  Widget _buildFormStep(SignupState s) {
    return Column(
      key: const ValueKey('form-step'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _title('Tell us more\nabout you'),
        const SizedBox(height: 11),
        _subtitle(
          'Give us a few more details to personalise the experience for you.',
        ),
        const SizedBox(height: 28),
        _inset(_field(
          icon: Icons.person_outline,
          hint: 'Full Name',
          controller: _nameC,
          keyboardType: TextInputType.name,
          capitalization: TextCapitalization.words,
          formatters: [LengthLimitingTextInputFormatter(60)],
          onChanged: _signup.setName,
          value: s.name,
          error: s.nameError,
        )),
        _inset(_field(
          icon: Icons.mail_outline,
          hint: 'Email',
          controller: _emailC,
          keyboardType: TextInputType.emailAddress,
          formatters: [
            FilteringTextInputFormatter.deny(RegExp(r'\s')),
          ],
          onChanged: _signup.setEmail,
          value: s.email,
          error: s.emailError,
        )),
        _inset(_field(
          icon: Icons.cake_outlined,
          hint: 'Age',
          controller: _ageC,
          keyboardType: TextInputType.number,
          formatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(3),
          ],
          onChanged: _signup.setAge,
          value: s.age,
          error: s.ageError,
        )),
        _inset(_field(
          icon: Icons.phone_outlined,
          hint: 'Mobile Number',
          controller: _phoneC,
          keyboardType: TextInputType.phone,
          formatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(10),
          ],
          onChanged: _signup.setPhone,
          value: s.phone,
          error: s.phoneError,
        )),
        _inset(_field(
          icon: Icons.lock_outline,
          hint: 'Password',
          controller: _passC,
          keyboardType: TextInputType.visiblePassword,
          obscure: _hidePassword,
          onToggleObscure: () =>
              setState(() => _hidePassword = !_hidePassword),
          onChanged: _signup.setPassword,
          value: s.password,
          error: s.passwordError,
        )),
        _inset(_field(
          icon: Icons.lock_outline,
          hint: 'Confirm Password',
          controller: _confirmC,
          keyboardType: TextInputType.visiblePassword,
          obscure: _hideConfirm,
          onToggleObscure: () =>
              setState(() => _hideConfirm = !_hideConfirm),
          onChanged: _signup.setConfirmPassword,
          value: s.confirmPassword,
          error: s.confirmError,
          last: true,
        )),
        if (s.error != null)
          Padding(
            padding: const EdgeInsets.only(top: 2, bottom: 4),
            child: context.reusableText(
              text: s.error!,
              role: AppTextRole.body,
              fontWeight: FontWeight.w400,
              fontSize: 12.5,
              color: AppColors.lightError,
              textAlign: TextAlign.center,
            ),
          ),
        const SizedBox(height: 14),
        _inset(
          _PillButton(
            text: 'Continue',
            enabled: s.isValid,
            loading: s.isLoading,
            onTap: _handleDone,
          ),
        ),
        const SizedBox(height: 14),
        Center(
          child: Text.rich(
            TextSpan(
              style: appTs(
                role: AppTextRole.body,
                fontSize: 14,
                letterSpacing: 0.2,
                color: AppColors.lightTextSoft,
              ),
              children: [
                const TextSpan(text: 'Already have an account? '),
                TextSpan(
                  text: 'Login',
                  recognizer: _loginTap,
                  style: const TextStyle(
                    color: AppColors.lightText,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Step 2 / 3 — OTP verification (email, then mobile)
  // ---------------------------------------------------------------------------

  Widget _buildOtpStep(SignupState s) {
    final isEmail = s.step == SignupStep.verifyEmail;
    return Column(
      key: ValueKey('otp-step-${s.step.name}'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _title(isEmail ? 'Verify your\nemail' : 'Verify your\nmobile number'),
        const SizedBox(height: 11),
        _subtitle('We’ve sent a ${SignupNotifier.otpLength}-digit OTP to '
            '${s.otpTarget}. Enter it below to continue.'),
        const SizedBox(height: 34),
        _buildOtpBoxes(s),
        SizedBox(
          height: 36,
          child: Align(
            alignment: Alignment.bottomCenter,
            child: s.error == null
                ? null
                : context.reusableText(
              text: s.error!,
              role: AppTextRole.body,
              fontWeight: FontWeight.w400,
              fontSize: 12.5,
              color: AppColors.lightError,
              textAlign: TextAlign.center,
            ),
          ),
        ),
        _buildResendRow(s),
        const SizedBox(height: 28),
        _inset(
          _PillButton(
            text: isEmail ? 'Verify Email' : 'Verify & Create Account',
            enabled: s.otpComplete,
            loading: s.isLoading,
            onTap: _handleVerify,
          ),
        ),
        const SizedBox(height: 14),
        Center(
          child: GestureDetector(
            onTap: _backToForm,
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
              child: context.reusableText(
                text: isEmail ? 'Change email' : 'Change details',
                role: AppTextRole.body,
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.lightText,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildOtpBoxes(SignupState s) {
    return Center(
      child: Stack(
        alignment: Alignment.center,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (int i = 0; i < SignupNotifier.otpLength; i++) ...[
                if (i > 0) const SizedBox(width: 17),
                _otpBox(i, s.otp),
              ],
            ],
          ),
          // Invisible field that captures the keyboard input.
          Positioned.fill(
            child: Opacity(
              opacity: 0,
              child: TextField(
                controller: _otpController,
                focusNode: _otpFocus,
                autofocus: true,
                keyboardType: TextInputType.number,
                showCursor: false,
                enableInteractiveSelection: false,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(SignupNotifier.otpLength),
                ],
                onChanged: _signup.setOtp,
                decoration: const InputDecoration(
                  border: InputBorder.none,
                  counterText: '',
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _otpBox(int index, String otp) {
    final length = otp.length;
    final filled = index < length;
    final active = _otpFocus.hasFocus &&
        index ==
            (length >= SignupNotifier.otpLength
                ? SignupNotifier.otpLength - 1
                : length);

    return Container(
      width: 37,
      height: 37,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.white,
        shape: BoxShape.circle,
        border: Border.all(
          color: active ? AppColors.lightText : AppColors.otpBorder,
          width: active ? 1.5 : 1,
        ),
      ),
      child: filled
          ? context.reusableText(
        text: otp[index],
        role: AppTextRole.heading,
        fontSize: 17,
        fontWeight: FontWeight.w700,
        color: AppColors.lightText,
      )
          : null,
    );
  }

  Widget _buildResendRow(SignupState s) {
    final base = appTs(
      role: AppTextRole.body,
      fontSize: 15,
      letterSpacing: 0.3,
      color: AppColors.lightTextSoft,
    );
    final bold = base.copyWith(
      fontWeight: FontWeight.w700,
      color: AppColors.lightText,
    );

    if (s.resendLeft > 0) {
      final left = s.resendLeft;
      return Center(
        child: Text.rich(
          TextSpan(
            style: base,
            children: [
              TextSpan(text: 'Resend OTP', style: bold),
              TextSpan(text: ' in $left ${left == 1 ? 'second' : 'seconds'}'),
            ],
          ),
        ),
      );
    }

    return Center(
      child: GestureDetector(
        onTap: _handleResend,
        behavior: HitTestBehavior.opaque,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
          child: Text('Resend OTP', style: bold),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Input field (white pill, icon + divider + text) with optional error line
  // ---------------------------------------------------------------------------

  Widget _field({
    required IconData icon,
    required String hint,
    required TextEditingController controller,
    required TextInputType keyboardType,
    required ValueChanged<String> onChanged,
    required String value,
    required String? error,
    List<TextInputFormatter>? formatters,
    TextCapitalization capitalization = TextCapitalization.none,
    bool obscure = false,
    VoidCallback? onToggleObscure,
    bool last = false,
  }) {
    // Only show an error once the user has typed something in that field.
    final showError = value.isNotEmpty && error != null;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 46,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(40),
            ),
            child: Row(
              children: [
                Icon(icon, size: 18, color: AppColors.lightHint),
                Container(
                  width: 1,
                  height: 12,
                  margin: const EdgeInsets.symmetric(horizontal: 9),
                  color: AppColors.inputDivider,
                ),
                Expanded(
                  child: TextField(
                    controller: controller,
                    keyboardType: keyboardType,
                    textInputAction:
                    last ? TextInputAction.done : TextInputAction.next,
                    textCapitalization: capitalization,
                    textAlignVertical: TextAlignVertical.center,
                    obscureText: obscure,
                    enableSuggestions: !obscure,
                    autocorrect: false,
                    cursorColor: AppColors.lightText,
                    inputFormatters: formatters,
                    onChanged: onChanged,
                    style: appTs(
                      role: AppTextRole.body,
                      fontSize: 15,
                      letterSpacing: 0.4,
                      color: AppColors.lightText,
                    ),
                    decoration: InputDecoration(
                      isCollapsed: true,
                      filled: false,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      hintText: hint,
                      hintStyle: appTs(
                        role: AppTextRole.body,
                        fontSize: 15,
                        letterSpacing: 0.4,
                        color: AppColors.lightHint,
                      ),
                    ),
                  ),
                ),
                if (onToggleObscure != null)
                  GestureDetector(
                    onTap: onToggleObscure,
                    behavior: HitTestBehavior.opaque,
                    child: Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: Icon(
                        obscure
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        size: 18,
                        color: AppColors.lightHint,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (showError)
            Padding(
              padding: const EdgeInsets.only(top: 4, left: 16),
              child: context.reusableText(
                text: error,
                role: AppTextRole.body,
                fontWeight: FontWeight.w400,
                fontSize: 12,
                color: AppColors.lightError,
              ),
            ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Shared text pieces
  // ---------------------------------------------------------------------------

  Widget _inset(Widget child) =>
      Padding(padding: const EdgeInsets.symmetric(horizontal: 34), child: child);

  Widget _title(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: context.reusableText(
        text: text,
        role: AppTextRole.heading,
        fontSize: 30,
        fontWeight: FontWeight.w700,
        height: 1.4,
        letterSpacing: -0.3,
        color: AppColors.lightText,
        textAlign: TextAlign.center,
      ),
    );
  }

  Widget _subtitle(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: context.reusableText(
        text: text,
        role: AppTextRole.body,
        fontWeight: FontWeight.w400,
        fontSize: 17,
        height: 1.4,
        letterSpacing: 0.3,
        color: AppColors.lightTextSoft,
        textAlign: TextAlign.center,
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Pill button (grey when disabled, dark when enabled)
// -----------------------------------------------------------------------------

class _PillButton extends StatelessWidget {
  final String text;
  final bool enabled;
  final bool loading;
  final VoidCallback onTap;

  const _PillButton({
    required this.text,
    required this.enabled,
    required this.loading,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 46,
      child: Material(
        color: enabled ? AppColors.buttonEnabled : AppColors.buttonDisabled,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: enabled && !loading ? onTap : null,
          child: Center(
            child: loading
                ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.white,
              ),
            )
                : context.reusableText(
              text: text,
              role: AppTextRole.body,
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.white,
            ),
          ),
        ),
      ),
    );
  }
}