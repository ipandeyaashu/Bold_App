import 'package:flutter/material.dart';
import '../../helper/logger/app_logger.dart';
import '../network/api_client.dart';
import '../theme/app_text.dart';
import '../theme/theme_palette.dart';
import 'app_dialog.dart';

/// Dialog that asks for the current password and runs [onSubmit].
/// Open it through [AppDialogs.confirmWithPassword].
///
/// While [onSubmit] runs the popup cannot be dismissed. If it throws an
/// [ApiException], the message is shown under the field exactly as sent by
/// the server and the popup stays open.
class PasswordConfirmDialog extends StatefulWidget {
  final String title;
  final String message;
  final String confirmText;
  final IconData icon;
  final bool destructive;
  final Future<void> Function(String password) onSubmit;

  const PasswordConfirmDialog({
    super.key,
    required this.title,
    required this.message,
    required this.confirmText,
    required this.onSubmit,
    this.icon = Icons.lock_outline,
    this.destructive = true,
  });

  @override
  State<PasswordConfirmDialog> createState() => _PasswordConfirmDialogState();
}

class _PasswordConfirmDialogState extends State<PasswordConfirmDialog> {
  final _passwordC = TextEditingController();
  bool _hidePassword = true;
  bool _loading = false;
  String? _error; // exact message from the server

  @override
  void initState() {
    super.initState();
    _passwordC.addListener(() {
      if (!mounted) return;
      setState(() => _error = null); // clear the old error while typing
    });
  }

  @override
  void dispose() {
    _passwordC.dispose();
    super.dispose();
  }

  bool get _canSubmit => _passwordC.text.isNotEmpty && !_loading;

  Future<void> _submit() async {
    if (!_canSubmit) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await widget.onSubmit(_passwordC.text);
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.message;
      });
    } catch (e, st) {
      AppLogger.e('Password confirm failed', error: e, stackTrace: st);
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Something went wrong. Please try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasError = _error != null;

    return PopScope(
      canPop: !_loading,
      child: AppDialogShell(
        icon: widget.icon,
        destructive: widget.destructive,
        title: widget.title,
        message: widget.message,
        actions: [
          AppDialogButton(
            text: 'Cancel',
            outlined: true,
            enabled: !_loading,
            onTap: () => Navigator.pop(context, false),
          ),
          AppDialogButton(
            text: widget.confirmText,
            destructive: widget.destructive,
            enabled: _canSubmit,
            loading: _loading,
            onTap: _submit,
          ),
        ],
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildPasswordField(hasError),
            if (hasError) ...[
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text(
                  _error!,
                  style: appTs(
                    role: AppTextRole.body,
                    fontSize: 13,
                    color: context.palette.bearishText,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildPasswordField(bool hasError) {
    final palette = context.palette;
    return Container(
      height: 46,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: palette.elevatedSurface,
        borderRadius: BorderRadius.circular(40),
        border: Border.all(
          color: hasError ? palette.bearishText : palette.border,
          width: 1.2,
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.lock_outline,
            size: 18,
            color: hasError ? palette.bearishText : palette.textPrimary,
          ),
          Container(
            width: 1,
            height: 12,
            margin: const EdgeInsets.symmetric(horizontal: 9),
            color: palette.divider,
          ),
          Expanded(
            child: TextField(
              controller: _passwordC,
              enabled: !_loading,
              autofocus: true,
              obscureText: _hidePassword,
              enableSuggestions: false,
              autocorrect: false,
              keyboardType: TextInputType.visiblePassword,
              textInputAction: TextInputAction.done,
              textAlignVertical: TextAlignVertical.center,
              cursorColor: palette.textPrimary,
              onSubmitted: (_) => _submit(),
              style: appTs(
                role: AppTextRole.body,
                fontSize: 15,
                letterSpacing: 0.4,
                color: palette.textPrimary,
              ),
              decoration: InputDecoration(
                isCollapsed: true,
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                disabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                hintText: 'Current password',
                hintStyle: appTs(
                  role: AppTextRole.body,
                  fontSize: 15,
                  letterSpacing: 0.4,
                  color: palette.textDisabled,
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
                color: palette.textDisabled,
              ),
            ),
          ),
        ],
      ),
    );
  }
}