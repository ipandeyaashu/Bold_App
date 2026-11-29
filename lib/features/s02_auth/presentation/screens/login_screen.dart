import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/gradient_background.dart';
import '../../providers/auth_provider.dart';
import '../../../../core/theme/app_text.dart';

/// S02 — Authentication
///
///  • ACTIVE   : email + password login, then straight into the app.
///  • COMMENTED: mobile-number field and phone → OTP flow (kept below so it can be restored later).
///  • Consent to Terms & Conditions is implied by continuing.
///
/// Flow state (email, password, loading, error) lives in [authProvider];
/// this widget only owns the text controllers and the show/hide toggle.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _emailController = TextEditingController();
  // final _phoneController = TextEditingController(); // MOBILE LOGIN (commented)
  final _passwordController = TextEditingController();
  bool _hidePassword = true;
  late final TapGestureRecognizer _termsTap;
  late final TapGestureRecognizer _signupTap;

  // OTP: controllers / focus (uncomment with the OTP blocks)
  // final _otpController = TextEditingController();
  // final _otpFocus = FocusNode();

  AuthNotifier get _auth => ref.read(authProvider.notifier);

  @override
  void initState() {
    super.initState();
    _termsTap = TapGestureRecognizer()
      ..onTap = () => _showPolicy('Terms and Conditions');
    _signupTap = TapGestureRecognizer()
      ..onTap = () => Navigator.pushReplacementNamed(context, '/signup');

    // OTP:
    // _otpFocus.addListener(() {
    //   if (mounted) setState(() {}); // re-draw the active OTP box
    // });
  }

  @override
  void dispose() {
    _termsTap.dispose();
    _signupTap.dispose();
    _emailController.dispose();
    // _phoneController.dispose(); // MOBILE LOGIN (commented)
    _passwordController.dispose();
    // OTP:
    // _otpController.dispose();
    // _otpFocus.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // Actions (logic lives in AuthNotifier)
  // ---------------------------------------------------------------------------

  Future<void> _handleLogin() async {
    FocusScope.of(context).unfocus();
    final ok = await _auth.loginWithPassword();
    if (!mounted || !ok) return;
    // Straight into the app (no OTP, no personalization step).
    Navigator.pushNamedAndRemoveUntil(
      context,
      '/dashboard',
          (route) => false,
    );
  }

  /* ───────────────────────── OTP ACTIONS (kept for later) ─────────────────────

  Future<void> _handleSendOtp() async {
    FocusScope.of(context).unfocus();
    await _auth.sendOtp();
    if (mounted) _otpController.clear();
  }

  void _handleResendOtp() {
    _auth.resendOtp();
    _otpController.clear();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('A new OTP has been sent.')),
    );
  }

  Future<void> _handleVerifyOtp() async {
    final ok = await _auth.verifyOtp();
    if (!mounted || !ok) return;
    Navigator.pushNamedAndRemoveUntil(
      context,
      '/personalization',
          (route) => false,
    );
  }

  void _backToPhone() {
    _auth.backToPhone();
    _otpController.clear();
  }
  ─────────────────────────────────────────────────────────────────────────── */

  void _showPolicy(String title) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: AppTypography.titleLarge),
            const SizedBox(height: 12),
            Text(
              'The full $title document opens here. '
                  'Link this sheet to your hosted policy page or an in-app viewer.',
              style: AppTypography.bodySmall,
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Build
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final mq = MediaQuery.of(context);

    // OTP: wrap the Scaffold again with this to handle back from the OTP step.
    // return PopScope(
    //   canPop: !auth.otpSent,
    //   onPopInvokedWithResult: (didPop, _) {
    //     if (!didPop) _backToPhone();
    //   },
    //   child: ...
    return AnnotatedRegion<SystemUiOverlayStyle>(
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
                child: _buildSheet(mq, auth),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// App logo (top-left). The asset has padding around the rounded tile, so it
  /// is scaled up and clipped to show just the tile.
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

  Widget _buildSheet(MediaQueryData mq, AuthState auth) {
    final keyboard = mq.viewInsets.bottom;
    final bottomPad = keyboard > 0 ? keyboard + 16 : 36 + mq.padding.bottom;

    return Container(
      width: double.infinity,
      decoration: frostedSheetDecoration,
      padding: EdgeInsets.only(top: 34, bottom: bottomPad),
      child: SingleChildScrollView(
        child: AnimatedSize(
          duration: const Duration(milliseconds: 220),
          alignment: Alignment.bottomCenter,
          // OTP: auth.otpSent ? _buildOtpStep(auth) : _buildLoginStep(auth)
          child: _buildLoginStep(auth),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Password login step
  // ---------------------------------------------------------------------------

  Widget _buildLoginStep(AuthState auth) {
    final keyboardOpen = MediaQuery.of(context).viewInsets.bottom > 0;
    final gap = keyboardOpen ? 16.0 : 40.0; // min space between link and button

    return Column(
      key: const ValueKey('login-step'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _title('Welcome back!'),
        const SizedBox(height: 11),
        _subtitle('Login with your email and password.'),
        const SizedBox(height: 28),
        _inset(_buildEmailField()),
        // MOBILE LOGIN (commented): _inset(_buildPhoneField()),
        const SizedBox(height: 14),
        _inset(_buildPasswordField()),
        _buildForgotPasswordLink(),
        // Error area: reserves at least [gap] but grows to fit the message,
        // so the error never slides behind the Login button.
        ConstrainedBox(
          constraints: BoxConstraints(minHeight: gap),
          child: auth.error == null
              ? null
              : Padding(
            padding: const EdgeInsets.fromLTRB(34, 8, 34, 14),
            child: context.reusableText(
              text: auth.error!,
              role: AppTextRole.body,
              fontWeight: FontWeight.w400,
              fontSize: 12.5,
              color: AppColors.lightError,
              textAlign: TextAlign.center,
            ),
          ),
        ),
        _inset(
          _PillButton(
            text: 'Login',
            enabled: auth.canLogin,
            loading: auth.isLoading,
            onTap: _handleLogin,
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
                const TextSpan(text: 'Don’t have an account? '),
                TextSpan(
                  text: 'Sign Up',
                  recognizer: _signupTap,
                  style: const TextStyle(
                    color: AppColors.lightText,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 9),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Text.rich(
            TextSpan(
              style: appTs(
                role: AppTextRole.body,
                fontSize: 13,
                letterSpacing: 0.2,
                color: AppColors.lightTextSoft,
              ),
              children: [
                const TextSpan(text: 'By continuing, you are agreeing to our '),
                TextSpan(
                  text: 'Terms and Conditions.',
                  recognizer: _termsTap,
                  style: const TextStyle(
                    color: AppColors.lightText,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }

  /// "Forgot password?" — opens the 3-step reset flow, passing along the
  /// email typed so far.
  Widget _buildForgotPasswordLink() {
    return Padding(
      padding: const EdgeInsets.only(right: 34, top: 6),
      child: Align(
        alignment: Alignment.centerRight,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            FocusScope.of(context).unfocus();
            Navigator.pushNamed(
              context,
              '/forgot_password',
              arguments: _emailController.text.trim(),
            );
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
            child: Text(
              'Forgot password?',
              style: appTs(
                role: AppTextRole.body,
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.2,
                color: AppColors.lightText,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmailField() {
    return Container(
      height: 46,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(40),
      ),
      child: Row(
        children: [
          const Icon(Icons.mail_outline, size: 18, color: AppColors.lightHint),
          Container(
            width: 1,
            height: 12,
            margin: const EdgeInsets.symmetric(horizontal: 9),
            color: AppColors.inputDivider,
          ),
          Expanded(
            child: TextField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              textAlignVertical: TextAlignVertical.center,
              autocorrect: false,
              cursorColor: AppColors.lightText,
              inputFormatters: [
                FilteringTextInputFormatter.deny(RegExp(r'\s')),
              ],
              style: appTs(
                role: AppTextRole.body,
                fontSize: 15,
                letterSpacing: 0.4,
                color: AppColors.lightText,
              ),
              onChanged: _auth.setEmail,
              decoration: InputDecoration(
                isCollapsed: true,
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                hintText: 'Email',
                hintStyle: appTs(
                  role: AppTextRole.body,
                  fontSize: 15,
                  letterSpacing: 0.4,
                  color: AppColors.lightHint,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // MOBILE LOGIN (commented) — restore together with setPhone in auth_provider.dart
  // Widget _buildPhoneField() {
  //   return Container(
  //     height: 46,
  //     padding: const EdgeInsets.symmetric(horizontal: 16),
  //     decoration: BoxDecoration(
  //       color: AppColors.white,
  //       borderRadius: BorderRadius.circular(40),
  //     ),
  //     child: Row(
  //       children: [
  //         const Icon(Icons.phone_outlined, size: 18, color: AppColors.lightHint),
  //         Container(
  //           width: 1,
  //           height: 12,
  //           margin: const EdgeInsets.symmetric(horizontal: 9),
  //           color: AppColors.inputDivider,
  //         ),
  //         Expanded(
  //           child: TextField(
  //             controller: _phoneController,
  //             keyboardType: TextInputType.phone,
  //             textInputAction: TextInputAction.next,
  //             textAlignVertical: TextAlignVertical.center,
  //             cursorColor: AppColors.lightText,
  //             inputFormatters: [
  //               FilteringTextInputFormatter.digitsOnly,
  //               LengthLimitingTextInputFormatter(AuthNotifier.phoneLength),
  //             ],
  //             style: appTs(role: AppTextRole.body,
  //               fontSize: 15,
  //               letterSpacing: 0.4,
  //               color: AppColors.lightText,
  //             ),
  //             onChanged: _auth.setPhone,
  //             decoration: InputDecoration(
  //               isCollapsed: true,
  //               filled: false,
  //               border: InputBorder.none,
  //               enabledBorder: InputBorder.none,
  //               focusedBorder: InputBorder.none,
  //               hintText: 'Mobile Number',
  //               hintStyle: appTs(role: AppTextRole.body,
  //                 fontSize: 15,
  //                 letterSpacing: 0.4,
  //                 color: AppColors.lightHint,
  //               ),
  //             ),
  //           ),
  //         ),
  //       ],
  //     ),
  //   );
  // }

  Widget _buildPasswordField() {
    return Container(
      height: 46,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(40),
      ),
      child: Row(
        children: [
          const Icon(Icons.lock_outline, size: 18, color: AppColors.lightHint),
          Container(
            width: 1,
            height: 12,
            margin: const EdgeInsets.symmetric(horizontal: 9),
            color: AppColors.inputDivider,
          ),
          Expanded(
            child: TextField(
              controller: _passwordController,
              obscureText: _hidePassword,
              enableSuggestions: false,
              autocorrect: false,
              keyboardType: TextInputType.visiblePassword,
              textInputAction: TextInputAction.done,
              textAlignVertical: TextAlignVertical.center,
              cursorColor: AppColors.lightText,
              style: appTs(
                role: AppTextRole.body,
                fontSize: 15,
                letterSpacing: 0.4,
                color: AppColors.lightText,
              ),
              onChanged: _auth.setPassword,
              onSubmitted: (_) {
                if (ref.read(authProvider).canLogin) _handleLogin();
              },
              decoration: InputDecoration(
                isCollapsed: true,
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                hintText: 'Password',
                hintStyle: appTs(
                  role: AppTextRole.body,
                  fontSize: 15,
                  letterSpacing: 0.4,
                  color: AppColors.lightHint,
                ),
              ),
            ),
          ),
          GestureDetector(
            onTap: () => setState(() => _hidePassword = !_hidePassword),
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: const EdgeInsets.only(left: 8),
              child: Icon(
                _hidePassword
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                size: 18,
                color: AppColors.lightHint,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /* ═══════════════════════════════════════════════════════════════════════════
     OTP UI — kept for later. To bring OTP login back:
       1. Uncomment this block, the OTP actions, the OTP controllers/focus,
          and the PopScope in build().
       2. In _buildSheet use: auth.otpSent ? _buildOtpStep(auth) : _buildLoginStep(auth)
       3. Restore the OTP code in auth_provider.dart.
     (_buildLoginStep's button can call _handleSendOtp instead of _handleLogin.)
     ═══════════════════════════════════════════════════════════════════════════

  Widget _buildOtpStep(AuthState auth) {
    return Column(
      key: const ValueKey('otp-step'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _title('Making sure\nit’s you 👀'),
        const SizedBox(height: 11),
        _subtitle(
          'We’ve sent an OTP to your registered mobile number. '
              'Enter it below to login.',
        ),
        const SizedBox(height: 34),
        _buildOtpBoxes(auth),
        SizedBox(
          height: 36,
          child: Align(
            alignment: Alignment.bottomCenter,
            child: auth.error == null
                ? null
                : Text(
              auth.error!,
              textAlign: TextAlign.center,
              style: appTs(role: AppTextRole.body,
                fontSize: 12.5,
                color: AppColors.lightError,
              ),
            ),
          ),
        ),
        _buildResendRow(auth),
        const SizedBox(height: 45),
        _inset(
          _PillButton(
            text: 'Continue',
            enabled: auth.otpComplete,
            loading: auth.isLoading,
            onTap: _handleVerifyOtp,
          ),
        ),
      ],
    );
  }

  Widget _buildOtpBoxes(AuthState auth) {
    return Center(
      child: Stack(
        alignment: Alignment.center,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (int i = 0; i < AuthNotifier.otpLength; i++) ...[
                if (i > 0) const SizedBox(width: 17),
                _otpBox(i, auth.otp),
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
                  LengthLimitingTextInputFormatter(AuthNotifier.otpLength),
                ],
                onChanged: _auth.setOtp,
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
            (length >= AuthNotifier.otpLength
                ? AuthNotifier.otpLength - 1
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
          ? Text(
        otp[index],
        style: appTs(role: AppTextRole.heading,
          fontSize: 17,
          fontWeight: FontWeight.w700,
          color: AppColors.lightText,
        ),
      )
          : null,
    );
  }

  Widget _buildResendRow(AuthState auth) {
    final base = appTs(role: AppTextRole.body,
      fontSize: 15,
      letterSpacing: 0.3,
      color: AppColors.lightTextSoft,
    );
    final bold = base.copyWith(
      fontWeight: FontWeight.w700,
      color: AppColors.lightText,
    );

    if (auth.resendLeft > 0) {
      final left = auth.resendLeft;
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
        onTap: _handleResendOtp,
        behavior: HitTestBehavior.opaque,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
          child: Text('Resend OTP', style: bold),
        ),
      ),
    );
  }
  ═══════════════════════════════════════════════════════════════════════════ */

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