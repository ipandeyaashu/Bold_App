import 'dart:async';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/bold_button.dart';

/// S02 — Authentication
///
/// Per brief:
///  • Phone/email login and OTP verification; account recovery and session management.
///  • Consent to privacy policy and terms.
///  • Broker authentication is separate and uses the provider-approved flow.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

enum _LoginMethod { phone, email }

class _LoginScreenState extends State<LoginScreen> {
  static const int _resendSeconds = 30;

  final _idController = TextEditingController();
  final _otpController = TextEditingController();
  late final TapGestureRecognizer _termsTap;
  late final TapGestureRecognizer _privacyTap;

  _LoginMethod _method = _LoginMethod.phone;
  bool _otpSent = false;
  bool _isLoading = false;
  bool _consent = false;
  bool _keepSignedIn = true; // session management
  String? _error;
  int _resendLeft = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _termsTap = TapGestureRecognizer()
      ..onTap = () => _showPolicy('Terms of Service');
    _privacyTap = TapGestureRecognizer()
      ..onTap = () => _showPolicy('Privacy Policy');
  }

  @override
  void dispose() {
    _timer?.cancel();
    _termsTap.dispose();
    _privacyTap.dispose();
    _idController.dispose();
    _otpController.dispose();
    super.dispose();
  }

  bool get _isPhone => _method == _LoginMethod.phone;

  String get _identifier =>
      _isPhone ? '+91 ${_idController.text.trim()}' : _idController.text.trim();

  bool _validIdentifier() {
    final v = _idController.text.trim();
    if (_isPhone) return RegExp(r'^[6-9]\d{9}$').hasMatch(v);
    return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v);
  }

  void _startResendTimer() {
    _timer?.cancel();
    setState(() => _resendLeft = _resendSeconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return t.cancel();
      setState(() => _resendLeft--);
      if (_resendLeft <= 0) t.cancel();
    });
  }

  void _handleSendOtp() {
    if (!_validIdentifier()) {
      setState(() => _error = _isPhone
          ? 'Enter a valid 10-digit mobile number.'
          : 'Enter a valid email address.');
      return;
    }
    if (!_consent) {
      setState(() => _error =
      'Please accept the Terms of Service and Privacy Policy to continue.');
      return;
    }
    setState(() {
      _error = null;
      _isLoading = true;
    });
    Future.delayed(const Duration(milliseconds: 600), () {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _otpSent = true;
      });
      _startResendTimer();
    });
  }

  void _handleVerifyOtp() {
    if (_otpController.text.trim().length != 6) {
      setState(() => _error = 'Enter the 6-digit code.');
      return;
    }
    setState(() {
      _error = null;
      _isLoading = true;
    });
    Future.delayed(const Duration(milliseconds: 600), () {
      if (!mounted) return;
      setState(() => _isLoading = false);
      Navigator.pushNamedAndRemoveUntil(
        context,
        '/personalization',
            (route) => false,
      );
    });
  }

  void _changeIdentifier() {
    _timer?.cancel();
    setState(() {
      _otpSent = false;
      _otpController.clear();
      _error = null;
    });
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

  /// Account recovery: lost access to phone/email.
  void _showRecoverySheet() {
    final controller = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
            24, 24, 24, 24 + MediaQuery.of(ctx).viewInsets.bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Account Recovery', style: AppTypography.titleLarge),
            const SizedBox(height: 8),
            Text(
              'Lost access to your number or email? Enter your registered '
                  'email or phone and we will send a recovery code to your '
                  'alternate verified contact.',
              style: AppTypography.bodySmall,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              style: AppTypography.bodyMedium,
              decoration: _decoration('Registered phone or email'),
            ),
            const SizedBox(height: 16),
            BoldButton(
              text: 'Send Recovery Code',
              onPressed: () {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Recovery code sent to your alternate contact.'),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    ).whenComplete(controller.dispose);
  }

  InputDecoration _decoration(String label, {String? prefix, String? hint}) {
    OutlineInputBorder border(Color c) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: BorderSide(color: c),
    );
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixText: prefix,
      prefixStyle: AppTypography.bodyMedium,
      labelStyle: AppTypography.bodySmall,
      hintStyle: AppTypography.bodyMedium.copyWith(color: AppColors.disabledText),
      filled: true,
      fillColor: AppColors.surface,
      counterText: '',
      border: border(AppColors.border),
      enabledBorder: border(AppColors.border),
      focusedBorder: border(AppColors.primaryBullish),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Authentication')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                _otpSent
                    ? 'Enter 6-Digit OTP'
                    : (_isPhone ? 'Sign In with Phone' : 'Sign In with Email'),
                style: AppTypography.titleLarge,
              ),
              const SizedBox(height: 8),
              Text(
                _otpSent
                    ? 'Enter the verification code sent to $_identifier'
                    : 'We will send a secure verification code to your '
                    '${_isPhone ? 'mobile number' : 'email address'}.',
                style: AppTypography.bodySmall,
              ),
              const SizedBox(height: 24),
              if (!_otpSent) _buildIdentifierStep() else _buildOtpStep(),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  style: AppTypography.bodySmall
                      .copyWith(color: AppColors.bearishLoss),
                ),
              ],
              const SizedBox(height: 24),
              _buildBrokerNote(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildIdentifierStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            _methodChip('Phone', _LoginMethod.phone),
            const SizedBox(width: 8),
            _methodChip('Email', _LoginMethod.email),
          ],
        ),
        const SizedBox(height: 16),
        TextField(
          key: ValueKey(_method),
          controller: _idController,
          keyboardType:
          _isPhone ? TextInputType.phone : TextInputType.emailAddress,
          maxLength: _isPhone ? 10 : null,
          style: AppTypography.bodyMedium,
          decoration: _decoration(
            _isPhone ? 'Mobile Number' : 'Email Address',
            prefix: _isPhone ? '+91  ' : null,
            hint: _isPhone ? '98765 43210' : 'name@example.com',
          ),
        ),
        const SizedBox(height: 16),
        _buildConsent(),
        const SizedBox(height: 8),
        _buildKeepSignedIn(),
        const SizedBox(height: 16),
        BoldButton(
          text: 'Request OTP',
          isLoading: _isLoading,
          onPressed: _handleSendOtp,
        ),
        const SizedBox(height: 8),
        Center(
          child: TextButton(
            onPressed: _showRecoverySheet,
            child: Text(
              'Trouble signing in? Recover account',
              style: AppTypography.bodySmall
                  .copyWith(color: AppColors.primaryBullish),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildOtpStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _otpController,
          keyboardType: TextInputType.number,
          maxLength: 6,
          autofocus: true,
          style: AppTypography.tabularFigures.copyWith(fontSize: 18),
          decoration: _decoration('6-Digit OTP'),
        ),
        const SizedBox(height: 16),
        BoldButton(
          text: 'Verify & Sign In',
          isLoading: _isLoading,
          onPressed: _handleVerifyOtp,
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            TextButton(
              onPressed: _changeIdentifier,
              child: Text(
                'Change ${_isPhone ? 'number' : 'email'}',
                style: AppTypography.bodySmall
                    .copyWith(color: AppColors.primaryBullish),
              ),
            ),
            TextButton(
              onPressed: _resendLeft > 0 ? null : _handleSendOtp,
              child: Text(
                _resendLeft > 0 ? 'Resend in ${_resendLeft}s' : 'Resend OTP',
                style: AppTypography.bodySmall.copyWith(
                  color: _resendLeft > 0
                      ? AppColors.disabledText
                      : AppColors.primaryBullish,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _methodChip(String label, _LoginMethod method) {
    final selected = _method == method;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      selectedColor: AppColors.elevatedSurface,
      backgroundColor: AppColors.surface,
      side: BorderSide(
        color: selected ? AppColors.primaryBullish : AppColors.border,
      ),
      labelStyle: AppTypography.bodySmall.copyWith(
        color: selected ? AppColors.primaryText : AppColors.secondaryText,
        fontWeight: FontWeight.w600,
      ),
      onSelected: (_) => setState(() {
        _method = method;
        _idController.clear();
        _error = null;
      }),
    );
  }

  /// Consent to privacy policy and terms (required before OTP).
  Widget _buildConsent() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 24,
          height: 24,
          child: Checkbox(
            value: _consent,
            activeColor: AppColors.primaryBullish,
            checkColor: Colors.black,
            side: const BorderSide(color: AppColors.border, width: 1.5),
            onChanged: (v) => setState(() {
              _consent = v ?? false;
              if (_consent) _error = null;
            }),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text.rich(
            TextSpan(
              style: AppTypography.bodySmall,
              children: [
                const TextSpan(text: 'I agree to the '),
                TextSpan(
                  text: 'Terms of Service',
                  recognizer: _termsTap,
                  style: const TextStyle(
                    color: AppColors.primaryBullish,
                    decoration: TextDecoration.underline,
                  ),
                ),
                const TextSpan(text: ' and '),
                TextSpan(
                  text: 'Privacy Policy',
                  recognizer: _privacyTap,
                  style: const TextStyle(
                    color: AppColors.primaryBullish,
                    decoration: TextDecoration.underline,
                  ),
                ),
                const TextSpan(text: '.'),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// Session management (login-time control).
  /// Active sessions list / sign-out-all live in Profile > Security (S20).
  Widget _buildKeepSignedIn() {
    return Row(
      children: [
        Expanded(
          child: Text('Keep me signed in on this device',
              style: AppTypography.bodySmall),
        ),
        Switch(
          value: _keepSignedIn,
          activeThumbColor: AppColors.primaryBullish,
          onChanged: (v) => setState(() => _keepSignedIn = v),
        ),
      ],
    );
  }

  /// Broker authentication is separate — uses provider-approved flow.
  Widget _buildBrokerNote() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline, size: 18, color: AppColors.accentBlue),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'This signs you in to BOLD only. Broker accounts are linked '
                  'separately later, using your broker\'s approved login. '
                  'BOLD never sees your broker password.',
              style: AppTypography.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}