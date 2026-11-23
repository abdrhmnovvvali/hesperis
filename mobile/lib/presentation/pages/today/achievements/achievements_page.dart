import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/base/cubit/base_cubit.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_icons.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/constants/locale_keys.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../cubits/today/achievements/achievements_cubit.dart';
import '../../../widgets/app_icon.dart';
import '../../../widgets/background/hesperis_scaffold.dart';
import '../../../widgets/feedback/state_views.dart';
import '../../../widgets/navigation/hesperis_app_bar.dart';
import '../widgets/dashed_circle.dart';
import '../widgets/today_format.dart';
import '../widgets/today_icons.dart';

/// Streak flame, this week's dots, streak freezes and badges.
class AchievementsPage extends StatelessWidget {
  const AchievementsPage({super.key, this.celebrate = false});

  /// Opened right after closing the day.
  final bool celebrate;

  @override
  Widget build(BuildContext context) {
    return HesperisScaffold(
      density: 60,
      appBar: HesperisAppBar(
        title: context.tr(LocaleKeys.todayAchievementsTitle),
      ),
      body: BlocBuilder<AchievementsCubit, BaseState<AchievementsData>>(
        builder: (context, state) => switch (state) {
          Success(:final data) => _Content(data: data, celebrate: celebrate),
          Failure() || NetworkFailure() => Center(
            child: ErrorView(
              onRetry: () => context.read<AchievementsCubit>().load(),
            ),
          ),
          _ => const Padding(
            padding: EdgeInsets.all(AppSpacing.page),
            child: SkeletonCard(lines: 4),
          ),
        },
      ),
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({required this.data, required this.celebrate});

  final AchievementsData data;
  final bool celebrate;

  @override
  Widget build(BuildContext context) {
    final s = data.stats;
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.xs,
        AppSpacing.page,
        AppSpacing.xl,
      ),
      children: [
        _StreakHero(
          current: s.currentStreak,
          longest: s.longestStreak,
          celebrate: celebrate,
        ),
        const SizedBox(height: 18),
        _WeekCard(week: data.week, freezesLeft: data.freezesLeft),
        const SizedBox(height: 18),
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  context.tr(LocaleKeys.todayBadges),
                  style: AppTextStyles.title,
                ),
              ),
            ),
            Text(
              '${data.earnedCount} / ${data.badges.length}',
              style: AppTextStyles.bodySmall,
            ),
          ],
        ),
        const SizedBox(height: 10),
        GridView.count(
          crossAxisCount: 3,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 0.78,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: [for (final b in data.badges) _BadgeTile(badge: b)],
        ),
      ],
    );
  }
}

class _StreakHero extends StatelessWidget {
  const _StreakHero({
    required this.current,
    required this.longest,
    required this.celebrate,
  });

  final int current;
  final int longest;
  final bool celebrate;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Column(
        spacing: 6,
        children: [
          if (celebrate)
            Text(
              context.tr(LocaleKeys.todayCelebrate),
              style: AppTextStyles.overline,
              textAlign: TextAlign.center,
            ),
          Container(
            width: 110,
            height: 110,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  AppColors.gold.withValues(alpha: 0.28),
                  AppColors.gold.withValues(alpha: 0),
                ],
                stops: const [0, 0.7],
              ),
            ),
            child: const SizedBox.square(
              dimension: 64,
              child: Stack(
                children: [
                  AppIcon(
                    AppIcons.flame,
                    size: 64,
                    color: AppColors.gold,
                    filled: true,
                  ),
                  AppIcon(
                    TodayIcons.flameCore,
                    size: 64,
                    color: AppColors.goldLight,
                    filled: true,
                  ),
                ],
              ),
            ),
          ),
          Semantics(
            header: true,
            child: Text(
              context.tr(LocaleKeys.todayStreakDays).fill({'n': '$current'}),
              style: AppTextStyles.display.copyWith(fontSize: 48, height: 1),
            ),
          ),
          Text(
            context.tr(LocaleKeys.todayLongestStreak).fill({'n': '$longest'}),
            style: AppTextStyles.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _WeekCard extends StatelessWidget {
  const _WeekCard({required this.week, required this.freezesLeft});

  final List<WeekDayStatus> week;
  final int freezesLeft;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface1.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(AppRadii.lg),
        border: Border.all(color: AppColors.lineSubtle),
      ),
      child: Column(
        spacing: 10,
        children: [
          Row(
            children: [
              for (var i = 0; i < week.length; i++)
                Expanded(
                  child: _DayDot(
                    label: context.weekdayShort(i + 1),
                    fullLabel: context.tr('today_weekday_${i + 1}'),
                    status: week[i],
                  ),
                ),
            ],
          ),
          Container(
            padding: const EdgeInsets.only(top: 10),
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: AppColors.surface3)),
            ),
            child: Row(
              spacing: AppSpacing.xs,
              children: [
                const AppIcon(
                  TodayIcons.snowflake,
                  size: 18,
                  color: AppColors.lavender,
                ),
                Expanded(
                  child: Text(
                    context.tr(LocaleKeys.todayFreeze),
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textBody,
                    ),
                  ),
                ),
                Text(
                  context.tr(LocaleKeys.todayFreezeLeft).fill({
                    'n': '$freezesLeft',
                  }),
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.lavender,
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

class _DayDot extends StatelessWidget {
  const _DayDot({
    required this.label,
    required this.fullLabel,
    required this.status,
  });

  final String label;
  final String fullLabel;
  final WeekDayStatus status;

  @override
  Widget build(BuildContext context) {
    const size = 32.0;
    final Widget dot = switch (status) {
      WeekDayStatus.done => Container(
        width: size,
        height: size,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.gold,
        ),
        child: const Center(
          child: AppIcon(
            AppIcons.check,
            size: 12,
            color: AppColors.bgBase,
            strokeWidth: 3.4,
          ),
        ),
      ),
      WeekDayStatus.today => const DashedCircle(
        size: size,
        color: AppColors.gold,
      ),
      WeekDayStatus.missed || WeekDayStatus.upcoming => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.line),
        ),
      ),
    };
    final semantic = switch (status) {
      WeekDayStatus.done => LocaleKeys.todayWeekDone,
      WeekDayStatus.today => LocaleKeys.todayWeekToday,
      _ => LocaleKeys.todayWeekMissed,
    };
    return Semantics(
      label: context.tr(semantic).fill({'day': fullLabel}),
      excludeSemantics: true,
      child: Column(
        spacing: 6,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 11, color: AppColors.textTertiary),
          ),
          dot,
        ],
      ),
    );
  }
}

class _BadgeTile extends StatelessWidget {
  const _BadgeTile({required this.badge});

  final AchievementBadge badge;

  static const _icons = {
    'first_step': TodayIcons.footprint,
    'moon_cycle': AppIcons.ritual,
    'streak_7': AppIcons.flame,
    'cards_22': TodayIcons.cards,
    'intention_21': TodayIcons.chart369,
    'gratitude_7': AppIcons.heart,
    'mood_14': TodayIcons.sun,
    'full_day': AppIcons.today,
    'evening_10': TodayIcons.moonStar,
    'journal_10': TodayIcons.book,
    'streak_30': AppIcons.sparkle,
    'streak_100': AppIcons.sparkle,
  };

  @override
  Widget build(BuildContext context) {
    final earned = badge.earned;
    final name = context.tr('today_badge_${badge.id}');
    final sub = earned
        ? context.tr(LocaleKeys.todayBadgeEarned)
        : '${badge.shown} / ${badge.target}';
    final tile = Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      decoration: BoxDecoration(
        color: earned
            ? AppColors.surface2.withValues(alpha: 0.95)
            : AppColors.surface1.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(18),
        border: earned ? Border.all(color: AppColors.line) : null,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: 6,
        children: [
          Container(
            width: 52,
            height: 52,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: earned ? null : AppColors.surface3,
              gradient: earned
                  ? const RadialGradient(
                      center: Alignment(-0.3, -0.4),
                      colors: [
                        AppColors.goldLight,
                        AppColors.gold,
                        AppColors.goldDeep,
                      ],
                      stops: [0, 0.55, 1],
                    )
                  : null,
              boxShadow: earned
                  ? [
                      BoxShadow(
                        color: AppColors.gold.withValues(alpha: 0.3),
                        blurRadius: 18,
                      ),
                    ]
                  : null,
            ),
            child: AppIcon(
              _icons[badge.id] ?? AppIcons.sparkle,
              size: 26,
              strokeWidth: 1.6,
              color: earned ? AppColors.bgBase : AppColors.textTertiary,
            ),
          ),
          Text(
            name,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.caption.copyWith(
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
              height: 1.25,
            ),
          ),
          Text(
            sub,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 11, color: AppColors.textTertiary),
          ),
        ],
      ),
    );
    return Semantics(
      label: '$name, $sub',
      excludeSemantics: true,
      child: earned
          ? tile
          : Opacity(
              opacity: 0.75,
              child: CustomPaint(
                foregroundPainter: _DashedRRectPainter(),
                child: tile,
              ),
            ),
    );
  }
}

/// Dashed border for locked badges.
class _DashedRRectPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(
      (Offset.zero & size).deflate(0.5),
      const Radius.circular(18),
    );
    final paint = Paint()
      ..color = AppColors.line
      ..style = PaintingStyle.stroke;
    for (final metric in (Path()..addRRect(rrect)).computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += 8) {
        canvas.drawPath(metric.extractPath(d, d + 4), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedRRectPainter old) => false;
}
