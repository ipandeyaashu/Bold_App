import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/widgets/curved_header.dart';
import '../../../../core/widgets/gradient_card.dart';
import '../../providers/research_provider.dart';

/// Landing view of the Research tab: one card per [ResearchCategory].
class ResearchCategoryList extends ConsumerWidget {
  const ResearchCategoryList({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        const CurvedHeader(title: 'Research', subtitle: 'Choose your market'),
        for (final category in ResearchCategory.values)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
            child: _CategoryCard(
              category: category,
              onTap: () =>
                  ref.read(selectedCategoryProvider.notifier).open(category),
            ),
          ),
      ],
    );
  }
}

class _CategoryCard extends StatelessWidget {
  final ResearchCategory category;
  final VoidCallback onTap;
  const _CategoryCard({required this.category, required this.onTap});

  IconData get _icon => switch (category) {
    ResearchCategory.equity => Icons.show_chart_rounded,
    ResearchCategory.fno => Icons.candlestick_chart_outlined,
    ResearchCategory.commodities => Icons.oil_barrel_outlined,
  };

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: GradientBorderCard(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
          child: Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: AppColors.white,
                child: Icon(_icon, color: AppColors.cardDark),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    context.reusableText(
                      text: category.label,
                      role: AppTextRole.heading,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppColors.white,
                    ),
                    const SizedBox(height: 4),
                    context.reusableText(
                      text: category.description,
                      role: AppTextRole.body,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w400,
                      color: AppColors.cardMuted,
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: AppColors.white),
            ],
          ),
        ),
      ),
    );
  }
}