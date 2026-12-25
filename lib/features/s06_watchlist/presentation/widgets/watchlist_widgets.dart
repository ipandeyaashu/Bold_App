import 'package:flutter/material.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/theme/theme_palette.dart';
import '../../../../core/widgets/top_snackbar.dart';

/// Runs an API action and shows its error. Returns true on success.
Future<bool> runWatchlistAction(
    BuildContext context,
    Future<void> Function() action,
    ) async {
  try {
    await action();
    return true;
  } on ApiException catch (e) {
    if (context.mounted) {
      TopSnackBar.show(context, e.message, isError: true);
    }
    return false;
  }
}

class WatchlistError extends StatelessWidget {
  const WatchlistError({super.key, required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$error',
            textAlign: TextAlign.center,
            style: TextStyle(color: context.palette.textSecondary),
          ),
          TextButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    ),
  );
}

class Sparkline extends CustomPainter {
  Sparkline(this.values, this.color);

  final List<double> values;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;
    final low = values.reduce((a, b) => a < b ? a : b);
    final high = values.reduce((a, b) => a > b ? a : b);
    final range = high == low ? 1.0 : high - low;
    final path = Path();
    for (var i = 0; i < values.length; i++) {
      final x = size.width * i / (values.length - 1);
      final y = size.height * (1 - (values[i] - low) / range);
      i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }

  @override
  bool shouldRepaint(Sparkline old) =>
      old.values != values || old.color != color;
}

/// "Create new watchlist" bottom sheet (Create stays disabled while empty).
class CreateWatchlistSheet extends StatefulWidget {
  const CreateWatchlistSheet({super.key, required this.onCreate});

  final Future<void> Function(String name) onCreate;

  @override
  State<CreateWatchlistSheet> createState() => _CreateWatchlistSheetState();
}

class _CreateWatchlistSheetState extends State<CreateWatchlistSheet> {
  final _name = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final name = _name.text.trim();
    if (name.isEmpty || _busy) return;
    setState(() => _busy = true);
    final ok = await runWatchlistAction(context, () => widget.onCreate(name));
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context);
    } else {
      setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(
      20,
      0,
      20,
      20 + MediaQuery.viewInsetsOf(context).bottom,
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Create new watchlist',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _name,
          autofocus: true,
          maxLength: 40,
          decoration: const InputDecoration(
            hintText: 'Watchlist name',
            counterText: '',
          ),
          onChanged: (_) => setState(() {}),
          onSubmitted: (_) => _submit(),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: _name.text.trim().isEmpty || _busy ? null : _submit,
          child: Text(_busy ? 'Creating…' : 'Create'),
        ),
      ],
    ),
  );
}