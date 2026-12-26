import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/widgets/gradient_background.dart';

/// Shared building blocks for the auth screens that use the login look:
/// gradient background, logo and a frosted bottom sheet.

/// Page frame: gradient + logo + frosted bottom sheet holding [child].
class AuthSheetScaffold extends StatelessWidget {
  final Widget child;

  const AuthSheetScaffold({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final keyboard = mq.viewInsets.bottom;
    final bottomPad = keyboard > 0 ? keyboard + 16 : 36 + mq.padding.bottom;
    // Leave room for the logo / status bar so the sheet never covers them.
    final maxHeight = mq.size.height - mq.padding.top - 80;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: AppColors.transparent,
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
                child: const _Logo(),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Container(
                  width: double.infinity,
                  constraints: BoxConstraints(maxHeight: maxHeight),
                  decoration: frostedSheetDecoration,
                  padding: EdgeInsets.only(top: 34, bottom: bottomPad),
                  child: SingleChildScrollView(child: child),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Logo extends StatelessWidget {
  const _Logo();

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: SizedBox(
        width: 40,
        height: 40,
        child: Transform.scale(
          scale: 1.68,
          child: Image.asset('assets/icon/app_logo.png', fit: BoxFit.cover),
        ),
      ),
    );
  }
}

/// Horizontal inset used for fields and buttons inside the sheet.
class AuthInset extends StatelessWidget {
  final Widget child;
  const AuthInset({super.key, required this.child});

  @override
  Widget build(BuildContext context) =>
      Padding(padding: const EdgeInsets.symmetric(horizontal: 34), child: child);
}

class AuthTitle extends StatelessWidget {
  final String text;
  const AuthTitle(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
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
}

class AuthSubtitle extends StatelessWidget {
  final String text;
  const AuthSubtitle(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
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

/// Red error line under a form. Takes no space when [error] is null.
class AuthErrorText extends StatelessWidget {
  final String? error;
  const AuthErrorText(this.error, {super.key});

  @override
  Widget build(BuildContext context) {
    if (error == null) return const SizedBox(height: 16);
    return Padding(
      padding: const EdgeInsets.fromLTRB(34, 10, 34, 10),
      child: context.reusableText(
        text: error!,
        role: AppTextRole.body,
        fontWeight: FontWeight.w400,
        fontSize: 12.5,
        color: AppColors.lightError,
        textAlign: TextAlign.center,
      ),
    );
  }
}

/// White pill text field (same look as the login fields).
class AuthTextField extends StatefulWidget {
  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final TextInputType keyboardType;
  final TextInputAction textInputAction;
  final bool isPassword;
  final bool enabled;
  final bool autofocus;
  final List<TextInputFormatter>? formatters;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  const AuthTextField({
    super.key,
    required this.controller,
    required this.hint,
    required this.icon,
    this.keyboardType = TextInputType.text,
    this.textInputAction = TextInputAction.next,
    this.isPassword = false,
    this.enabled = true,
    this.autofocus = false,
    this.formatters,
    this.onChanged,
    this.onSubmitted,
  });

  @override
  State<AuthTextField> createState() => _AuthTextFieldState();
}

class _AuthTextFieldState extends State<AuthTextField> {
  bool _hide = true;

  @override
  Widget build(BuildContext context) {
    final style = appTs(
      role: AppTextRole.body,
      fontSize: 15,
      letterSpacing: 0.4,
      color: AppColors.lightText,
    );

    return Container(
      height: 46,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(40),
      ),
      child: Row(
        children: [
          Icon(widget.icon, size: 18, color: AppColors.lightHint),
          Container(
            width: 1,
            height: 12,
            margin: const EdgeInsets.symmetric(horizontal: 9),
            color: AppColors.inputDivider,
          ),
          Expanded(
            child: TextField(
              controller: widget.controller,
              enabled: widget.enabled,
              autofocus: widget.autofocus,
              obscureText: widget.isPassword && _hide,
              enableSuggestions: !widget.isPassword,
              autocorrect: false,
              keyboardType: widget.isPassword
                  ? TextInputType.visiblePassword
                  : widget.keyboardType,
              textInputAction: widget.textInputAction,
              textAlignVertical: TextAlignVertical.center,
              cursorColor: AppColors.lightText,
              inputFormatters: widget.formatters,
              style: style,
              onChanged: widget.onChanged,
              onSubmitted: widget.onSubmitted,
              decoration: InputDecoration(
                isCollapsed: true,
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                disabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                hintText: widget.hint,
                hintStyle: style.copyWith(color: AppColors.lightHint),
              ),
            ),
          ),
          if (widget.isPassword)
            GestureDetector(
              onTap: () => setState(() => _hide = !_hide),
              behavior: HitTestBehavior.opaque,
              child: Padding(
                padding: const EdgeInsets.only(left: 8),
                child: Icon(
                  _hide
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
}

/// Dark pill button (grey when disabled).
class AuthPillButton extends StatelessWidget {
  final String text;
  final bool enabled;
  final bool loading;
  final VoidCallback onTap;

  const AuthPillButton({
    super.key,
    required this.text,
    required this.enabled,
    required this.onTap,
    this.loading = false,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 46,
      child: Material(
        color: enabled || loading
            ? AppColors.buttonEnabled
            : AppColors.buttonDisabled,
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

/// "Remember your password?  Login" style footer link.
class AuthFooterLink extends StatelessWidget {
  final String lead;
  final String action;
  final VoidCallback onTap;

  const AuthFooterLink({
    super.key,
    required this.lead,
    required this.action,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
          child: Text.rich(
            TextSpan(
              style: appTs(
                role: AppTextRole.body,
                fontSize: 14,
                letterSpacing: 0.2,
                color: AppColors.lightTextSoft,
              ),
              children: [
                TextSpan(text: lead),
                TextSpan(
                  text: action,
                  style: const TextStyle(
                    color: AppColors.lightText,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Row of round OTP boxes driven by one hidden text field.
class AuthOtpBoxes extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final int length;
  final bool enabled;
  final bool hasError;
  final ValueChanged<String> onChanged;

  const AuthOtpBoxes({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.onChanged,
    this.length = 6,
    this.enabled = true,
    this.hasError = false,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Stack(
        alignment: Alignment.center,
        children: [
          ListenableBuilder(
            listenable: Listenable.merge([controller, focusNode]),
            builder: (context, _) {
              final otp = controller.text;
              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (int i = 0; i < length; i++) ...[
                    if (i > 0) const SizedBox(width: 11),
                    _box(i, otp),
                  ],
                ],
              );
            },
          ),
          // Invisible field that captures the keyboard input.
          Positioned.fill(
            child: Opacity(
              opacity: 0,
              child: TextField(
                controller: controller,
                focusNode: focusNode,
                enabled: enabled,
                autofocus: true,
                keyboardType: TextInputType.number,
                showCursor: false,
                enableInteractiveSelection: false,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(length),
                ],
                onChanged: onChanged,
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

  Widget _box(int index, String otp) {
    final filled = index < otp.length;
    final active = focusNode.hasFocus &&
        index == (otp.length >= length ? length - 1 : otp.length);

    final Color border = hasError
        ? AppColors.lightError
        : (active ? AppColors.lightText : AppColors.otpBorder);

    return Container(
      width: 40,
      height: 40,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.white,
        shape: BoxShape.circle,
        border: Border.all(
          color: border,
          width: active || hasError ? 1.5 : 1,
        ),
      ),
      child: filled
          ? Text(
        otp[index],
        style: appTs(
          role: AppTextRole.heading,
          fontSize: 17,
          fontWeight: FontWeight.w700,
          color: AppColors.lightText,
        ),
      )
          : null,
    );
  }
}