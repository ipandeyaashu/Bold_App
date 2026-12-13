import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_system_ui.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/theme/theme_palette.dart';
import '../../../../core/widgets/curved_header.dart';
import '../../../../core/widgets/top_snackbar.dart';
import '../../../../model/subscription/subscription_plan.dart';
import '../../providers/subscription_provider.dart';

/// S19 — Subscription plans.
///
/// Opened from Research ("Subscribe to unlock" / the lock card) and from the
/// drawer. A successful purchase closes the screen; Research then shows the
/// live calls because subscriptionProvider turns true.
///
/// Uses the same gradient [CurvedHeader] as Research. Everything follows the
/// app theme through [AppPalette] (light and dark).
class SubscriptionScreen extends ConsumerStatefulWidget {
  const SubscriptionScreen({super.key});

  @override
  ConsumerState<SubscriptionScreen> createState() => _SubscriptionScreenState();
}

class _SubscriptionScreenState extends ConsumerState<SubscriptionScreen> {
  static const _brand = 'BOLD';

  String? _selectedId;
  bool _paying = false;

  static final NumberFormat _inr = NumberFormat.decimalPattern('en_IN');
  static String _money(int v) => '₹${_inr.format(v)}';

  SubscriptionPlan? _selected(List<SubscriptionPlan> plans) {
    if (plans.isEmpty) return null;
    return plans.firstWhere(
          (p) => p.id == _selectedId,
      orElse: () => plans.firstWhere((p) => p.bestSelling,
          orElse: () => plans.first),
    );
  }

  Future<void> _subscribe(SubscriptionPlan plan) async {
    if (_paying) return;
    setState(() => _paying = true);
    try {
      await ref.read(subscriptionProvider.notifier).subscribe(plan);
      if (!mounted) return;
      TopSnackBar.show(context, 'Subscribed. Live calls are unlocked.');
      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (mounted) TopSnackBar.show(context, e.message, isError: true);
    } catch (_) {
      if (mounted) {
        TopSnackBar.show(context, 'Payment failed. Please try again.',
            isError: true);
      }
    } finally {
      if (mounted) setState(() => _paying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    // Segment sent by the opener (Research passes the open category);
    // null (e.g. from the drawer) lists every segment.
    final args = ModalRoute.of(context)?.settings.arguments;
    final segment = args is String ? args : null;
    final plansAsync = ref.watch(subscriptionPlansProvider(segment));
    final activeSegments =
        ref.watch(activeSegmentsProvider).value ?? const <String>{};
    final plans = plansAsync.value ?? const <SubscriptionPlan>[];
    final selected = _selected(plans);
    // Subscribed to THIS plan's segment (an Equity plan must not block F&O).
    final subscribed = selected != null &&
        activeSegments.contains(selected.segmentCode.toUpperCase());
    final basic = plans.where((p) => !p.isCombo).toList();
    final combos = plans.where((p) => p.isCombo).toList();

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppSystemUi.styleFor(context),
      child: Scaffold(
        backgroundColor: palette.background,
        body: Column(
          children: [
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  // Same gradient app bar + curved sheet as the Research screen.
                  CurvedHeader(
                    title: 'Become a $_brand Believer',
                    subtitle: 'Check out our subscription plans',
                    onBack: () => Navigator.maybePop(context),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    child: plansAsync.when(
                      loading: () => const Padding(
                        padding: EdgeInsets.symmetric(vertical: 48),
                        child: Center(child: CircularProgressIndicator()),
                      ),
                      error: (e, _) => _PlansError(
                        message: e.toString(),
                        onRetry: () =>
                            ref.invalidate(subscriptionPlansProvider(segment)),
                      ),
                      data: (_) => plans.isEmpty
                          ? _PlansError(
                        message: 'No plans are available right now.',
                        onRetry: () =>
                            ref.invalidate(subscriptionPlansProvider(segment)),
                      )
                          : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (basic.isNotEmpty) ...[
                            _SectionHeading('$_brand Basic plan'),
                            const SizedBox(height: 10),
                            for (final p in basic) ...[
                              _PlanCard(
                                plan: p,
                                selected: p.id == selected?.id,
                                onTap: () =>
                                    setState(() => _selectedId = p.id),
                              ),
                              const SizedBox(height: 12),
                            ],
                          ],
                          if (combos.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            const _SectionHeading('Combo Yearly plans'),
                            const SizedBox(height: 10),
                            for (final p in combos) ...[
                              _PlanCard(
                                plan: p,
                                selected: p.id == selected?.id,
                                onTap: () =>
                                    setState(() => _selectedId = p.id),
                              ),
                              const SizedBox(height: 12),
                            ],
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (selected != null)
              _CheckoutBar(
                plan: selected,
                money: _money,
                paying: _paying,
                subscribed: subscribed,
                onSubscribe: () => _subscribe(selected),
              ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  final String text;
  const _SectionHeading(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: Text(
        text,
        style: appTs(
          fontSize: 17,
          fontWeight: FontWeight.w700,
          role: AppTextRole.heading,
          color: context.palette.textPrimary,
        ),
      ),
    );
  }
}

class _PlansError extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _PlansError({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              message,
              textAlign: TextAlign.center,
              style: appTs(
                fontSize: 14,
                fontWeight: FontWeight.w400,
                role: AppTextRole.body,
                color: palette.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            TextButton(onPressed: onRetry, child: const Text('Try again')),
          ],
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Plan card
// -----------------------------------------------------------------------------

class _PlanCard extends StatelessWidget {
  final SubscriptionPlan plan;
  final bool selected;
  final VoidCallback onTap;
  const _PlanCard({
    required this.plan,
    required this.selected,
    required this.onTap,
  });

  Color get _accent => switch (plan.months) {
    <= 1 => AppColors.planTeal,
    <= 6 => AppColors.planBlue,
    _ => AppColors.planBrown,
  };

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = _accent;

    // Pastel tint in light mode, deeper tint in dark mode.
    final fill = Color.alphaBlend(
      accent.withValues(alpha: isDark ? 0.24 : 0.12),
      palette.surface,
    );
    final accentText =
    isDark ? Color.lerp(accent, AppColors.white, 0.6)! : accent;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? accentText : Colors.transparent,
            width: 2,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                  14, plan.bestSelling ? 26 : 12, 14, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: palette.surface,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          plan.bestSelling
                              ? Icons.bubble_chart
                              : Icons.bubble_chart_outlined,
                          size: 24,
                          color: accentText,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Padding(
                          padding: EdgeInsets.zero,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                plan.name,
                                style: appTs(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  role: AppTextRole.heading,
                                  color: palette.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '₹${plan.perMonth}/month',
                                style: appTs(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w400,
                                  role: AppTextRole.body,
                                  color: palette.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (plan.discountPercent > 0)
                        _DiscountBadge(percent: plan.discountPercent),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: plan.code == null
                            ? const SizedBox.shrink()
                            : Text(
                          'Code: ${plan.code}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: appTs(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            role: AppTextRole.body,
                            color: accentText,
                          ),
                        ),
                      ),
                      // Struck-through price only when there is a discount.
                      if (plan.listPrice > plan.price) ...[
                        Text(
                          '₹${plan.listPrice}',
                          style: appTs(
                            fontSize: 13,
                            fontWeight: FontWeight.w400,
                            role: AppTextRole.body,
                            color: palette.textSecondary,
                            decoration: TextDecoration.lineThrough,
                            decorationColor: palette.bearish,
                          ),
                        ),
                        const SizedBox(width: 6),
                      ],
                      Text(
                        '₹${plan.price}',
                        style: appTs(
                          fontSize: 24,
                          fontWeight: FontWeight.w600,
                          role: AppTextRole.heading,
                          color: palette.textPrimary,
                          height: 1.0,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (plan.bestSelling)
              Positioned(
                top: 0,
                left: 0,
                child: Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: const BoxDecoration(
                    color: AppColors.planBestSelling,
                    borderRadius: BorderRadius.only(
                      bottomRight: Radius.circular(10),
                    ),
                  ),
                  child: Text(
                    'Best Selling',
                    style: appTs(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      role: AppTextRole.body,
                      color: AppColors.white,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _DiscountBadge extends StatelessWidget {
  final int percent;
  const _DiscountBadge({required this.percent});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.profitGreen,
        borderRadius: BorderRadius.circular(7),
      ),
      child: Text(
        '$percent% OFF',
        style: appTs(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          role: AppTextRole.body,
          color: AppColors.white,
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Bottom bar: total + Subscribe Now
// -----------------------------------------------------------------------------

class _CheckoutBar extends StatelessWidget {
  final SubscriptionPlan plan;
  final String Function(int) money;
  final bool paying;
  final bool subscribed;
  final VoidCallback onSubscribe;

  const _CheckoutBar({
    required this.plan,
    required this.money,
    required this.paying,
    required this.subscribed,
    required this.onSubscribe,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bottom = MediaQuery.of(context).padding.bottom;

    final buttonColor = isDark ? AppColors.white : AppColors.cardDark;
    final onButton = isDark ? AppColors.cardDark : AppColors.white;
    final segmentColor = isDark
        ? Color.lerp(AppColors.planSegment, AppColors.white, 0.45)!
        : AppColors.planSegment;
    final enabled = !paying && !subscribed;

    return Container(
      padding: EdgeInsets.fromLTRB(18, 14, 18, 12 + bottom),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: const [
          BoxShadow(
            color: AppColors.shadow,
            blurRadius: 18,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Text(
                'Total Payable',
                style: appTs(
                  fontSize: 14,
                  fontWeight: FontWeight.w400,
                  role: AppTextRole.body,
                  color: palette.textPrimary,
                ),
              ),
              const Spacer(),
              Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  border: Border.all(color: segmentColor),
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Text(
                  plan.segment,
                  style: appTs(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    role: AppTextRole.body,
                    color: segmentColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                money(plan.price),
                style: appTs(
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                  role: AppTextRole.heading,
                  color: palette.textPrimary,
                ),
              ),
              if (plan.listPrice > plan.price) ...[
                const SizedBox(width: 8),
                Text(
                  money(plan.listPrice),
                  style: appTs(
                    fontSize: 14,
                    fontWeight: FontWeight.w400,
                    role: AppTextRole.body,
                    color: palette.textSecondary,
                    decoration: TextDecoration.lineThrough,
                  ),
                ),
              ],
              const Spacer(),
              if (plan.savings > 0)
                Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: palette.bullish
                        .withValues(alpha: isDark ? 0.16 : 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'Save ${money(plan.savings)}',
                    style: appTs(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      role: AppTextRole.body,
                      color: palette.bullishText,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: Material(
              color: enabled
                  ? buttonColor
                  : buttonColor.withValues(alpha: 0.5),
              shape: const StadiumBorder(),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: enabled ? onSubscribe : null,
                child: Center(
                  child: paying
                      ? SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      color: onButton,
                    ),
                  )
                      : Text(
                    subscribed ? 'You are subscribed' : 'Subscribe Now',
                    style: appTs(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w600,
                      role: AppTextRole.heading,
                      color: onButton,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}