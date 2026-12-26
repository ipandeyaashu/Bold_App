import 'package:flutter/material.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/theme_palette.dart';
import '../../../../core/widgets/bold_card.dart';
import '../../../../core/widgets/gradient_background.dart';
import '../../../../core/theme/app_colors.dart';

/// S11 — F&O Options Trade Desk & Chain
class OptionsDeskScreen extends StatelessWidget {
  const OptionsDeskScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Scaffold(
      appBar: AppBar(
        flexibleSpace: const GradientHeaderBackground(),
        backgroundColor: AppColors.transparent,
        foregroundColor: palette.onGradient,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('NIFTY Option Chain', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            Text('PCR: 1.15 · Max Pain: 24,300', style: TextStyle(fontSize: 12, color: palette.onGradient.withValues(alpha: 0.85))),
          ],
        ),
      ),
      body: Column(
        children: [
          // Header Row
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            color: palette.surface,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('CALLS (CE)', style: AppTypography.labelSmall.copyWith(color: palette.bullishText)),
                Text('STRIKE', style: AppTypography.labelSmall.copyWith(color: palette.textPrimary)),
                Text('PUTS (PE)', style: AppTypography.labelSmall.copyWith(color: palette.bearishText)),
              ],
            ),
          ),
          const Divider(),
          Expanded(
            child: ListView(
              children: [
                _buildStrikeRow(context, '₹145.20', '24,200', '₹42.50'),
                _buildStrikeRow(context, '₹98.40', '24,250', '₹65.10'),
                _buildStrikeRow(context, '₹62.00', '24,300 (ATM)', '₹96.80', isAtm: true),
                _buildStrikeRow(context, '₹35.20', '24,350', '₹138.40'),
                _buildStrikeRow(context, '₹18.90', '24,400', '₹192.00'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStrikeRow(BuildContext context, String cePrice, String strike, String pePrice, {bool isAtm = false}) {
    final palette = context.palette;
    return Container(
      color: isAtm ? palette.elevatedSurface : AppColors.transparent,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(cePrice, style: AppTypography.tabularFigures.copyWith(color: palette.bullishText)),
          BoldCard(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Text(strike, style: AppTypography.titleMedium.copyWith(fontSize: 13)),
          ),
          Text(pePrice, style: AppTypography.tabularFigures.copyWith(color: palette.bearishText)),
        ],
      ),
    );
  }
}