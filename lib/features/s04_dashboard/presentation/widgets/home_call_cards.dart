import 'package:flutter/material.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/theme_palette.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../model/research/research_call.dart';

String _price(double? v) =>
    v == null ? '-' : CurrencyFormatter.formatRupees(v);

/// A live call: symbol, P&L and, per leg, where the price sits between stop
/// loss and target. Tap for the reason.
class LiveCallTile extends StatefulWidget {
  final ResearchCall call;
  const LiveCallTile({super.key, required this.call});

  @override
  State<LiveCallTile> createState() => _LiveCallTileState();
}

class _LiveCallTileState extends State<LiveCallTile> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final c = widget.call;
    final bullish = c.sentiment == CallSentiment.bullish;
    final tone = bullish ? palette.bullishText : palette.bearishText;
    final secondary =
    AppTypography.bodySmall.copyWith(color: palette.textSecondary);

    return Material(
      color: palette.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: palette.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => setState(() => _open = !_open),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  _SymbolBadge(call: c),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(c.symbol,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.titleMedium
                                .copyWith(color: palette.textPrimary)),
                        Row(
                          children: [
                            Icon(
                              bullish
                                  ? Icons.trending_up_rounded
                                  : Icons.trending_down_rounded,
                              size: 14,
                              color: tone,
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                '${bullish ? 'Bullish' : 'Bearish'}'
                                    '${c.timeHorizon == null ? '' : ', ${c.timeHorizon}'}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: secondary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  _Result(call: c),
                ],
              ),
              for (final leg in c.legs) ...[
                const SizedBox(height: 14),
                Row(
                  children: [
                    _ActionPill(isBuy: leg.isBuy),
                    const SizedBox(width: 8),
                    Expanded(
                      // "BUY RELIANCE" only repeats the title, so equity legs
                      // show the pill alone.
                      child: Text(_contract(leg, c.symbol),
                          style: AppTypography.bodySmall
                              .copyWith(color: palette.textPrimary)),
                    ),
                    Text('Now ${_price(leg.currentPrice)}',
                        style: AppTypography.tabularFigures
                            .copyWith(color: palette.textPrimary)),
                  ],
                ),
                const SizedBox(height: 10),
                _PriceTrack(leg: leg),
                const SizedBox(height: 8),
                Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: palette.elevatedSurface,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      _level(context, 'Stop', leg.stopLoss,
                          CrossAxisAlignment.start, palette.bearishText),
                      _level(context, 'Entry', leg.entryPrice,
                          CrossAxisAlignment.center, palette.textPrimary),
                      _level(context, 'Target', leg.targetPrice,
                          CrossAxisAlignment.end, palette.bullishText),
                    ],
                  ),
                ),
              ],
              if (_open) ...[
                const SizedBox(height: 14),
                Divider(height: 1, color: palette.divider),
                const SizedBox(height: 12),
                if (c.strategy.isNotEmpty)
                  Text(c.strategy,
                      style: AppTypography.titleMedium.copyWith(
                          fontSize: 14, color: palette.textPrimary)),
                if (c.rationale != null) ...[
                  const SizedBox(height: 4),
                  Text(c.rationale!,
                      style: AppTypography.bodyMedium
                          .copyWith(color: palette.textSecondary)),
                ],
                const SizedBox(height: 8),
                Text('Recommended ${c.recommendedText}', style: secondary),
                if (c.updatedText != null)
                  Text('Price updated ${c.updatedText}', style: secondary),
              ],
            ],
          ),
        ),
      ),
    );
  }

  /// The leg without its BUY / SELL word; empty when only the symbol is left.
  String _contract(ResearchLeg leg, String symbol) {
    final label = leg.label(symbol);
    final rest = label.substring(label.indexOf(' ') + 1);
    return rest == symbol ? '' : rest;
  }

  Widget _level(BuildContext context, String label, double? value,
      CrossAxisAlignment align, Color color) {
    final palette = context.palette;
    return Expanded(
      child: Column(
        crossAxisAlignment: align,
        children: [
          Text(label,
              style: AppTypography.labelSmall
                  .copyWith(color: palette.textSecondary)),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(_price(value),
                style: AppTypography.tabularFigures
                    .copyWith(fontSize: 13, color: color)),
          ),
        ],
      ),
    );
  }
}

/// Green BUY or red SELL label.
class _ActionPill extends StatelessWidget {
  final bool isBuy;
  const _ActionPill({required this.isBuy});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final color = isBuy ? palette.bullishText : palette.bearishText;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withAlpha(30),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(isBuy ? 'BUY' : 'SELL',
          style: AppTypography.labelSmall
              .copyWith(color: color, fontWeight: FontWeight.w700)),
    );
  }
}

/// Stop loss (left) → target (right). The tick is the entry price, the dot the
/// current price. Works for sell legs too (stop above target).
class _PriceTrack extends StatelessWidget {
  final ResearchLeg leg;
  const _PriceTrack({required this.leg});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final stop = leg.stopLoss;
    final target = leg.targetPrice;
    final entry = leg.entryPrice;
    final now = leg.currentPrice;
    if (stop == null ||
        target == null ||
        entry == null ||
        now == null ||
        stop == target) {
      return const SizedBox.shrink();
    }
    double at(double v) => ((v - stop) / (target - stop)).clamp(0.0, 1.0);

    return Semantics(
      label: 'Current price between stop loss and target',
      child: CustomPaint(
        size: const Size(double.infinity, 14),
        painter: _TrackPainter(
          entry: at(entry),
          now: at(now),
          track: palette.border,
          tick: palette.textSecondary,
          fill: at(now) >= at(entry) ? palette.bullish : palette.bearish,
          dotRing: palette.surface,
        ),
      ),
    );
  }
}

class _TrackPainter extends CustomPainter {
  final double entry, now;
  final Color track, tick, fill, dotRing;

  const _TrackPainter({
    required this.entry,
    required this.now,
    required this.track,
    required this.tick,
    required this.fill,
    required this.dotRing,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const radius = 7.0;
    final y = size.height / 2;
    final width = size.width - radius * 2;
    double x(double t) => radius + width * t;

    final line = Paint()
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(x(0), y), Offset(x(1), y), line..color = track);
    canvas.drawLine(Offset(x(entry), y), Offset(x(now), y), line..color = fill);
    canvas.drawLine(
      Offset(x(entry), 0),
      Offset(x(entry), size.height),
      Paint()
        ..color = tick
        ..strokeWidth = 2,
    );
    canvas.drawCircle(Offset(x(now), y), radius, Paint()..color = dotRing);
    canvas.drawCircle(Offset(x(now), y), radius - 2, Paint()..color = fill);
  }

  @override
  bool shouldRepaint(_TrackPainter old) =>
      old.entry != entry ||
          old.now != now ||
          old.fill != fill ||
          old.track != track ||
          old.dotRing != dotRing;
}

/// Closed calls as one compact list; tap a row for entry, exit and reason.
class ClosedCallList extends StatefulWidget {
  final List<ResearchCall> calls;
  const ClosedCallList({super.key, required this.calls});

  @override
  State<ClosedCallList> createState() => _ClosedCallListState();
}

class _ClosedCallListState extends State<ClosedCallList> {
  String? _openId;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Material(
      color: palette.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: palette.border),
      ),
      child: Column(
        children: [
          for (final (i, c) in widget.calls.indexed) ...[
            if (i > 0) Divider(height: 1, color: palette.divider),
            _row(context, c),
          ],
        ],
      ),
    );
  }

  Widget _row(BuildContext context, ResearchCall c) {
    final palette = context.palette;
    final open = _openId == c.id;
    final secondary =
    AppTypography.bodySmall.copyWith(color: palette.textSecondary);

    return InkWell(
      onTap: () => setState(() => _openId = open ? null : c.id),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                _SymbolBadge(call: c),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(c.symbol,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.titleMedium.copyWith(
                              fontSize: 15, color: palette.textPrimary)),
                      Text('Closed ${c.exitedText}', style: secondary),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                _Result(call: c),
              ],
            ),
            if (open) ...[
              const SizedBox(height: 10),
              for (final leg in c.legs) ...[
                Text(leg.label(c.symbol),
                    style: AppTypography.bodySmall
                        .copyWith(color: palette.textPrimary)),
                Text(
                  'Entry ${_price(leg.entryPrice)}, '
                      'exit ${_price(leg.exitPrice)}',
                  style: secondary,
                ),
                const SizedBox(height: 6),
              ],
              if (c.rationale != null) Text(c.rationale!, style: secondary),
            ],
          ],
        ),
      ),
    );
  }
}

/// P&L and % return, green or red.
class _Result extends StatelessWidget {
  final ResearchCall call;
  const _Result({required this.call});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final color = call.pnl > 0
        ? palette.bullishText
        : call.pnl < 0
        ? palette.bearishText
        : palette.textSecondary;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(call.pnlText,
            style: AppTypography.tabularFigures.copyWith(color: color)),
        Text(CurrencyFormatter.formatPercent(call.returnPct),
            style: AppTypography.tabularFigures
                .copyWith(fontSize: 12, color: color)),
      ],
    );
  }
}

/// Instrument logo, or its first letters. Image.network cannot draw SVG, so
/// .svg logo URLs use the letters.
class _SymbolBadge extends StatelessWidget {
  final ResearchCall call;
  const _SymbolBadge({required this.call});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final symbol = call.symbol;
    final onlyLetters = symbol.replaceAll(RegExp('[^A-Za-z]'), '');
    final initials = onlyLetters.isEmpty ? symbol : onlyLetters;
    final letters = Center(
      child: Text(
        // Bond symbols start with the rate ("835ABREL27"): use the letters.
        initials.length > 2 ? initials.substring(0, 2) : initials,
        style: AppTypography.titleMedium
            .copyWith(fontSize: 13, color: palette.textPrimary),
      ),
    );
    final url = call.logoUrl;
    final image = url == null || url.toLowerCase().endsWith('.svg')
        ? null
        : NetworkImage(url);

    return Container(
      width: 40,
      height: 40,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: palette.elevatedSurface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: image == null
          ? letters
          : Image(
        image: image,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => letters,
      ),
    );
  }
}