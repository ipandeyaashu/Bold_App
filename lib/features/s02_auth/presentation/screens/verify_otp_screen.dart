import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/widgets/top_snackbar.dart';
import '../../providers/forgot_password_provider.dart';
import '../widgets/auth_widgets.dart';
import 'reset_password_screen.dart';

/// Forgot password — step 2 of 3: enter the OTP, call
/// POST /api/v1/auth/verify-otp, then open Reset Password.
class VerifyOtpScreen extends ConsumerStatefulWidget {
  const VerifyOtpScreen({super.key});

  @override
  ConsumerState<VerifyOtpScreen> createState() => _VerifyOtpScreenState();
}

class _VerifyOtpScreenState extends ConsumerState<VerifyOtpScreen> {
  static const int _length = ForgotPasswordNotifier.otpLength;

  final _otpC = TextEditingController();
  final _otpFocus = FocusNode();
  bool _loading = false;
  bool _resending = false;
  String? _error;

  @override
  void dispose() {
    _otpC.dispose();
    _otpFocus.dispose();
    super.dispose();
  }

  bool get _complete => _otpC.text.length == _length;

  void _onChanged(String _) {
    if (_error != null) setState(() => _error = null);
  }

  Future<void> _verify() async {
    if (_loading) return;
    if (!_complete) {
      setState(() => _error = 'Enter the $_length-digit OTP.');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _error = null;
    });

    final result =
    await ref.read(forgotPasswordProvider.notifier).verifyOtp(_otpC.text);
    if (!mounted) return;

    if (!result.ok) {
      setState(() {
        _loading = false;
        _error = result.error; // exact server message
      });
      return;
    }
    // Replace this page so the used OTP can't be re-submitted via Back.
    Navigator.pushReplacement(
      context,
      MaterialPageRoute<void>(builder: (_) => const ResetPasswordScreen()),
    );
  }

  Future<void> _resend() async {
    if (_resending || _loading) return;
    setState(() {
      _resending = true;
      _error = null;
    });
    final result = await ref.read(forgotPasswordProvider.notifier).resendOtp();
    if (!mounted) return;
    setState(() => _resending = false);

    if (result.ok) {
      _otpC.clear();
      _otpFocus.requestFocus();
      TopSnackBar.show(context, result.otpMessage);
    } else {
      setState(() => _error = result.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final flow = ref.watch(forgotPasswordProvider);

    return AuthSheetScaffold(
      child: ListenableBuilder(
        listenable: _otpC,
        builder: (context, _) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const AuthTitle('Verify OTP'),
            const SizedBox(height: 11),
            AuthSubtitle(
              flow.identifier.isEmpty
                  ? 'Enter the OTP to continue.'
                  : 'Enter the $_length-digit OTP for\n${flow.identifier}',
            ),
            const SizedBox(height: 30),
            AuthOtpBoxes(
              controller: _otpC,
              focusNode: _otpFocus,
              length: _length,
              enabled: !_loading,
              hasError: _error != null,
              onChanged: _onChanged,
            ),
            AuthErrorText(_error),
            _buildResendRow(flow.resendLeft),
            const SizedBox(height: 24),
            AuthInset(
              child: AuthPillButton(
                text: 'Verify',
                enabled: _complete,
                loading: _loading,
                onTap: _verify,
              ),
            ),
            const SizedBox(height: 14),
            AuthFooterLink(
              lead: 'Wrong email? ',
              action: 'Change',
              onTap: () => Navigator.maybePop(context),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResendRow(int left) {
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

    if (left > 0) {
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
        onTap: _resend,
        behavior: HitTestBehavior.opaque,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
          child: _resending
              ? const SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: AppColors.lightText,
            ),
          )
              : Text('Resend OTP', style: bold),
        ),
      ),
    );
  }
}