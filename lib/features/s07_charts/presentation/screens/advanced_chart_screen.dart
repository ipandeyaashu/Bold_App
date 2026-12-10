import 'package:flutter/material.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/theme_palette.dart';
import '../../../../core/widgets/bold_button.dart';
import '../../../../core/widgets/gradient_background.dart';

/// S07 — Advanced Chart and Indicators
class AdvancedChartScreen extends StatelessWidget {
  const AdvancedChartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Scaffold(
      appBar: AppBar(
        flexibleSpace: const GradientHeaderBackground(),
        backgroundColor: Colors.transparent,
        foregroundColor: palette.onGradient,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('RELIANCE · NSE', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            Text('₹2,980.50 (+1.85%)', style: TextStyle(fontSize: 12, color: palette.onGradient.withValues(alpha: 0.9))),
          ],
        ),
        actions: [
          IconButton(icon: const Icon(Icons.fullscreen), onPressed: () {}),
        ],
      ),
      body: Column(
        children: [
          // Timeframe Bar
          Container(
            height: 40,
            color: palette.surface,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: ['1m', '5m', '15m', '1h', '1D', '1W'].map((tf) {
                final isSelected = tf == '15m';
                return Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    margin: const EdgeInsets.only(right: 8),
                    decoration: BoxDecoration(
                      color: isSelected ? palette.elevatedSurface : Colors.transparent,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      tf,
                      style: TextStyle(
                        color: isSelected ? palette.bullishText : palette.textSecondary,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          // Chart Canvas Simulation
          Expanded(
            child: Container(
              color: palette.background,
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.candlestick_chart, size: 80, color: palette.bullishText),
                    const SizedBox(height: 12),
                    Text('OHLCV Interactive Candle Feed', style: AppTypography.titleMedium),
                    const SizedBox(height: 4),
                    Text('EMA 20, VWAP & Supertrend active', style: AppTypography.bodySmall),
                  ],
                ),
              ),
            ),
          ),
          // Order Action Footer
          Container(
            padding: const EdgeInsets.all(16),
            color: palette.surface,
            child: Row(
              children: [
                Expanded(
                  child: BoldButton(
                    text: 'BUY (Simulated)',
                    onPressed: () => Navigator.pushNamed(context, '/paper_terminal'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: BoldButton(
                    text: 'SELL (Simulated)',
                    variant: BoldButtonVariant.danger,
                    onPressed: () => Navigator.pushNamed(context, '/paper_terminal'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
