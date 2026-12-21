import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_system_ui.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/theme/theme_palette.dart';
import '../../../../core/widgets/curved_header.dart';
import '../../../s02_auth/presentation/widgets/auth_widgets.dart';
import '../../providers/kyc_provider.dart';

/// Profile row: "Complete KYC" button, or the verified badge.
class KycSection extends ConsumerWidget {
  const KycSection({super.key, required this.userId});
  final String userId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.palette;
    final done = ref.watch(kycProvider(userId));
    final color = done ? palette.bullishText : palette.warningText;
    return Center(
      child: Material(
        color: color.withValues(alpha: .12),
        shape: StadiumBorder(
            side: BorderSide(color: color.withValues(alpha: .4))),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: done
              ? null
              : () => Navigator.push(
            context,
            MaterialPageRoute<void>(
                builder: (_) => KycDetailsScreen(userId: userId)),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(done ? Icons.verified_rounded : Icons.shield_outlined,
                    color: color, size: 16),
                const SizedBox(width: 6),
                Text(done ? 'KYC verified' : 'Complete KYC',
                    style: appTs(
                        role: AppTextRole.body,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: color)),
                if (!done)
                  Icon(Icons.chevron_right_rounded, color: color, size: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Step 1: Aadhaar and PAN.
class KycDetailsScreen extends StatefulWidget {
  const KycDetailsScreen({super.key, required this.userId});
  final String userId;

  @override
  State<KycDetailsScreen> createState() => _KycDetailsState();
}

class _KycDetailsState extends State<KycDetailsScreen> {
  final _aadhaar = TextEditingController();
  final _pan = TextEditingController();

  bool get _valid =>
      RegExp(r'^[2-9]\d{11}$').hasMatch(_aadhaar.text) &&
          RegExp(r'^[A-Z]{5}\d{4}[A-Z]$').hasMatch(_pan.text);

  @override
  void dispose() {
    _aadhaar.dispose();
    _pan.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    final done = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => KycOtpScreen(
          userId: widget.userId,
          aadhaarLast4: _aadhaar.text.substring(8))),
    );
    if (done == true && mounted) Navigator.pop(context); // back to profile
  }

  Widget _field(TextEditingController c, String hint, IconData icon,
      TextInputType type, List<TextInputFormatter> formatters) {
    final palette = context.palette;
    OutlineInputBorder border(Color color) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(40),
        borderSide: BorderSide(color: color, width: 1.2));
    return TextField(
      controller: c,
      keyboardType: type,
      inputFormatters: formatters,
      textCapitalization: TextCapitalization.characters,
      autocorrect: false,
      enableSuggestions: false,
      onChanged: (_) => setState(() {}),
      cursorColor: palette.textPrimary,
      style: appTs(
          role: AppTextRole.body, fontSize: 15, color: palette.textPrimary),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: palette.textSecondary),
        prefixIcon: Icon(icon, size: 18, color: palette.textPrimary),
        filled: true,
        fillColor: palette.surface,
        enabledBorder: border(palette.border),
        focusedBorder: border(palette.textPrimary),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => _KycPage(
    title: 'KYC Verification',
    children: [
      _field(_aadhaar, '12-digit Aadhaar number', Icons.badge_outlined,
          TextInputType.number, [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(12),
          ]),
      const SizedBox(height: 16),
      _field(_pan, 'PAN (ABCDE1234F)', Icons.credit_card_outlined,
          TextInputType.text, [
            FilteringTextInputFormatter.allow(RegExp('[a-zA-Z0-9]')),
            LengthLimitingTextInputFormatter(10),
            TextInputFormatter.withFunction(
                    (_, v) => v.copyWith(text: v.text.toUpperCase())),
          ]),
      const SizedBox(height: 28),
      _Button(text: 'Send OTP', onTap: _valid ? _submit : null),
    ],
  );
}

/// Step 2: mock OTP.
class KycOtpScreen extends ConsumerStatefulWidget {
  const KycOtpScreen(
      {super.key, required this.userId, required this.aadhaarLast4});
  final String userId;
  final String aadhaarLast4;

  @override
  ConsumerState<KycOtpScreen> createState() => _KycOtpState();
}

class _KycOtpState extends ConsumerState<KycOtpScreen> {
  final _otp = TextEditingController();
  final _focus = FocusNode();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _otp.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    setState(() => _loading = true);
    final ok = await ref
        .read(kycProvider(widget.userId).notifier)
        .verifyOtp(_otp.text);
    if (!mounted) return;
    if (ok) return Navigator.pop(context, true);
    setState(() {
      _loading = false;
      _error = 'Wrong OTP. Check it and try again.';
    });
  }

  @override
  Widget build(BuildContext context) => _KycPage(
    title: 'Verify OTP',
    children: [
      Icon(Icons.sms_outlined,
          size: 32, color: context.palette.textPrimary),
      const SizedBox(height: 12),
      Text(
          'Enter the 6-digit OTP sent by SMS to the mobile number linked '
              'with Aadhaar XXXX XXXX ${widget.aadhaarLast4}',
          textAlign: TextAlign.center,
          style: appTs(
              role: AppTextRole.body,
              fontSize: 15,
              color: context.palette.textPrimary)),
      const SizedBox(height: 12),
      Text('Demo only: no SMS is sent. Use ${KycNotifier.mockOtp}',
          textAlign: TextAlign.center,
          style: appTs(
              role: AppTextRole.body,
              fontSize: 13,
              color: context.palette.textSecondary)),
      const SizedBox(height: 24),
      AuthOtpBoxes(
        controller: _otp,
        focusNode: _focus,
        enabled: !_loading,
        hasError: _error != null,
        onChanged: (_) => setState(() => _error = null),
      ),
      AuthErrorText(_error),
      const SizedBox(height: 28),
      _Button(
        text: 'Verify',
        loading: _loading,
        onTap: _otp.text.length == 6 && !_loading ? _verify : null,
      ),
    ],
  );
}

/// Same curved header and background as the profile screen.
class _KycPage extends StatelessWidget {
  const _KycPage({required this.title, required this.children});
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: AppSystemUi.styleFor(context),
    child: Scaffold(
      backgroundColor: context.palette.background,
      body: Column(
        children: [
          CurvedHeader(
            title: title,
            showBell: false,
            onBack: () => Navigator.maybePop(context),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(34, 24, 34, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: children,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Pill button matching the profile screen's buttons.
class _Button extends StatelessWidget {
  const _Button({required this.text, this.onTap, this.loading = false});
  final String text;
  final VoidCallback? onTap;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final active = onTap != null || loading;
    return SizedBox(
      width: double.infinity,
      height: 46,
      child: Material(
        color: active ? palette.textPrimary : palette.elevatedSurface,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Center(
            child: loading
                ? SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: palette.surface))
                : Text(text,
                style: appTs(
                    role: AppTextRole.body,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: active ? palette.surface : palette.textDisabled)),
          ),
        ),
      ),
    );
  }
}