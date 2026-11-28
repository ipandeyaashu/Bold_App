import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/widgets/curved_header.dart';

/// S18 — Alerts & Notifications
///
/// Same curved gradient header as the main tabs (with a back arrow), and a
/// white body with light cards.
class AlertsScreen extends StatelessWidget {
  const AlertsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Scaffold(
        backgroundColor: AppColors.white,
        body: Column(
          children: [
            CurvedHeader(
              title: 'Notifications & Alerts',
              subtitle: 'Your latest updates',
              showBell: false,
              onBack: () => Navigator.maybePop(context),
            ),
            Expanded(
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  20,
                  4,
                  20,
                  24 + MediaQuery.of(context).padding.bottom,
                ),
                children: const [
                  _AlertCard(
                    icon: Icons.check_circle_outline,
                    iconColor: AppColors.primaryBullish,
                    title: 'Paper Order Executed',
                    desc:
                    'Bought 50 Qty of RELIANCE at ₹2,980.50 (Simulated Fill).',
                    time: '5m ago',
                  ),
                  _AlertCard(
                    icon: Icons.notifications_active_outlined,
                    iconColor: AppColors.lightWarning,
                    title: 'VWAP Breakout Alert',
                    desc: 'TATAMOTORS crossed above 15m VWAP (₹970.00).',
                    time: '24m ago',
                  ),
                  _AlertCard(
                    icon: Icons.shield_outlined,
                    iconColor: AppColors.accentBlue,
                    title: 'Risk Engine Checked',
                    desc:
                    'Daily loss limit check passed. Maximum drawdown is within 2%.',
                    time: '1h ago',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AlertCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String desc;
  final String time;

  const _AlertCard({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.desc,
    required this.time,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.lightFieldFill,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.lightFieldBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: iconColor.withValues(alpha: 0.12),
            ),
            child: Icon(icon, color: iconColor, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: appTs(
                          role: AppTextRole.body,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.lightText,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      time,
                      style: appTs(
                        role: AppTextRole.body,
                        fontSize: 12,
                        color: AppColors.lightHint,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  desc,
                  style: appTs(
                    role: AppTextRole.body,
                    fontSize: 13.5,
                    height: 1.4,
                    color: AppColors.lightTextSoft,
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