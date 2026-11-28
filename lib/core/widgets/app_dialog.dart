import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import 'password_confirm_dialog.dart';

/// Reusable, theme-matched dialogs.
///
///   final ok = await AppDialogs.confirm(
///     context,
///     title: 'Log out?',
///     message: 'You will need to log in again to continue.',
///     confirmText: 'Log out',
///     icon: Icons.logout_rounded,
///   );
///
///   final deleted = await AppDialogs.confirmWithPassword(
///     context,
///     title: 'Delete account?',
///     message: '...',
///     confirmText: 'Delete',
///     onSubmit: (password) => ...,   // throw ApiException on failure
///   );
class AppDialogs {
  AppDialogs._();

  /// Simple two-button confirmation. Returns true only when confirmed.
  /// Use [destructive] for delete-type actions (red icon + red button).
  static Future<bool> confirm(
      BuildContext context, {
        required String title,
        required String message,
        required String confirmText,
        String cancelText = 'Cancel',
        IconData icon = Icons.help_outline_rounded,
        bool destructive = false,
      }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AppDialogShell(
        icon: icon,
        destructive: destructive,
        title: title,
        message: message,
        actions: [
          AppDialogButton(
            text: cancelText,
            outlined: true,
            onTap: () => Navigator.pop(ctx, false),
          ),
          AppDialogButton(
            text: confirmText,
            destructive: destructive,
            onTap: () => Navigator.pop(ctx, true),
          ),
        ],
      ),
    );
    return result == true;
  }

  /// Confirmation that asks for the current password. The popup stays open
  /// and shows the server's message when [onSubmit] throws an ApiException;
  /// it closes with true only after [onSubmit] succeeds.
  static Future<bool> confirmWithPassword(
      BuildContext context, {
        required String title,
        required String message,
        required String confirmText,
        required Future<void> Function(String password) onSubmit,
        IconData icon = Icons.delete_outline_rounded,
        bool destructive = true,
      }) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => PasswordConfirmDialog(
        title: title,
        message: message,
        confirmText: confirmText,
        icon: icon,
        destructive: destructive,
        onSubmit: onSubmit,
      ),
    );
    return result == true;
  }
}

/// Common frame: round icon, title, message, optional [child], button row.
class AppDialogShell extends StatelessWidget {
  final IconData icon;
  final bool destructive;
  final String title;
  final String message;
  final Widget? child;
  final List<Widget> actions;

  const AppDialogShell({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    required this.actions,
    this.destructive = false,
    this.child,
  });

  @override
  Widget build(BuildContext context) {
    final accent = destructive ? AppColors.lightError : AppColors.lightText;

    return Dialog(
      backgroundColor: AppColors.white,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: accent.withValues(alpha: 0.10),
                ),
                child: Icon(icon, size: 26, color: accent),
              ),
            ),
            const SizedBox(height: 16),
            context.reusableText(
            text:   title,
              textAlign: TextAlign.center,
                role: AppTextRole.body,
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppColors.lightText,
              ),

            const SizedBox(height: 8),
            context.reusableText(
              text: message,
              textAlign: TextAlign.center,
              role: AppTextRole.body,
              fontSize: 14,
              color: AppColors.lightTextSoft,
              fontWeight: FontWeight.w400,
            ),
            if (child != null) ...[
              const SizedBox(height: 20),
              child!,
            ],
            const SizedBox(height: 22),
            Row(
              children: [
                for (var i = 0; i < actions.length; i++) ...[
                  if (i > 0) const SizedBox(width: 12),
                  Expanded(child: actions[i]),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Pill button for dialogs: dark (default), red ([destructive]) or
/// outlined ([outlined], used for Cancel).
class AppDialogButton extends StatelessWidget {
  final String text;
  final VoidCallback onTap;
  final bool enabled;
  final bool loading;
  final bool outlined;
  final bool destructive;

  const AppDialogButton({
    super.key,
    required this.text,
    required this.onTap,
    this.enabled = true,
    this.loading = false,
    this.outlined = false,
    this.destructive = false,
  });

  @override
  Widget build(BuildContext context) {
    final Color bg;
    if (outlined) {
      bg = AppColors.white;
    } else if (!enabled && !loading) {
      bg = AppColors.buttonDisabled;
    } else {
      bg = destructive ? AppColors.lightError : AppColors.buttonEnabled;
    }

    return SizedBox(
      height: 44,
      child: Material(
        color: bg,
        shape: StadiumBorder(
          side: outlined
              ? const BorderSide(color: AppColors.lightTextSoft, width: 1.2)
              : BorderSide.none,
        ),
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
              style: appTs(
                role: AppTextRole.body,
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: outlined
                    ? (enabled ? AppColors.lightText : AppColors.lightHint)
                    : AppColors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }
}