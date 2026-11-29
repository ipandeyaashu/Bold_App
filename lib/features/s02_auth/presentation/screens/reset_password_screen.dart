import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/widgets/top_snackbar.dart';
import '../../providers/forgot_password_provider.dart';
import '../widgets/auth_widgets.dart';

/// Forgot password — step 3 of 3: choose a new password, call
/// POST /api/v1/auth/reset-password, then go back to Login.
class ResetPasswordScreen extends ConsumerStatefulWidget {
  const ResetPasswordScreen({super.key});

  @override
  ConsumerState<ResetPasswordScreen> createState() =>
      _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends ConsumerState<ResetPasswordScreen> {
  final _newC = TextEditingController();
  final _confirmC = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    for (final c in [_newC, _confirmC]) {
      c.addListener(() {
        if (mounted) setState(() => _error = null);
      });
    }
  }

  @override
  void dispose() {
    _newC.dispose();
    _confirmC.dispose();
    super.dispose();
  }

  bool get _filled => _newC.text.isNotEmpty && _confirmC.text.isNotEmpty;

  /// Same rules as sign-up.
  String? _validate() {
    final p = _newC.text;
    if (p.length < 8) return 'Use at least 8 characters.';
    if (!RegExp(r'[A-Za-z]').hasMatch(p) || !RegExp(r'\d').hasMatch(p)) {
      return 'Include at least one letter and one number.';
    }
    if (_confirmC.text != p) return 'Passwords do not match.';
    return null;
  }

  Future<void> _submit() async {
    if (_loading) return;
    FocusScope.of(context).unfocus();
    final invalid = _validate();
    if (invalid != null) {
      setState(() => _error = invalid);
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });

    final result =
    await ref.read(forgotPasswordProvider.notifier).resetPassword(_newC.text);
    if (!mounted) return;

    if (!result.ok) {
      setState(() {
        _loading = false;
        _error = result.error; // exact server message (e.g. token expired)
      });
      return;
    }
    TopSnackBar.show(context, 'Password reset successfully. Please log in.');
    Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
  }

  @override
  Widget build(BuildContext context) {
    // Keeps the reset token alive without rebuilding on timer ticks.
    ref.watch(forgotPasswordProvider.select((s) => s.resetToken));

    return AuthSheetScaffold(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AuthTitle('Reset password'),
          const SizedBox(height: 11),
          const AuthSubtitle(
            'Create a new password with at least 8 characters, a letter and a number.',
          ),
          const SizedBox(height: 28),
          AuthInset(
            child: AuthTextField(
              controller: _newC,
              hint: 'New password',
              icon: Icons.lock_outline,
              isPassword: true,
              enabled: !_loading,
            ),
          ),
          const SizedBox(height: 14),
          AuthInset(
            child: AuthTextField(
              controller: _confirmC,
              hint: 'Confirm password',
              icon: Icons.lock_outline,
              isPassword: true,
              enabled: !_loading,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _submit(),
            ),
          ),
          AuthErrorText(_error),
          const SizedBox(height: 14),
          AuthInset(
            child: AuthPillButton(
              text: 'Reset Password',
              enabled: _filled,
              loading: _loading,
              onTap: _submit,
            ),
          ),
          const SizedBox(height: 14),
          AuthFooterLink(
            lead: 'Back to ',
            action: 'Login',
            onTap: () => Navigator.pushNamedAndRemoveUntil(
              context,
              '/login',
                  (route) => false,
            ),
          ),
        ],
      ),
    );
  }
}