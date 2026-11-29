import 'dart:async';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';

/// Snackbar that slides in from the TOP of the screen.
///
///   TopSnackBar.show(context, 'Your OTP is 978841.');
///   TopSnackBar.show(context, 'Something failed', isError: true);
///
/// It lives in the root overlay, so it stays visible while the screen under
/// it changes (e.g. when the Verify OTP page opens). Tap or swipe up to
/// dismiss; it also hides itself after [duration]. Showing a new one replaces
/// the current one.
class TopSnackBar {
  TopSnackBar._();

  static OverlayEntry? _entry;

  static void show(
      BuildContext context,
      String message, {
        bool isError = false,
        Duration duration = const Duration(seconds: 6),
      }) {
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;

    _remove();
    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _TopSnackBarView(
        message: message,
        isError: isError,
        duration: duration,
        onDone: () {
          if (identical(_entry, entry)) _remove();
        },
      ),
    );
    _entry = entry;
    overlay.insert(entry);
  }

  static void _remove() {
    final e = _entry;
    _entry = null;
    if (e != null && e.mounted) e.remove();
  }
}

class _TopSnackBarView extends StatefulWidget {
  final String message;
  final bool isError;
  final Duration duration;
  final VoidCallback onDone;

  const _TopSnackBarView({
    required this.message,
    required this.isError,
    required this.duration,
    required this.onDone,
  });

  @override
  State<_TopSnackBarView> createState() => _TopSnackBarViewState();
}

class _TopSnackBarViewState extends State<_TopSnackBarView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 280),
  );
  late final Animation<Offset> _slide = Tween<Offset>(
    begin: const Offset(0, -1.4),
    end: Offset.zero,
  ).animate(CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutCubic,
    reverseCurve: Curves.easeInCubic,
  ));

  Timer? _timer;
  bool _closing = false;

  @override
  void initState() {
    super.initState();
    _controller.forward();
    _timer = Timer(widget.duration, _close);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _close() async {
    if (_closing || !mounted) return;
    _closing = true;
    _timer?.cancel();
    await _controller.reverse();
    widget.onDone();
  }

  @override
  Widget build(BuildContext context) {
    final accent =
    widget.isError ? AppColors.bearishLoss : AppColors.primaryBullish;

    return Positioned(
      top: MediaQuery.of(context).padding.top + 10,
      left: 16,
      right: 16,
      child: SlideTransition(
        position: _slide,
        child: FadeTransition(
          opacity: _controller,
          child: Material(
            color: Colors.transparent,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _close,
              onVerticalDragEnd: (d) {
                if ((d.primaryVelocity ?? 0) < 0) _close();
              },
              child: Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: AppColors.cardDark,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: accent.withValues(alpha: 0.45),
                    width: 1,
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x33000000),
                      blurRadius: 16,
                      offset: Offset(0, 6),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: accent.withValues(alpha: 0.15),
                      ),
                      child: Icon(
                        widget.isError
                            ? Icons.error_outline_rounded
                            : Icons.sms_outlined,
                        size: 18,
                        color: accent,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        widget.message,
                        style: appTs(
                          role: AppTextRole.body,
                          fontSize: 14,
                          height: 1.35,
                          color: AppColors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}