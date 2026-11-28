import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import 'gradient_card.dart';
import '../theme/app_text.dart';

enum CallSentiment { bullish, bearish }

/// One traded leg, e.g. "BUY 17TH NOV 25450 PE"  entry ₹25.00  exit ₹41.00
class CallLeg {
  final String label;
  final bool isBuy;
  final String entry;
  final String exit;
  const CallLeg({
    required this.label,
    required this.isBuy,
    required this.entry,
    required this.exit,
  });
}

/// Data for [ExitedCallCard].
class ExitedCall {
  final String id;
  final String strategy; // header strip text
  final Color stripColor; // header strip colour
  final String symbol;
  final CallSentiment sentiment;
  final List<CallLeg> legs;
  final bool isProfit;
  final String resultValue; // e.g. ₹1040 / -₹475
  final String returnPct; // e.g. 64.0%
  final String recommendedOn;
  final String duration;
  final String exitedOn;

  const ExitedCall({
    required this.id,
    required this.strategy,
    required this.stripColor,
    required this.symbol,
    required this.sentiment,
    required this.legs,
    required this.isProfit,
    required this.resultValue,
    required this.returnPct,
    required this.recommendedOn,
    required this.duration,
    required this.exitedOn,
  });
}

/// Expandable "exited call" card. Tap the header strip to show / hide the
/// recommendation details (date, duration, exit date).
///
/// The card is controlled: the parent decides [expanded] (e.g. from a
/// Riverpod provider) and reacts to [onToggle].
class ExitedCallCard extends StatelessWidget {
  static const double _valueColumn = 54;
  static const double _sidePad = 13.5;

  final ExitedCall call;
  final bool expanded;
  final VoidCallback onToggle;

  const ExitedCallCard({
    super.key,
    required this.call,
    required this.expanded,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final c = call;
    final resultColor = c.isProfit ? AppColors.profitGreen : AppColors.lossRed;

    return AnimatedSize(
      duration: const Duration(milliseconds: 220),
      alignment: Alignment.topCenter,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onToggle,
        child: GradientBorderCard(
          soft: expanded,
          footer: expanded ? _buildFooter(c) : null,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 13.5),
              _buildStrip(c),
              const SizedBox(height: 13.5),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: _sidePad),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildInstrument(c),
                    const SizedBox(height: 12),
                    _buildColumnLabels(),
                    for (int i = 0; i < c.legs.length; i++) ...[
                      if (i > 0) const SizedBox(height: 5.5),
                      _buildLeg(c.legs[i]),
                    ],
                    const SizedBox(height: 11),
                    _divider(),
                    _statRow(c.isProfit ? 'Profit' : 'Loss', c.resultValue,
                        resultColor),
                    _divider(),
                    _statRow('% Return', c.returnPct, resultColor),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Header strip ──────────────────────────────────────────────────────────

  Widget _buildStrip(ExitedCall c) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onToggle,
      child: Container(
        height: 18,
        padding: const EdgeInsets.only(left: _sidePad, right: 10),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [c.stripColor, AppColors.cardDark],
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                c.strategy,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: appTs(
                  role: AppTextRole.body,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 0.2,
                  color: AppColors.white,
                ),
              ),
            ),
            Icon(
              expanded
                  ? Icons.keyboard_arrow_up_rounded
                  : Icons.keyboard_arrow_down_rounded,
              size: 18,
              color: AppColors.white,
            ),
          ],
        ),
      ),
    );
  }

  // ── Instrument (logo + name + sentiment) ──────────────────────────────────

  Widget _buildInstrument(ExitedCall c) {
    final bullish = c.sentiment == CallSentiment.bullish;
    final tone = bullish ? AppColors.profitGreen : AppColors.lossRed;

    return Row(
      children: [
        Container(
          width: 35,
          height: 35,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(4),
          ),
          child: ShaderMask(
            blendMode: BlendMode.srcIn,
            shaderCallback: (r) => const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppColors.gradientBase, AppColors.gradientPurple],
            ).createShader(r),
            child: const Icon(Icons.image_rounded, size: 29),
          ),
        ),
        const SizedBox(width: 8.5),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              c.symbol,
              style: appTs(
                role: AppTextRole.heading,
                fontSize: 14.5,
                fontWeight: FontWeight.w600,
                color: AppColors.white,
              ),
            ),
            const SizedBox(height: 1),
            Row(
              children: [
                Icon(
                  bullish ? Icons.trending_up_rounded : Icons.trending_down_rounded,
                  size: 11,
                  color: tone,
                ),
                const SizedBox(width: 3),
                Text(
                  bullish ? 'BULLISH' : 'BEARISH',
                  style: appTs(
                    role: AppTextRole.body,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 0.2,
                    color: tone,
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }

  // ── Legs ──────────────────────────────────────────────────────────────────

  Widget _buildColumnLabels() {
    final style = appTs(
      role: AppTextRole.body,
      fontSize: 14.5,
      letterSpacing: 0.3,
      color: AppColors.cardMuted,
    );
    return SizedBox(
      height: 18,
      child: Row(
        children: [
          const Spacer(),
          SizedBox(
            width: _valueColumn,
            child: Text('Entry', textAlign: TextAlign.right, style: style),
          ),
          const SizedBox(width: 7),
          SizedBox(
            width: _valueColumn,
            child: Text('Exit', textAlign: TextAlign.right, style: style),
          ),
        ],
      ),
    );
  }

  Widget _buildLeg(CallLeg leg) {
    final style = appTs(
      role: AppTextRole.body,
      fontSize: 14,
      fontWeight: FontWeight.w600,
      color: AppColors.white,
    );

    Widget value(String text) => SizedBox(
      width: _valueColumn,
      child: Align(
        alignment: Alignment.centerRight,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(text, style: style),
        ),
      ),
    );

    return SizedBox(
      height: 18,
      child: Row(
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: leg.isBuy ? AppColors.profitGreen : AppColors.lossRed,
            ),
          ),
          const SizedBox(width: 3),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(leg.label, style: style),
            ),
          ),
          value(leg.entry),
          const SizedBox(width: 7),
          value(leg.exit),
        ],
      ),
    );
  }

  // ── Stat rows ─────────────────────────────────────────────────────────────

  Widget _divider() => Container(height: 1, color: AppColors.cardDivider);

  Widget _statRow(String label, String value, Color valueColor) {
    return SizedBox(
      height: 42,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: appTs(
              role: AppTextRole.body,
              fontSize: 14.5,
              letterSpacing: 0.3,
              color: AppColors.cardMuted,
            ),
          ),
          Text(
            value,
            style: appTs(
              role: AppTextRole.body,
              fontSize: 14.5,
              fontWeight: FontWeight.w600,
              color: valueColor,
            ),
          ),
        ],
      ),
    );
  }

  // ── Light footer band ─────────────────────────────────────────────────────

  Widget _buildFooter(ExitedCall c) {
    Widget row(String label, String value, {bool last = false}) {
      return Container(
        height: 45,
        margin: const EdgeInsets.symmetric(horizontal: 19.5),
        decoration: BoxDecoration(
          border: last
              ? null
              : const Border(
            bottom: BorderSide(color: AppColors.bandSeparator, width: 1.5),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: appTs(
                role: AppTextRole.body,
                fontSize: 14.5,
                letterSpacing: 0.3,
                color: AppColors.bandLabel,
              ),
            ),
            Text(
              value,
              style: appTs(
                role: AppTextRole.body,
                fontSize: 14.5,
                fontWeight: FontWeight.w500,
                letterSpacing: 0.2,
                color: AppColors.bandValue,
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        row('Date of recommendation', c.recommendedOn),
        row('Duration', c.duration),
        row('Exit Date', c.exitedOn, last: true),
      ],
    );
  }
}