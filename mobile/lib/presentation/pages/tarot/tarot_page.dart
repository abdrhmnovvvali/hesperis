import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/base/cubit/base_cubit.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_decorations.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/constants/locale_keys.dart';
import '../../../core/extensions/context_extensions.dart';
import '../../../cubits/tarot/home/tarot_home_cubit.dart';
import '../../../cubits/tarot/spread/spread_models.dart';
import '../../../cubits/tarot/tarot_access.dart';
import '../../../data/models/local/tarot_feature/tarot_readings_model.dart';
import '../../../router/app_router.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/background/hesperis_scaffold.dart';
import '../../widgets/feedback/state_views.dart';
import '../../widgets/navigation/hesperis_tab_bar.dart';
import 'widgets/spread_row.dart';
import 'widgets/tarot_card.dart';

/// Book icon of the "78 kart" button (design path).
const _bookIcon =
    'M4 19.5V5a2 2 0 0 1 2-2h14v16H6.5A2.5 2.5 0 0 0 4 21.5zM20 19v3H6.5';

/// Video icon of the rewarded-ad link.
const _videoIcon =
    'M5 5h14a3 3 0 0 1 3 3v8a3 3 0 0 1-3 3H5a3 3 0 0 1-3-3V8a3 3 0 0 1 3-3zM10 9.5v5l4-2.5z';

/// Tarot tab root.
class TarotPage extends StatelessWidget {
  const TarotPage({super.key});

  Future<void> _open(BuildContext context, String location) async {
    final cubit = context.read<TarotHomeCubit>();
    await context.push(location);
    // Daily card or free readings may have changed.
    await cubit.load();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<TarotHomeCubit>().state;
    return HesperisScaffold(
      density: 60,
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.page,
          AppSpacing.xs,
          AppSpacing.page,
          kTabBarHeight + context.bottomPadding + AppSpacing.md,
        ),
        children: [
          _Header(onLibrary: () => _open(context, AppRoutes.tarotLibrary)),
          const SizedBox(height: 14),
          switch (state) {
            Success(:final data) => Column(
              spacing: 14,
              children: [
                _DailyHero(
                  data: data,
                  onTap: () => _open(context, AppRoutes.tarotDaily),
                ),
                if (!TarotAccess.isPremium)
                  _FreeReadings(readings: data.readings),
              ],
            ),
            Failure() || NetworkFailure() => ErrorView(
              onRetry: context.read<TarotHomeCubit>().load,
            ),
            _ => const SkeletonCard(lines: 4),
          },
          const SizedBox(height: 14),
          Text(context.tr(LocaleKeys.tarotSpreads), style: AppTextStyles.title),
          const SizedBox(height: AppSpacing.xs),
          ..._spreads(context),
        ],
      ),
    );
  }

  List<Widget> _spreads(BuildContext context) {
    Widget row(SpreadType? type, String title, String sub, int cards) {
      final locked = type != null && type.premium && !TarotAccess.isPremium;
      return Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.xs),
        child: SpreadRow(
          title: context.tr(title),
          subtitle: context.tr(sub),
          cards: cards,
          locked: locked,
          onTap: () {
            if (locked) {
              context.push(AppRoutes.premium);
            } else if (type == null) {
              _open(context, AppRoutes.tarotYesNo);
            } else {
              _open(context, '${AppRoutes.tarotSpread}?type=${type.query}');
            }
          },
        ),
      );
    }

    return [
      row(null, LocaleKeys.tarotSpreadYesNo, LocaleKeys.tarotSpreadYesNoSub, 1),
      row(
        SpreadType.ppf,
        LocaleKeys.tarotSpreadPpf,
        LocaleKeys.tarotSpreadPpfSub,
        3,
      ),
      row(
        SpreadType.mindBodySpirit,
        LocaleKeys.tarotSpreadMbs,
        LocaleKeys.tarotSpreadMbsSub,
        3,
      ),
      row(
        SpreadType.love,
        LocaleKeys.tarotSpreadLove,
        LocaleKeys.tarotSpreadLoveSub,
        3,
      ),
      row(
        SpreadType.career,
        LocaleKeys.tarotSpreadCareer,
        LocaleKeys.tarotSpreadCareerSub,
        3,
      ),
    ];
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.onLibrary});

  final VoidCallback onLibrary;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 2,
            children: [
              Text(
                context.tr(LocaleKeys.tarotSubtitle),
                style: AppTextStyles.label,
              ),
              Semantics(
                header: true,
                child: Text(
                  context.tr(LocaleKeys.tarotTitle),
                  style: AppTextStyles.h1.copyWith(height: 1),
                ),
              ),
            ],
          ),
        ),
        Semantics(
          button: true,
          child: Material(
            color: AppColors.surface2.withValues(alpha: 0.9),
            shape: const StadiumBorder(side: BorderSide(color: AppColors.line)),
            child: InkWell(
              customBorder: const StadiumBorder(),
              onTap: onLibrary,
              child: Container(
                height: AppSizes.minTouch,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 6,
                  children: [
                    const AppIcon(
                      _bookIcon,
                      size: 16,
                      color: AppColors.lavender,
                    ),
                    Text(
                      context.tr(LocaleKeys.tarotLibraryButton),
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.lavender,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _DailyHero extends StatelessWidget {
  const _DailyHero({required this.data, required this.onTap});

  final TarotHomeData data;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final daily = data.daily;
    final String overline;
    final String title;
    final String body;
    final String link;
    if (daily == null) {
      overline = context.tr(LocaleKeys.tarotDailyTitle);
      title = context.tr(LocaleKeys.tarotDailyWaitingTitle);
      body = context.tr(LocaleKeys.tarotDailyWaitingSub);
      link = context.tr(LocaleKeys.tarotOpenCard);
    } else {
      overline = context.tr(LocaleKeys.tarotDailyRevealed);
      title = daily.card.keywords.take(2).join(' · ');
      body = daily.meaning;
      link = context.tr(LocaleKeys.tarotReadFull);
    }

    return Semantics(
      button: true,
      child: Material(
        color: AppColors.transparent,
        child: Ink(
          decoration: AppDecorations.heroCard,
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadii.xl),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                spacing: AppSpacing.md,
                children: [
                  if (daily == null)
                    const TarotCardBack(width: 96, height: 156, glow: true)
                  else
                    TarotCardFace(
                      card: daily.card,
                      reversed: daily.reversed,
                      width: 96,
                      height: 156,
                      glow: true,
                    ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: AppSpacing.xs,
                      children: [
                        Text(
                          overline.toUpperCase(),
                          style: AppTextStyles.overline.copyWith(
                            letterSpacing: 2,
                          ),
                        ),
                        Text(
                          title,
                          style: AppTextStyles.h3.copyWith(height: 1.2),
                        ),
                        Text(
                          body,
                          style: AppTextStyles.bodySmall.copyWith(height: 1.45),
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          link,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.gold,
                          ),
                        ),
                      ],
                    ),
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

class _FreeReadings extends StatelessWidget {
  const _FreeReadings({required this.readings});

  final TarotReadingsModel readings;

  @override
  Widget build(BuildContext context) {
    const slots = TarotReadingsModel.dailyFree + TarotReadingsModel.maxBonus;
    final text = readings.canRead
        ? context.tr(LocaleKeys.tarotFreeLeft).fill({
            'count': '${readings.left}',
          })
        : context.tr(LocaleKeys.tarotFreeNone);
    return Container(
      padding: const EdgeInsets.only(left: 14, right: 4),
      decoration: BoxDecoration(
        color: AppColors.surface1.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(AppRadii.md),
        border: Border.all(color: AppColors.lineSubtle),
      ),
      child: Row(
        spacing: 10,
        children: [
          ExcludeSemantics(
            child: Row(
              spacing: 4,
              children: [
                for (var i = 0; i < slots; i++)
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: i < readings.left
                          ? AppColors.gold
                          : AppColors.line,
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 13, color: AppColors.textBody),
            ),
          ),
          if (readings.canEarnBonus)
            TextButton.icon(
              style: TextButton.styleFrom(
                foregroundColor: AppColors.lavender,
                minimumSize: const Size(AppSizes.minTouch, AppSizes.minTouch),
                padding: const EdgeInsets.symmetric(horizontal: 10),
                textStyle: const TextStyle(fontSize: 12),
              ),
              // Placeholder until rewarded ads are integrated.
              onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(context.tr(LocaleKeys.tarotVideoSoon))),
              ),
              icon: const AppIcon(
                _videoIcon,
                size: 14,
                color: AppColors.lavender,
              ),
              label: Text(context.tr(LocaleKeys.tarotVideoBonus)),
            ),
        ],
      ),
    );
  }
}
