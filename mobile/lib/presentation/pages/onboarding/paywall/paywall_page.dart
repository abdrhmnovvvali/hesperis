import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_decorations.dart';
import '../../../../core/constants/app_icons.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/constants/locale_keys.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../router/app_router.dart';
import '../../../widgets/app_icon.dart';
import '../../../widgets/background/hesperis_scaffold.dart';
import '../../../widgets/buttons/hesperis_button.dart';
import '../../../widgets/buttons/circle_icon_button.dart';
import '../../../widgets/text/accent_title.dart';

/// Prices are placeholders until RevenueCat offerings are wired.
class PaywallPage extends StatefulWidget {
  const PaywallPage({super.key, this.standalone = false});

  /// Opened from inside the app (`/premium`): close/CTA pop back.
  /// Otherwise it is an onboarding step and continues to notifications.
  final bool standalone;

  @override
  State<PaywallPage> createState() => _PaywallPageState();
}

class _PaywallPageState extends State<PaywallPage> {
  bool _yearly = true;

  static const _yearPrice = '—';
  static const _monthEquivalent = '—';
  static const _weekPrice = '—';

  @override
  Widget build(BuildContext context) {
    final yearly = _yearly;
    // TODO(revenuecat): purchase the selected package before continuing.
    void next() => widget.standalone
        ? context.pop()
        : context.push(AppRoutes.onboardingNotify);

    final rows = [
      (LocaleKeys.paywallRowDaily, LocaleKeys.paywallRowDailyFree),
      (LocaleKeys.paywallRowChart, LocaleKeys.paywallRowChartFree),
      (LocaleKeys.paywallRowSpreads, LocaleKeys.paywallRowSpreadsFree),
      (LocaleKeys.paywallRowRitual, LocaleKeys.paywallRowRitualFree),
      (LocaleKeys.paywallRowAds, null),
    ];

    return HesperisScaffold(
      density: 60,
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(22, 8, 22, 12),
              children: [
                Row(
                  children: [
                    TextButton(
                      onPressed: () {},
                      child: Text(
                        context.tr(LocaleKeys.restore),
                        style: const TextStyle(color: AppColors.textTertiary),
                      ),
                    ),
                    const Spacer(),
                    CircleIconButton(
                      icon: AppIcons.close,
                      semanticLabel: MaterialLocalizations.of(context)
                          .closeButtonTooltip,
                      color: AppColors.textTertiary,
                      onPressed: next,
                    ),
                  ],
                ),
                const _CardFan(),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  context.tr(LocaleKeys.premiumName).toUpperCase(),
                  style: AppTextStyles.overline.copyWith(letterSpacing: 3),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),
                AccentTitle(
                  context.tr(LocaleKeys.paywallTitle),
                  style: AppTextStyles.h1.copyWith(height: 1.1),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.md),
                Container(
                  padding: const EdgeInsets.fromLTRB(14, 6, 14, 6),
                  decoration: AppDecorations.card().copyWith(
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    children: [
                      _CompareRow(
                        label: '',
                        free: Text(
                          context.tr(LocaleKeys.planFree),
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textTertiary,
                          ),
                        ),
                        premium: const Text(
                          'Premium',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.gold,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      for (final (label, free) in rows)
                        _CompareRow(
                          label: context.tr(label),
                          divider: true,
                          free: Text(
                            free == null ? '—' : context.tr(free),
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textTertiary,
                            ),
                          ),
                          premium: const AppIcon(
                            AppIcons.check,
                            size: 16,
                            color: AppColors.gold,
                            strokeWidth: 2.4,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                _PlanCard(
                  name: context.tr(LocaleKeys.planYear),
                  sub: context.tr(LocaleKeys.planYearSub).fill({
                    'price': _yearPrice,
                  }),
                  price: '$_monthEquivalent${context.tr(LocaleKeys.perMonth)}',
                  badge: context.tr(LocaleKeys.bestValue),
                  selected: yearly,
                  onTap: () => setState(() => _yearly = true),
                ),
                const SizedBox(height: AppSpacing.xs),
                _PlanCard(
                  name: context.tr(LocaleKeys.planWeek),
                  sub: context.tr(LocaleKeys.planWeekSub),
                  price: '$_weekPrice${context.tr(LocaleKeys.perWeek)}',
                  selected: !yearly,
                  onTap: () => setState(() => _yearly = false),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 0, 22, 12),
            child: Column(
              children: [
                HesperisButton(
                  label: context.tr(
                    yearly ? LocaleKeys.ctaTrial : LocaleKeys.ctaSubscribe,
                  ),
                  onPressed: next,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  context.tr(LocaleKeys.paywallFooter),
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textTertiary,
                    height: 1.5,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CardFan extends StatelessWidget {
  const _CardFan();

  @override
  Widget build(BuildContext context) {
    Widget card({required double angle, required bool front}) =>
        Transform.rotate(
          angle: angle,
          child: Container(
            width: front ? 70 : 64,
            height: front ? 110 : 100,
            decoration: BoxDecoration(
              gradient: front ? AppGradients.tarotCard : null,
              color: front ? null : AppColors.surface2,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: AppColors.gold.withValues(alpha: front ? 1 : 0.5),
              ),
              boxShadow: front ? AppShadows.goldGlow : null,
            ),
            child: front
                ? const Center(
                    child: AppIcon(
                      AppIcons.sparkle,
                      size: 40,
                      color: AppColors.gold,
                      filled: true,
                    ),
                  )
                : null,
          ),
        );
    return ExcludeSemantics(
      child: SizedBox(
        height: 118,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Transform.translate(
              offset: const Offset(-52, 8),
              child: card(angle: -0.24, front: false),
            ),
            Transform.translate(
              offset: const Offset(52, 8),
              child: card(angle: 0.24, front: false),
            ),
            card(angle: 0, front: true),
          ],
        ),
      ),
    );
  }
}

class _CompareRow extends StatelessWidget {
  const _CompareRow({
    required this.label,
    required this.free,
    required this.premium,
    this.divider = false,
  });

  final String label;
  final Widget free;
  final Widget premium;
  final bool divider;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 34),
    decoration: BoxDecoration(
      border: divider
          ? const Border(top: BorderSide(color: AppColors.surface3))
          : null,
    ),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(fontSize: 13, color: AppColors.textBody),
          ),
        ),
        SizedBox(width: 56, child: Center(child: free)),
        SizedBox(width: 64, child: Center(child: premium)),
      ],
    ),
  );
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.name,
    required this.sub,
    required this.price,
    required this.selected,
    required this.onTap,
    this.badge,
  });

  final String name;
  final String sub;
  final String price;
  final String? badge;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      button: true,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          constraints: const BoxConstraints(minHeight: 64),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: AppDecorations.card(selected: selected)
              .copyWith(borderRadius: BorderRadius.circular(18)),
          child: Row(
            children: [
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: selected ? AppColors.gold : AppColors.lineStrong,
                    width: 1.5,
                  ),
                ),
                alignment: Alignment.center,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: selected ? AppColors.gold : AppColors.transparent,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(name, style: AppTextStyles.titleSmall),
                        if (badge != null) ...[
                          const SizedBox(width: AppSpacing.xs),
                          Container(
                            height: 20,
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: AppColors.gold,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              badge!,
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: AppColors.bgBase,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    Text(
                      sub,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                price,
                style: AppTextStyles.titleSmall.copyWith(fontSize: 14),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
