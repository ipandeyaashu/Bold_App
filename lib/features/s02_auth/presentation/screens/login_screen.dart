import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/gradient_background.dart';
import '../../providers/auth_provider.dart';

/// S02 — Authentication
///
///  • Step 1: phone number entry  ("Welcome to BOLD!")
///  • Step 2: 4-digit OTP verification ("Making sure it's you")
///  • Consent to Terms & Conditions is implied by continuing.
///  • Broker authentication is separate and uses the provider-approved flow.
///
/// Flow state (phone, otp, loading, error, resend timer) lives in
/// [authProvider]; this widget only owns the text controllers / focus node.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _phoneController = TextEditingController();
  final _otpController = TextEditingController();
  final _otpFocus = FocusNode();
  late final TapGestureRecognizer _termsTap;

  AuthNotifier get _auth => ref.read(authProvider.notifier);

  @override
  void initState() {
    super.initState();
    _termsTap = TapGestureRecognizer()
      ..onTap = () => _showPolicy('Terms and Conditions');
    _otpFocus.addListener(() {
      if (mounted) setState(() {}); // re-draw the active OTP box
    });
  }

  @override
  void dispose() {
    _termsTap.dispose();
    _phoneController.dispose();
    _otpController.dispose();
    _otpFocus.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // Actions (logic lives in AuthNotifier)
  // ---------------------------------------------------------------------------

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

    return PopScope(
      canPop: !auth.otpSent,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _backToPhone();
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
                  child: _buildSheet(mq, auth),
                ),
              ],
            ),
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
    final bottomPad = keyboard > 0 ? keyboard + 16 : 48 + mq.padding.bottom;

    return Container(
      width: double.infinity,
      decoration: frostedSheetDecoration,
      padding: EdgeInsets.only(top: 34, bottom: bottomPad),
      child: SingleChildScrollView(
        child: AnimatedSize(
          duration: const Duration(milliseconds: 220),
          alignment: Alignment.bottomCenter,
          child: auth.otpSent ? _buildOtpStep(auth) : _buildPhoneStep(auth),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Step 1 — Phone
  // ---------------------------------------------------------------------------

  Widget _buildPhoneStep(AuthState auth) {
    final keyboardOpen = MediaQuery.of(context).viewInsets.bottom > 0;
    final gap = keyboardOpen ? 28.0 : 124.0;

    return Column(
      key: const ValueKey('phone-step'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _title('Welcome to BOLD!'),
        const SizedBox(height: 11),
        _subtitle('Begin your journey with us into the world of stock options.'),
        const SizedBox(height: 33),
        _inset(_buildPhoneField()),
        SizedBox(
          height: gap,
          child: Align(
            alignment: Alignment.topCenter,
            child: auth.error == null
                ? null
                : Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(
                auth.error!,
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                  fontSize: 12.5,
                  color: AppColors.lightError,
                ),
              ),
            ),
          ),
        ),
        _inset(
          _PillButton(
            text: 'Login/Sign Up',
            enabled: auth.phoneComplete,
            loading: auth.isLoading,
            onTap: _handleSendOtp,
          ),
        ),
        const SizedBox(height: 9),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Text.rich(
            TextSpan(
              style: GoogleFonts.inter(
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

  Widget _buildPhoneField() {
    return Container(
      height: 38,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(40),
      ),
      child: Row(
        children: [
          const Icon(Icons.phone_outlined, size: 18, color: AppColors.lightHint),
          Container(
            width: 1,
            height: 12,
            margin: const EdgeInsets.symmetric(horizontal: 9),
            color: AppColors.inputDivider,
          ),
          Expanded(
            child: TextField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              textAlignVertical: TextAlignVertical.center,
              cursorColor: AppColors.lightText,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(AuthNotifier.phoneLength),
              ],
              style: GoogleFonts.inter(
                fontSize: 15,
                letterSpacing: 0.4,
                color: AppColors.lightText,
              ),
              onChanged: _auth.setPhone,
              decoration: InputDecoration(
                isCollapsed: true,
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                hintText: 'Phone Number',
                hintStyle: GoogleFonts.inter(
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

  // ---------------------------------------------------------------------------
  // Step 2 — OTP
  // ---------------------------------------------------------------------------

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
              style: GoogleFonts.inter(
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
        style: GoogleFonts.sora(
          fontSize: 17,
          fontWeight: FontWeight.w700,
          color: AppColors.lightText,
        ),
      )
          : null,
    );
  }

  Widget _buildResendRow(AuthState auth) {
    final base = GoogleFonts.inter(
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

  // ---------------------------------------------------------------------------
  // Shared text pieces
  // ---------------------------------------------------------------------------

  Widget _inset(Widget child) =>
      Padding(padding: const EdgeInsets.symmetric(horizontal: 34), child: child);

  Widget _title(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: GoogleFonts.sora(
          fontSize: 30,
          fontWeight: FontWeight.w700,
          height: 1.4,
          letterSpacing: -0.3,
          color: AppColors.lightText,
        ),
      ),
    );
  }

  Widget _subtitle(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: GoogleFonts.inter(
          fontSize: 17,
          height: 1.4,
          letterSpacing: 0.3,
          color: AppColors.lightTextSoft,
        ),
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
                : Text(
              text,
              style: GoogleFonts.inter(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }
}