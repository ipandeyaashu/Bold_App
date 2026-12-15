import 'package:flutter/material.dart';
import '../theme/app_typography.dart';
import '../theme/theme_palette.dart';

enum _StatusBadgeVariant { bullish, bearish, warning, neutral, custom }

class StatusBadge extends StatelessWidget {
  final String label;
  final Color? color;
  final IconData? icon;
  final _StatusBadgeVariant _variant;

  const StatusBadge({
    super.key,
    required this.label,
    required Color this.color,
    this.icon,
  }) : _variant = _StatusBadgeVariant.custom;

  const StatusBadge._semantic({
    required this.label,
    required _StatusBadgeVariant variant,
    this.icon,
  })  : color = null,
        _variant = variant;

  factory StatusBadge.bullish(String label) => StatusBadge._semantic(
    label: label,
    variant: _StatusBadgeVariant.bullish,
    icon: Icons.arrow_upward,
  );

  factory StatusBadge.bearish(String label) => StatusBadge._semantic(
    label: label,
    variant: _StatusBadgeVariant.bearish,
    icon: Icons.arrow_downward,
  );

  factory StatusBadge.warning(String label) => StatusBadge._semantic(
    label: label,
    variant: _StatusBadgeVariant.warning,
    icon: Icons.warning_amber_rounded,
  );

  factory StatusBadge.neutral(String label) => StatusBadge._semantic(
    label: label,
    variant: _StatusBadgeVariant.neutral,
  );

  /// Badge for a scanner / algo run status returned by the backend.
  /// success/completed → green, stale/partial → amber, failed/error → red,
  /// anything else (running, pending, unknown) → neutral.
  factory StatusBadge.runStatus(String status) {
    final s = status.trim().toLowerCase();
    final label = s.isEmpty ? 'UNKNOWN' : s.toUpperCase();
    if (s.contains('fail') || s.contains('error')) {
      return StatusBadge.bearish(label);
    }
    if (s.contains('stale') || s.contains('partial')) {
      return StatusBadge.warning(label);
    }
    if (s.contains('success') ||
        s.contains('complete') ||
        s == 'ok' ||
        s == 'done') {
      return StatusBadge.bullish(label);
    }
    return StatusBadge.neutral(label);
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final resolvedColor = switch (_variant) {
      _StatusBadgeVariant.bullish => palette.bullishText,
      _StatusBadgeVariant.bearish => palette.bearishText,
      _StatusBadgeVariant.warning => palette.warningText,
      _StatusBadgeVariant.neutral => palette.textSecondary,
      _StatusBadgeVariant.custom => color!,
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: resolvedColor.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: resolvedColor.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: resolvedColor),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: AppTypography.labelSmall.copyWith(
              color: resolvedColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}