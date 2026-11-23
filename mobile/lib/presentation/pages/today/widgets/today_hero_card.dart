import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_decorations.dart';
import '../../../../core/constants/app_icons.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/constants/locale_keys.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../cubits/today/today/today_cubit.dart';
import '../../../widgets/app_icon.dart';

/// "Bugünkü mesajın" — the synthesized message of the day.
class TodayHeroCard extends StatelessWidget {
  const TodayHeroCard({required this.data, required this.onTap, super.key});

  final TodayData data;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final message = data.message.resolve(context.tr);
    return Semantics(
      button: true,
      child: DecoratedBox(
        decoration: AppDecorations.heroCard.copyWith(
          boxShadow: [
            BoxShadow(
              color: AppColors.bgBase.withValues(alpha: 0.6),
              blurRadius: 40,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: Material(
          color: AppColors.transparent,
          borderRadius: BorderRadius.circular(AppRadii.xl),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpacing.sm,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          context
                              .tr(LocaleKeys.todayMessageTitle)
                              .toUpperCase(),
                          style: AppTextStyles.overline,
                        ),
                      ),
                      _Sources(data: data),
                    ],
                  ),
                  Text(
                    message,
                    style: AppTextStyles.h3.copyWith(fontSize: 21, height: 1.3),
                  ),
                  Row(
                    spacing: 6,
                    children: [
                      Flexible(
                        child: Text(
                          context.tr(LocaleKeys.todayMessageMore),
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.gold,
                          ),
                        ),
                      ),
                      const AppIcon(
                        AppIcons.arrowRight,
                        size: 14,
                        color: AppColors.gold,
                        strokeWidth: 2,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Small source chips: sun sign, tarot numeral, moon, personal day.
class _Sources extends StatelessWidget {
  const _Sources({required this.data});

  final TodayData data;

  @override
  Widget build(BuildContext context) {
    Widget chip(Widget child) => Container(
      width: 22,
      height: 22,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: AppColors.line,
        shape: BoxShape.circle,
      ),
      child: child,
    );
    TextStyle small(double size) => TextStyle(
      fontSize: size,
      fontWeight: FontWeight.w600,
      color: AppColors.gold,
      height: 1,
    );
    return Semantics(
      label: context.tr(LocaleKeys.todayMessageSources),
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.xxs,
        children: [
          if (data.sunSign != null)
            chip(Text(data.sunSign!.glyph, style: AppTextStyles.glyph(12))),
          if (data.dailyCard != null)
            chip(
              FittedBox(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: Text(data.dailyCard!.card.numeral, style: small(9)),
                ),
              ),
            ),
          chip(
            const AppIcon(
              AppIcons.ritual,
              size: 11,
              color: AppColors.gold,
              filled: true,
            ),
          ),
          if (data.personalDay != null)
            chip(Text('${data.personalDay}', style: small(11))),
        ],
      ),
    );
  }
}
