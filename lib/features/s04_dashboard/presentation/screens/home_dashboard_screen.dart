import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/bold_card.dart';
import '../../../../core/widgets/status_badge.dart';

/// S04 — Home Dashboard
///
/// Per brief:
///  • Market status, data-source status and notifications.
///  • NIFTY 50, SENSEX and BANK NIFTY cards; watchlist movers and sector performance.
///  • Scanner results and research headlines; paper equity, daily P&L and
///    simulated positions.
///  • Quick actions: Scan, Research, Build Algo and Paper Trade.
///  • Tapping an instrument opens details; tapping a signal opens rationale
///    and risk parameters.
///
/// Only existing routes are used, so no other screen or flow is affected.
class HomeDashboardScreen extends StatelessWidget {
  const HomeDashboardScreen({super.key});

  // ---- Demo data (replace with live/simulated feed) ----
  static const _indices = [
    ['NIFTY 50', '24,350.20', '+128.40', '+0.53%'],
    ['SENSEX', '80,112.45', '+402.10', '+0.50%'],
    ['BANK NIFTY', '52,180.90', '-85.20', '-0.16%'],
  ];

  static const _movers = [
    ['RELIANCE', 'Reliance Industries', '₹2,980.50', '+1.85%'],
    ['TCS', 'Tata Consultancy', '₹4,120.00', '-0.45%'],
    ['HDFCBANK', 'HDFC Bank Ltd', '₹1,645.20', '+0.92%'],
  ];

  static const _sectors = [
    ['IT', '+1.2%'],
    ['Banking', '-0.2%'],
    ['Auto', '+0.8%'],
    ['Pharma', '+0.4%'],
    ['Energy', '-0.6%'],
  ];

  static const _signals = [
    _Signal(
      symbol: 'RELIANCE',
      setup: 'Breakout above 20-day high',
      side: 'BUY',
      entry: '₹2,985',
      stop: '₹2,940',
      target: '₹3,075',
      riskPct: '1.0%',
      rationale:
      'Price closed above the 20-day high on 1.6x average volume, with RSI '
          'at 62 and the sector trending up.',
    ),
    _Signal(
      symbol: 'TCS',
      setup: 'Pullback to 50-DMA support',
      side: 'BUY',
      entry: '₹4,110',
      stop: '₹4,040',
      target: '₹4,260',
      riskPct: '0.8%',
      rationale:
      'Price is retesting the 50-day moving average in an uptrend, with '
          'declining sell volume on the pullback.',
    ),
    _Signal(
      symbol: 'ICICIBANK',
      setup: 'Bearish divergence on RSI',
      side: 'SELL',
      entry: '₹1,242',
      stop: '₹1,262',
      target: '₹1,200',
      riskPct: '0.7%',
      rationale:
      'Price made a higher high while RSI made a lower high, suggesting '
          'weakening momentum near resistance.',
    ),
  ];

  static const _headlines = [
    ['RBI keeps repo rate unchanged; stance stays neutral', 'Macro · 25m ago'],
    ['IT majors guide cautiously on deal pipeline', 'Sector · 1h ago'],
    ['FII flows turn net buyers for the third session', 'Markets · 2h ago'],
  ];

  static const _positions = [
    ['INFY', 'Long · 50 qty', '+₹1,240.00'],
    ['SBIN', 'Long · 100 qty', '+₹860.00'],
    ['NIFTY 24400 CE', 'Short · 1 lot', '-₹320.00'],
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.primaryBullish.withValues(alpha:0.15),
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Text(
                'PAPER',
                style: TextStyle(
                  color: AppColors.primaryBullish,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(width: 8),
            const Text('BOLD Terminal'),
          ],
        ),
        actions: [
          // Notifications with unread badge
          Stack(
            alignment: Alignment.center,
            children: [
              IconButton(
                icon: const Icon(Icons.notifications_none),
                onPressed: () => Navigator.pushNamed(context, '/alerts'),
              ),
              Positioned(
                right: 10,
                top: 10,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: AppColors.bearishLoss,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ],
          ),
          IconButton(
            icon: const Icon(Icons.account_circle_outlined),
            onPressed: () => Navigator.pushNamed(context, '/profile'),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildStatusRow(),
            const SizedBox(height: 16),
            _buildIndices(context),
            const SizedBox(height: 16),
            _buildPaperEquity(context),
            const SizedBox(height: 20),
            _sectionTitle('Quick Actions'),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _quickAction(context, Icons.radar, 'Scan', '/scanner'),
                _quickAction(context, Icons.search, 'Research', '/research'),
                _quickAction(context, Icons.auto_awesome, 'Build Algo',
                    '/strategy_builder'),
                _quickAction(
                    context, Icons.terminal, 'Paper Trade', '/paper_terminal'),
              ],
            ),
            const SizedBox(height: 24),
            _sectionHeader(context, 'Top Watchlist Movers', '/watchlist'),
            const SizedBox(height: 8),
            ..._movers.map((m) => _buildMover(context, m)),
            const SizedBox(height: 16),
            _sectionTitle('Sector Performance'),
            const SizedBox(height: 12),
            _buildSectors(),
            const SizedBox(height: 24),
            _sectionHeader(context, 'Scanner Results', '/scanner'),
            const SizedBox(height: 8),
            ..._signals.map((s) => _buildSignal(context, s)),
            const SizedBox(height: 16),
            _sectionHeader(context, 'Research Headlines', '/research'),
            const SizedBox(height: 8),
            ..._headlines.map((h) => _buildHeadline(context, h)),
            const SizedBox(height: 16),
            const _RiskFooter(),
          ],
        ),
      ),
    );
  }

  // ---------- Status ----------

  Widget _buildStatusRow() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        StatusBadge(
          label: 'Market Open · NSE/BSE',
          color: AppColors.primaryBullish,
          icon: Icons.circle,
        ),
        StatusBadge(
          label: 'Data: Simulated feed',
          color: AppColors.accentBlue,
          icon: Icons.cloud_done_outlined,
        ),
      ],
    );
  }

  // ---------- Indices ----------

  Widget _buildIndices(BuildContext context) {
    return SizedBox(
      height: 92,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _indices.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (_, i) {
          final x = _indices[i];
          final isBull = x[2].startsWith('+');
          return SizedBox(
            width: 150,
            child: BoldCard(
              padding: const EdgeInsets.all(12),
              onTap: () => Navigator.pushNamed(context, '/research'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(x[0], style: AppTypography.labelSmall),
                  const SizedBox(height: 4),
                  Text(x[1],
                      style: AppTypography.tabularFigures
                          .copyWith(fontSize: 16, color: AppColors.primaryText)),
                  const SizedBox(height: 2),
                  Text(
                    '${x[2]} (${x[3]})',
                    style: TextStyle(
                      color:
                      isBull ? AppColors.primaryBullish : AppColors.bearishLoss,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // ---------- Paper equity, daily P&L, positions ----------

  Widget _buildPaperEquity(BuildContext context) {
    return BoldCard(
      elevated: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('PAPER EQUITY', style: AppTypography.labelSmall),
              StatusBadge.bullish('Daily P&L +₹4,250.00'),
            ],
          ),
          const SizedBox(height: 8),
          Text('₹10,04,250.00',
              style: AppTypography.displayLarge.copyWith(fontSize: 26)),
          const SizedBox(height: 4),
          Text('Simulated funds · Available margin ₹8,45,000.00',
              style: AppTypography.bodySmall),
          const SizedBox(height: 12),
          const Divider(height: 1, color: AppColors.divider),
          const SizedBox(height: 8),
          Text('SIMULATED POSITIONS', style: AppTypography.labelSmall),
          const SizedBox(height: 4),
          ..._positions.map((p) {
            final isBull = p[2].startsWith('+');
            return InkWell(
              onTap: () => Navigator.pushNamed(context, '/paper_terminal'),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(p[0],
                            style: AppTypography.titleMedium
                                .copyWith(fontSize: 14)),
                        Text(p[1], style: AppTypography.bodySmall),
                      ],
                    ),
                    Text(
                      p[2],
                      style: AppTypography.tabularFigures.copyWith(
                        color: isBull
                            ? AppColors.primaryBullish
                            : AppColors.bearishLoss,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  // ---------- Movers & sectors ----------

  Widget _buildMover(BuildContext context, List<String> m) {
    final isBull = m[3].startsWith('+');
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: BoldCard(
        onTap: () => Navigator.pushNamed(context, '/research'), // instrument details
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(m[0],
                    style: AppTypography.titleMedium.copyWith(fontSize: 14)),
                Text(m[1], style: AppTypography.bodySmall),
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(m[2],
                    style: AppTypography.tabularFigures
                        .copyWith(color: AppColors.primaryText)),
                Text(
                  m[3],
                  style: TextStyle(
                    color:
                    isBull ? AppColors.primaryBullish : AppColors.bearishLoss,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectors() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: _sectors.map((s) {
        final isBull = s[1].startsWith('+');
        final color = isBull ? AppColors.primaryBullish : AppColors.bearishLoss;
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: color.withValues(alpha:0.12),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: color.withValues(alpha:0.3)),
          ),
          child: Text(
            '${s[0]}  ${s[1]}',
            style: AppTypography.labelSmall
                .copyWith(color: color, fontWeight: FontWeight.w600),
          ),
        );
      }).toList(),
    );
  }

  // ---------- Signals (scanner results) ----------

  Widget _buildSignal(BuildContext context, _Signal s) {
    final isBuy = s.side == 'BUY';
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: BoldCard(
        onTap: () => _showSignalSheet(context, s),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(s.symbol,
                      style:
                      AppTypography.titleMedium.copyWith(fontSize: 14)),
                  const SizedBox(height: 2),
                  Text(s.setup, style: AppTypography.bodySmall),
                ],
              ),
            ),
            isBuy ? StatusBadge.bullish('BUY') : StatusBadge.bearish('SELL'),
          ],
        ),
      ),
    );
  }

  /// Signal tap → rationale + risk parameters
  void _showSignalSheet(BuildContext context, _Signal s) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('${s.symbol} · ${s.side}',
                      style: AppTypography.titleLarge),
                  s.side == 'BUY'
                      ? StatusBadge.bullish('Signal')
                      : StatusBadge.bearish('Signal'),
                ],
              ),
              const SizedBox(height: 4),
              Text(s.setup, style: AppTypography.bodySmall),
              const SizedBox(height: 16),
              Text('RATIONALE', style: AppTypography.labelSmall),
              const SizedBox(height: 6),
              Text(s.rationale, style: AppTypography.bodyMedium),
              const SizedBox(height: 16),
              Text('RISK PARAMETERS', style: AppTypography.labelSmall),
              const SizedBox(height: 8),
              _riskRow('Entry', s.entry),
              _riskRow('Stop loss', s.stop),
              _riskRow('Target', s.target),
              _riskRow('Risk per trade', s.riskPct),
              const SizedBox(height: 12),
              Text(
                'Educational signal for paper trading. Not investment advice; '
                    'markets involve risk.',
                style: AppTypography.bodySmall,
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        Navigator.pop(ctx);
                        Navigator.pushNamed(context, '/research');
                      },
                      child: const Text('View Details'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryBullish,
                        foregroundColor: Colors.black,
                      ),
                      onPressed: () {
                        Navigator.pop(ctx);
                        Navigator.pushNamed(context, '/paper_terminal');
                      },
                      child: const Text('Paper Trade'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _riskRow(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: AppTypography.bodySmall),
        Text(value,
            style: AppTypography.tabularFigures
                .copyWith(color: AppColors.primaryText)),
      ],
    ),
  );

  // ---------- Research headlines ----------

  Widget _buildHeadline(BuildContext context, List<String> h) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: BoldCard(
        onTap: () => Navigator.pushNamed(context, '/research'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(h[0], style: AppTypography.bodyMedium),
            const SizedBox(height: 4),
            Text(h[1], style: AppTypography.bodySmall),
          ],
        ),
      ),
    );
  }

  // ---------- Shared bits ----------

  Widget _sectionTitle(String t) => Text(t, style: AppTypography.titleMedium);

  Widget _sectionHeader(BuildContext context, String title, String route) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title, style: AppTypography.titleMedium),
        TextButton(
          onPressed: () => Navigator.pushNamed(context, route),
          child: const Text('View All',
              style: TextStyle(color: AppColors.primaryBullish)),
        ),
      ],
    );
  }

  Widget _quickAction(
      BuildContext context, IconData icon, String label, String route) {
    return InkWell(
      onTap: () => Navigator.pushNamed(context, route),
      borderRadius: BorderRadius.circular(10),
      child: SizedBox(
        width: 74,
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Icon(icon, color: AppColors.primaryBullish, size: 24),
            ),
            const SizedBox(height: 6),
            Text(label,
                textAlign: TextAlign.center, style: AppTypography.bodySmall),
          ],
        ),
      ),
    );
  }
}

class _Signal {
  final String symbol, setup, side, entry, stop, target, riskPct, rationale;
  const _Signal({
    required this.symbol,
    required this.setup,
    required this.side,
    required this.entry,
    required this.stop,
    required this.target,
    required this.riskPct,
    required this.rationale,
  });
}

class _RiskFooter extends StatelessWidget {
  const _RiskFooter();

  @override
  Widget build(BuildContext context) {
    return Text(
      'Paper trading only. Market data is simulated. Markets involve risk.',
      textAlign: TextAlign.center,
      style: AppTypography.bodySmall,
    );
  }
}