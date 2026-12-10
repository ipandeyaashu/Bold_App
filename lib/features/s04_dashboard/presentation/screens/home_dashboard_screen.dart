import 'package:flutter/material.dart';
import '../../../../core/constants/app_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/theme_palette.dart';
import '../../../../core/widgets/gradient_background.dart';

/// S04 — Home Dashboard (matches the Figma prototype)
///
/// Header keeps the notification and profile icons at the top-right.
/// Only existing routes are used, so no other screen or flow is affected.
class HomeDashboardScreen extends StatelessWidget {
  const HomeDashboardScreen({super.key});

  // ---- Demo data (replace with your feed) ----
  static const String _userName = 'Arjun';

  static const _indices = [
    _Index('NIFTY 50', '22,147.00', '0.62%', true,
        [8, 9, 8.6, 10, 9.5, 11, 10.4, 12, 11.2, 13, 12.4, 14]),
    _Index('SENSEX', '72,831.94', '0.48%', true,
        [9, 8.4, 9.8, 9.2, 10.6, 10, 11.4, 10.8, 12, 11.6, 13, 12.6]),
    _Index('BANK NIFTY', '47,512.30', '0.21%', false,
        [13, 12.4, 12.8, 11.8, 12, 11, 11.4, 10.6, 11, 10.2, 10.6, 10]),
  ];

  static const _movers = [
    _Mover('RELIANCE', 'NSE · Vol 4.2M', '₹2,947.80', '1.84%', true,
        [8, 9, 8.6, 10, 9.5, 11, 10.4, 12, 11.2, 13, 12.4, 13.5]),
    _Mover('HDFCBANK', 'NSE · Vol 8.6M', '₹1,438.20', '0.72%', false,
        [13, 12.6, 12.8, 11.8, 12.2, 11, 11.6, 10.4, 10.8, 9.8, 10.2, 9.6]),
    _Mover('TATAMOTORS', 'NSE · Vol 12.1M', '₹982.40', '2.41%', true,
        [7, 8.4, 7.8, 9.4, 8.8, 10.6, 10, 11.6, 10.8, 12.4, 11.8, 13.4]),
  ];

  static const _sectors = [
    ['AUTO', '1.8%', 'up'],
    ['IT', '0.7%', 'up'],
    ['BANK', '0.4%', 'down'],
    ['METAL', '1.2%', 'up'],
  ];

  static const _signals = [
    _Signal(
      symbol: 'RELIANCE',
      side: 'LONG',
      time: '10:38',
      setup: 'VWAP reclaim + volume expansion',
      tags: ['15m', 'Fresh', 'v2.4'],
      entry: '₹2,945',
      stop: '₹2,910',
      target: '₹3,020',
      riskPct: '1.0%',
      rationale:
      'Price reclaimed VWAP on the 15-minute chart with volume at 1.6x the '
          'recent average, and the sector is trending up.',
    ),
  ];

  static const _headlines = [
    ['RESULTS', '18 MIN AGO',
      'Infosys margin outlook steadies as large-deal pipeline strengthens'],
    ['MACRO', '1 HR AGO', 'RBI keeps repo rate unchanged; stance stays neutral'],
    ['FLOWS', '2 HR AGO', 'FIIs turn net buyers for the third straight session'],
  ];

  // ---- Market status ----
  bool get _marketOpen {
    final ist = DateTime.now().toUtc().add(const Duration(hours: 5, minutes: 30));
    if (ist.weekday > 5) return false;
    final mins = ist.hour * 60 + ist.minute;
    return mins >= 9 * 60 + 15 && mins <= 15 * 60 + 30;
  }

  String get _greeting {
    final ist = DateTime.now().toUtc().add(const Duration(hours: 5, minutes: 30));
    final h = ist.hour;
    final part = h < 12 ? 'morning' : (h < 17 ? 'afternoon' : 'evening');
    return 'Good $part, $_userName';
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Scaffold(
      appBar: AppBar(
        flexibleSpace: const GradientHeaderBackground(),
        backgroundColor: Colors.transparent,
        foregroundColor: palette.onGradient,
        iconTheme: IconThemeData(color: palette.onGradient),
        automaticallyImplyLeading: false,
        titleSpacing: 16,
        title: Row(
          children: [
            const _LogoMark(size: 36),
            const SizedBox(width: 10),
            Text(
              'BOLD',
              style: AppTypography.titleLarge.copyWith(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                letterSpacing: 2,
                color: palette.onGradient,
              ),
            ),
          ],
        ),
        actions: [
          const _DelayedPill(),
          const SizedBox(width: 4),
          // Notifications (position unchanged: top-right)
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
                  decoration: BoxDecoration(
                    color: palette.bearish,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ],
          ),
          // Profile (position unchanged: top-right)
          IconButton(
            icon: const Icon(Icons.account_circle_outlined),
            onPressed: () => Navigator.pushNamed(context, '/profile'),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(height: 1, color: palette.divider),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(_greeting,
                style: AppTypography.bodyMedium
                    .copyWith(color: palette.textSecondary)),
            const SizedBox(height: 4),
            Text(
              _marketOpen ? 'Markets are open' : 'Markets are closed',
              style: AppTypography.displayLarge
                  .copyWith(fontSize: 26, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 16),
            _buildDelayBanner(context),
            const SizedBox(height: 16),
            _buildIndices(context),
            const SizedBox(height: 24),
            _sectionTitle('Quick access'),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _quickAction(context, Icons.center_focus_strong_outlined,
                    'Scan', '/scanner'),
                _quickAction(
                    context, Icons.query_stats, 'Research', '/research'),
                _quickAction(context, Icons.account_tree_outlined,
                    'Build algo', '/strategy_builder'),
                _quickAction(context, Icons.candlestick_chart_outlined,
                    'Paper trade', '/paper_terminal'),
              ],
            ),
            const SizedBox(height: 20),
            _buildPaperEquity(context),
            const SizedBox(height: 24),
            _sectionHeader(context, 'Watchlist movers', 'View all', '/watchlist'),
            const SizedBox(height: 12),
            _buildMovers(context),
            const SizedBox(height: 24),
            _sectionTitle('Sector pulse'),
            const SizedBox(height: 12),
            _buildSectors(context),
            const SizedBox(height: 24),
            _sectionHeader(context, 'Latest signals', 'All signals', '/signals'),
            const SizedBox(height: 12),
            ..._signals.map((s) => _buildSignal(context, s)),
            const SizedBox(height: 24),
            _sectionHeader(context, 'Research desk', 'Explore', '/research'),
            const SizedBox(height: 12),
            ..._headlines.map((h) => _buildHeadline(context, h)),
            const SizedBox(height: 8),
            Text(
              'Paper trading only. Quotes are indicative. Markets involve risk.',
              textAlign: TextAlign.center,
              style: AppTypography.bodySmall,
            ),
          ],
        ),
      ),
    );
  }

  // ---------- Delay banner ----------

  Widget _buildDelayBanner(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: palette.warningText.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: palette.warningText.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Icon(Icons.access_time, size: 18, color: palette.warningText),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Quotes are delayed by 15 min · Source: NSE/BSE indicative',
              style: AppTypography.bodySmall.copyWith(
                color: palette.warningText,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------- Index cards ----------

  Widget _buildIndices(BuildContext context) {
    final palette = context.palette;
    return SizedBox(
      height: 120,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _indices.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (_, i) {
          final x = _indices[i];
          final color = x.up ? palette.bullishText : palette.bearishText;
          return SizedBox(
            width: 290,
            child: _Card(
              onTap: () => Navigator.pushNamed(context, '/research'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(x.name,
                      style: AppTypography.bodySmall.copyWith(fontSize: 12)),
                  const SizedBox(height: 8),
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Text(
                                x.value,
                                style: AppTypography.tabularFigures.copyWith(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w700,
                                  color: palette.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              _Change(
                                  text: x.pct, up: x.up, color: color, size: 12),
                            ],
                          ),
                        ),
                        _Sparkline(
                            data: x.spark, color: color, width: 100, height: 44),
                      ],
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

  // ---------- Quick access ----------

  Widget _quickAction(
      BuildContext context, IconData icon, String label, String route) {
    final palette = context.palette;
    return InkWell(
      onTap: () => Navigator.pushNamed(context, route),
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        width: 76,
        child: Column(
          children: [
            Container(
              width: 62,
              height: 62,
              decoration: BoxDecoration(
                color: palette.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: palette.border),
              ),
              child: Icon(icon, color: palette.bullishText, size: 26),
            ),
            const SizedBox(height: 8),
            Text(label,
                textAlign: TextAlign.center,
                style: AppTypography.bodySmall.copyWith(fontSize: 12)),
          ],
        ),
      ),
    );
  }

  // ---------- Paper equity ----------

  Widget _buildPaperEquity(BuildContext context) {
    final palette = context.palette;
    return _Card(
      onTap: () => Navigator.pushNamed(context, '/paper_terminal'),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('PAPER EQUITY',
                  style: AppTypography.labelSmall
                      .copyWith(letterSpacing: 1, fontSize: 12)),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: palette.bullishText.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'SIMULATION',
                  style: AppTypography.labelSmall.copyWith(
                    color: palette.bullishText,
                    fontWeight: FontWeight.w700,
                    fontSize: 10,
                  ),
                ),
              ),
              const Spacer(),
              Icon(Icons.chevron_right, color: palette.textSecondary),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Virtual balance',
                        style: AppTypography.bodySmall.copyWith(fontSize: 12)),
                    const SizedBox(height: 6),
                    Text(
                      '₹1,03,820',
                      style: AppTypography.displayLarge
                          .copyWith(fontSize: 30, fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('Today',
                      style: AppTypography.bodySmall.copyWith(fontSize: 12)),
                  const SizedBox(height: 6),
                  _Change(
                    text: '+₹1,240',
                    up: true,
                    color: palette.bullishText,
                    size: 14,
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: 0.6,
              minHeight: 6,
              backgroundColor: palette.elevatedSurface,
              valueColor: AlwaysStoppedAnimation(palette.bullish),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                    color: palette.warningText, shape: BoxShape.circle),
              ),
              const SizedBox(width: 8),
              Text('Paper ledger • Updated 10:42 IST',
                  style: AppTypography.bodySmall.copyWith(fontSize: 12)),
            ],
          ),
        ],
      ),
    );
  }

  // ---------- Watchlist movers ----------

  Widget _buildMovers(BuildContext context) {
    final palette = context.palette;
    return Container(
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: palette.border),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Column(
          children: [
            for (var i = 0; i < _movers.length; i++) ...[
              if (i > 0) Divider(height: 1, color: palette.divider),
              _moverRow(context, _movers[i]),
            ],
          ],
        ),
      ),
    );
  }

  Widget _moverRow(BuildContext context, _Mover m) {
    final palette = context.palette;
    final color = m.up ? palette.bullishText : palette.bearishText;
    return InkWell(
      onTap: () => Navigator.pushNamed(context, '/research'), // instrument details
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        child: Row(
          children: [
            Expanded(
              flex: 4,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(m.symbol,
                      style: AppTypography.titleMedium
                          .copyWith(fontSize: 15, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Text(m.meta,
                      style: AppTypography.bodySmall.copyWith(fontSize: 11)),
                ],
              ),
            ),
            _Sparkline(data: m.spark, color: color, width: 76, height: 32),
            const SizedBox(width: 12),
            Expanded(
              flex: 4,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(m.price,
                      style: AppTypography.tabularFigures.copyWith(
                          fontSize: 15, color: palette.textPrimary)),
                  const SizedBox(height: 4),
                  _Change(text: m.pct, up: m.up, color: color, size: 12),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------- Sector pulse ----------

  Widget _buildSectors(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < _sectors.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(child: _sectorTile(context, _sectors[i])),
        ],
      ],
    );
  }

  Widget _sectorTile(BuildContext context, List<String> s) {
    final palette = context.palette;
    final up = s[2] == 'up';
    final color = up ? palette.bullishText : palette.bearishText;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Column(
        children: [
          Text(s[0], style: AppTypography.bodySmall.copyWith(fontSize: 11)),
          const SizedBox(height: 6),
          _Change(
            text: s[1],
            up: up,
            color: color,
            size: 12,
          ),
        ],
      ),
    );
  }

  // ---------- Signals ----------

  Widget _buildSignal(BuildContext context, _Signal s) {
    final palette = context.palette;
    return _Card(
      onTap: () => _showSignalSheet(context, s),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(s.symbol,
                  style: AppTypography.titleLarge
                      .copyWith(fontSize: 20, fontWeight: FontWeight.w800)),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: palette.bullishText.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  s.side,
                  style: AppTypography.labelSmall.copyWith(
                    color: palette.bullishText,
                    fontWeight: FontWeight.w700,
                    fontSize: 10,
                  ),
                ),
              ),
              const Spacer(),
              Text(s.time,
                  style: AppTypography.bodySmall.copyWith(fontSize: 12)),
            ],
          ),
          const SizedBox(height: 12),
          Text(s.setup, style: AppTypography.bodyMedium),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: s.tags
                .map((t) => Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: palette.elevatedSurface,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(t,
                  style:
                  AppTypography.bodySmall.copyWith(fontSize: 11)),
            ))
                .toList(),
          ),
        ],
      ),
    );
  }

  /// Signal tap → rationale + risk parameters
  void _showSignalSheet(BuildContext context, _Signal s) {
    final palette = context.palette;
    showModalBottomSheet(
      context: context,
      backgroundColor: palette.surface,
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
              Text('${s.symbol} · ${s.side}', style: AppTypography.titleLarge),
              const SizedBox(height: 4),
              Text(s.setup, style: AppTypography.bodySmall),
              const SizedBox(height: 16),
              Text('RATIONALE', style: AppTypography.labelSmall),
              const SizedBox(height: 6),
              Text(s.rationale, style: AppTypography.bodyMedium),
              const SizedBox(height: 16),
              Text('RISK PARAMETERS', style: AppTypography.labelSmall),
              const SizedBox(height: 8),
              _riskRow(context, 'Entry', s.entry),
              _riskRow(context, 'Stop loss', s.stop),
              _riskRow(context, 'Target', s.target),
              _riskRow(context, 'Risk per trade', s.riskPct),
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
                        foregroundColor: AppColors.onBullish,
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

  Widget _riskRow(BuildContext context, String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: AppTypography.bodySmall),
        Text(value,
            style: AppTypography.tabularFigures
                .copyWith(color: context.palette.textPrimary)),
      ],
    ),
  );

  // ---------- Research desk ----------

  Widget _buildHeadline(BuildContext context, List<String> h) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: _Card(
        onTap: () => Navigator.pushNamed(context, '/research'),
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${h[0]} • ${h[1]}',
              style: AppTypography.labelSmall.copyWith(
                color: context.palette.bullishText,
                letterSpacing: 1,
                fontSize: 11,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              h[2],
              style: AppTypography.titleMedium
                  .copyWith(fontSize: 17, fontWeight: FontWeight.w500),
            ),
          ],
        ),
      ),
    );
  }

  // ---------- Shared bits ----------

  Widget _sectionTitle(String t) => Text(
    t,
    style: AppTypography.titleMedium
        .copyWith(fontSize: 18, fontWeight: FontWeight.w700),
  );

  Widget _sectionHeader(
      BuildContext context, String title, String action, String route) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _sectionTitle(title),
        InkWell(
          onTap: () => Navigator.pushNamed(context, route),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Text(
              action,
              style: AppTypography.bodyMedium.copyWith(
                color: context.palette.bullishText,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ======================= Small widgets =======================

/// App logo (AppIcons.applogo). The source image has padding around the tile,
/// so it is scaled up and clipped to show the tile at full size.
class _LogoMark extends StatelessWidget {
  final double size;
  const _LogoMark({required this.size});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.26),
      child: SizedBox(
        width: size,
        height: size,
        child: Transform.scale(
          scale: 1.62,
          child: Image.asset(AppIcons.applogo, fit: BoxFit.cover),
        ),
      ),
    );
  }
}

class _DelayedPill extends StatelessWidget {
  const _DelayedPill();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha:0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.warning.withValues(alpha:0.45)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: const BoxDecoration(
                color: AppColors.warning, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            'Delayed',
            style: AppTypography.labelSmall.copyWith(
              color: AppColors.warning,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class _Card extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;

  const _Card({
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(16),
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Material(
      color: palette.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: palette.border),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// ▲ / ▼ with value, coloured green or red.
class _Change extends StatelessWidget {
  final String text;
  final bool up;
  final Color color;
  final double size;

  const _Change({
    required this.text,
    required this.up,
    required this.color,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    final hasSign = text.startsWith('+') || text.startsWith('−');
    final label = hasSign ? text : (up ? '+$text' : '−$text');
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(up ? Icons.arrow_drop_up : Icons.arrow_drop_down,
            color: color, size: size + 8),
        Text(
          label,
          style: TextStyle(
            color: color,
            fontSize: size,
            fontWeight: FontWeight.w600,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _Sparkline extends StatelessWidget {
  final List<double> data;
  final Color color;
  final double width;
  final double height;

  const _Sparkline({
    required this.data,
    required this.color,
    required this.width,
    required this.height,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(width, height),
      painter: _SparklinePainter(data, color),
    );
  }
}

class _SparklinePainter extends CustomPainter {
  final List<double> data;
  final Color color;
  _SparklinePainter(this.data, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    if (data.length < 2) return;
    final minV = data.reduce((a, b) => a < b ? a : b);
    final maxV = data.reduce((a, b) => a > b ? a : b);
    final range = (maxV - minV) == 0 ? 1 : (maxV - minV);
    final dx = size.width / (data.length - 1);

    final points = <Offset>[
      for (var i = 0; i < data.length; i++)
        Offset(i * dx, size.height - ((data[i] - minV) / range) * (size.height - 4) - 2),
    ];

    final line = Path()..moveTo(points.first.dx, points.first.dy);
    for (final p in points.skip(1)) {
      line.lineTo(p.dx, p.dy);
    }

    final fill = Path.from(line)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color.withValues(alpha:0.28), color.withValues(alpha:0.0)],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      line,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _SparklinePainter old) =>
      old.data != data || old.color != color;
}

// ======================= Data models =======================

class _Index {
  final String name, value, pct;
  final bool up;
  final List<double> spark;
  const _Index(this.name, this.value, this.pct, this.up, this.spark);
}

class _Mover {
  final String symbol, meta, price, pct;
  final bool up;
  final List<double> spark;
  const _Mover(this.symbol, this.meta, this.price, this.pct, this.up, this.spark);
}

class _Signal {
  final String symbol, side, time, setup, entry, stop, target, riskPct, rationale;
  final List<String> tags;
  const _Signal({
    required this.symbol,
    required this.side,
    required this.time,
    required this.setup,
    required this.tags,
    required this.entry,
    required this.stop,
    required this.target,
    required this.riskPct,
    required this.rationale,
  });
}