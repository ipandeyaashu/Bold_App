import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/widgets/top_snackbar.dart';
import '../../providers/auth_provider.dart';
import '../../providers/forgot_password_provider.dart';
import '../widgets/auth_widgets.dart';
import 'verify_otp_screen.dart';

/// Forgot password — step 1 of 3: ask for the email, call
/// POST /api/v1/auth/forgot-password, then open Verify OTP.
class ForgotPasswordScreen extends ConsumerStatefulWidget {
  /// Email typed on the login screen (pre-filled when valid).
  final String? initialEmail;

  const ForgotPasswordScreen({super.key, this.initialEmail});

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _emailC = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialEmail?.trim() ?? '';
    if (AuthNotifier.emailRegex.hasMatch(initial)) _emailC.text = initial;
    _emailC.addListener(() {
      if (mounted) setState(() => _error = null);
    });
  }

  @override
  void dispose() {
    _emailC.dispose();
    super.dispose();
  }

  bool get _valid => AuthNotifier.emailRegex.hasMatch(_emailC.text.trim());

  Future<void> _submit() async {
    if (_loading) return;
    FocusScope.of(context).unfocus();
    if (!_valid) {
      setState(() => _error = 'Enter a valid email address.');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });

    final result =
    await ref.read(forgotPasswordProvider.notifier).sendOtp(_emailC.text);
    if (!mounted) return;
    setState(() => _loading = false);

    if (!result.ok) {
      setState(() => _error = result.error);
      return;
    }
    // Shows the OTP at the top; it stays visible on the next page.
    TopSnackBar.show(context, result.otpMessage);
    Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => const VerifyOtpScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Keeps the flow state alive; selecting one field avoids rebuilding on
    // every resend-timer tick.
    ref.watch(forgotPasswordProvider.select((s) => s.identifier));

    return AuthSheetScaffold(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AuthTitle('Forgot password?'),
          const SizedBox(height: 11),
          const AuthSubtitle(
            'Enter your registered email and we’ll send you an OTP.',
          ),
          const SizedBox(height: 28),
          AuthInset(
            child: AuthTextField(
              controller: _emailC,
              hint: 'Email',
              icon: Icons.mail_outline,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.done,
              enabled: !_loading,
              formatters: [FilteringTextInputFormatter.deny(RegExp(r'\s'))],
              onSubmitted: (_) => _submit(),
            ),
          ),
          AuthErrorText(_error),
          const SizedBox(height: 14),
          AuthInset(
            child: AuthPillButton(
              text: 'Send OTP',
              enabled: _valid,
              loading: _loading,
              onTap: _submit,
            ),
          ),
          const SizedBox(height: 14),
          AuthFooterLink(
            lead: 'Remember your password? ',
            action: 'Login',
            onTap: () => Navigator.maybePop(context),
          ),
        ],
      ),
    );
  }
}