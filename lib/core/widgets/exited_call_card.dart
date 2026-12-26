import 'package:flutter/material.dart';
import '../../model/research/research_call.dart';
import '../theme/app_colors.dart';
import 'gradient_card.dart';
import '../theme/app_text.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Expandable call card for exited AND live calls. Tap the header strip to
/// show / hide the details (dates, duration / time horizon, reason).
///
/// Live calls show the current price instead of the exit price, plus the
/// target and stop loss of each leg.
///
/// The card is controlled: the parent decides [expanded] (e.g. from a
/// Riverpod provider) and reacts to [onToggle].
class ExitedCallCard extends StatelessWidget {
  static const double _valueColumn = 54;
  static const double _sidePad = 13.5;

  final ResearchCall call;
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
                    _buildColumnLabels(c.isLive),
                    for (int i = 0; i < c.legs.length; i++) ...[
                      if (i > 0) const SizedBox(height: 5.5),
                      _buildLeg(c, c.legs[i]),
                    ],
                    const SizedBox(height: 11),
                    _divider(),
                    _statRow(
                        c.isProfit ? 'Profit' : 'Loss', c.pnlText, resultColor),
                    _divider(),
                    _statRow('% Return', c.returnText, resultColor),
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

  Widget _buildStrip(ResearchCall c) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onToggle,
      child: Container(
        height: 18,
        padding: const EdgeInsets.only(left: _sidePad, right: 10),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              c.isMultiLeg ? AppColors.stripBlue : AppColors.stripTeal,
              AppColors.cardDark,
            ],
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
            if (c.isLive) ...[
              const Icon(Icons.circle, size: 7, color: AppColors.profitGreen),
              const SizedBox(width: 4),
              Text(
                'LIVE',
                style: appTs(
                  role: AppTextRole.body,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.4,
                  color: AppColors.profitGreen,
                ),
              ),
            ],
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

  Widget _buildInstrument(ResearchCall c) {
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
          child: _buildLogo(c),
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

  /// The logo from the API, or the placeholder icon when it is missing or
  /// cannot be loaded.
  Widget _buildLogo(ResearchCall c) {
    final placeholder = ShaderMask(
      blendMode: BlendMode.srcIn,
      shaderCallback: (r) => const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [AppColors.gradientBase, AppColors.gradientPurple],
      ).createShader(r),
      child: const Icon(Icons.image_rounded, size: 29),
    );
    final url = c.logoUrl;
    if (url == null) return placeholder;
    if (Uri.tryParse(url)?.path.toLowerCase().endsWith('.svg') ?? false) {
      return SvgPicture.network(
        url,
        fit: BoxFit.contain,
        placeholderBuilder: (_) => placeholder,
        errorBuilder: (_, __, ___) => placeholder,
      );
    }
    return Image.network(
      url,
      fit: BoxFit.contain,
      errorBuilder: (_, __, ___) => placeholder,
    );
  }

  // ── Legs ──────────────────────────────────────────────────────────────────

  Widget _buildColumnLabels(bool live) {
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
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(live ? 'Current' : 'Exit', style: style),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLeg(ResearchCall c, ResearchLeg leg) {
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

    final row = SizedBox(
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
              child: Text(leg.label(c.symbol), style: style),
            ),
          ),
          value(leg.entryText),
          const SizedBox(width: 7),
          value(leg.valueText(live: c.isLive)),
        ],
      ),
    );

    // Live calls also show the target and stop loss under each leg.
    if (!c.isLive || !leg.hasTargetOrStop) return row;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        row,
        Padding(
          padding: const EdgeInsets.only(left: 10, top: 2),
          child: Text(
            'Target ${leg.targetText}   ·   Stop loss ${leg.stopLossText}',
            style: appTs(
              role: AppTextRole.body,
              fontSize: 11.5,
              letterSpacing: 0.2,
              color: AppColors.cardMuted,
            ),
          ),
        ),
      ],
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

  Widget _buildFooter(ResearchCall c) {
    final rows = <(String, String)>[
      ('Date of recommendation', c.recommendedText),
      if (c.isLive) ...[
        if (c.timeHorizon != null) ('Time horizon', c.timeHorizon!),
        if (c.updatedText != null) ('Last updated', c.updatedText!),
      ] else ...[
        ('Duration', c.durationText),
        ('Exit Date', c.exitedText),
      ],
    ];
    final reason = c.rationale;

    Widget row(String label, String value, {required bool last}) {
      return Container(
        constraints: const BoxConstraints(minHeight: 45),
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
            const SizedBox(width: 12),
            Flexible(
              child: Text(
                value,
                textAlign: TextAlign.right,
                style: appTs(
                  role: AppTextRole.body,
                  fontSize: 14.5,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 0.2,
                  color: AppColors.bandValue,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        for (int i = 0; i < rows.length; i++)
          row(rows[i].$1, rows[i].$2, last: i == rows.length - 1 && reason == null),
        if (reason != null)
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 19.5),
            padding: const EdgeInsets.symmetric(vertical: 12),
            alignment: Alignment.centerLeft,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Why this call',
                  style: appTs(
                    role: AppTextRole.body,
                    fontSize: 14.5,
                    letterSpacing: 0.3,
                    color: AppColors.bandLabel,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  reason,
                  style: appTs(
                    role: AppTextRole.body,
                    fontSize: 13.5,
                    height: 1.35,
                    color: AppColors.bandValue,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}