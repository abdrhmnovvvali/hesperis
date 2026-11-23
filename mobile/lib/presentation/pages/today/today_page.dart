import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/base/cubit/base_cubit.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_icons.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/constants/locale_keys.dart';
import '../../../core/extensions/context_extensions.dart';
import '../../../core/extensions/zodiac_l10n.dart';
import '../../../cubits/today/today/today_cubit.dart';
import '../../../cubits/today/today/today_message.dart';
import '../../../router/app_router.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/astro/moon_phase_icon.dart';
import '../../widgets/background/hesperis_scaffold.dart';
import '../../widgets/feedback/state_views.dart';
import '../../widgets/navigation/hesperis_tab_bar.dart';
import '../../widgets/progress/progress_ring.dart';
import '../../widgets/text/accent_title.dart';
import 'widgets/ritual_step_tile.dart';
import 'widgets/today_format.dart';
import 'widgets/today_hero_card.dart';

/// Root of the Today tab: greeting, sky pills, message of the day,
/// daily ritual and affirmation.
class TodayPage extends StatefulWidget {
  const TodayPage({super.key});

  @override
  State<TodayPage> createState() => _TodayPageState();
}

class _TodayPageState extends State<TodayPage> {
  late final AppLifecycleListener _lifecycle;
  GoRouter? _router;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _refresh);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final router = GoRouter.maybeOf(context);
    if (router != _router) {
      _router?.routerDelegate.removeListener(_onRouteChanged);
      _router = router?..routerDelegate.addListener(_onRouteChanged);
    }
  }

  @override
  void dispose() {
    _router?.routerDelegate.removeListener(_onRouteChanged);
    _lifecycle.dispose();
    super.dispose();
  }

  /// Progress changes on other screens (mood, card, 369, evening): reload
  /// whenever the Today root becomes the visible location again.
  void _onRouteChanged() {
    final path = _router?.routerDelegate.currentConfiguration.uri.path;
    if (path == AppRoutes.today) _refresh();
  }

  void _refresh() {
    if (mounted) context.read<TodayCubit>().load();
  }

  @override
  Widget build(BuildContext context) {
    return HesperisScaffold(
      // A non-null bottom turns off the bottom SafeArea so the list can
      // scroll under the floating tab bar (see _contentPadding).
      bottom: const SizedBox.shrink(),
      body: BlocBuilder<TodayCubit, BaseState<TodayData>>(
        builder: (context, state) => switch (state) {
          Success(:final data) => _TodayContent(data: data),
          Failure() ||
          NetworkFailure() => Center(child: ErrorView(onRetry: _refresh)),
          _ => const _TodaySkeleton(),
        },
      ),
    );
  }
}

/// The shell uses `extendBody`, so the tab bar floats over this page and
/// MediaQuery's bottom padding already includes its height. Content
/// scrolls under the translucent bar and ends just above it.
EdgeInsets _contentPadding(BuildContext context) => EdgeInsets.fromLTRB(
  AppSpacing.page,
  AppSpacing.xs,
  AppSpacing.page,
  max(context.bottomPadding, kTabBarHeight) + AppSpacing.md,
);

class _TodaySkeleton extends StatelessWidget {
  const _TodaySkeleton();

  @override
  Widget build(BuildContext context) => ListView(
    padding: _contentPadding(context),
    physics: const NeverScrollableScrollPhysics(),
    children: const [
      SkeletonCard(lines: 1),
      SizedBox(height: AppSpacing.md),
      SkeletonCard(lines: 4),
      SizedBox(height: AppSpacing.md),
      SkeletonCard(),
    ],
  );
}

class _TodayContent extends StatelessWidget {
  const _TodayContent({required this.data});

  final TodayData data;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: _contentPadding(context),
      children: [
        _Header(data: data),
        const SizedBox(height: 14),
        _SkyPills(data: data),
        const SizedBox(height: 14),
        TodayHeroCard(
          data: data,
          onTap: () => context.push(AppRoutes.cosmosHoroscope),
        ),
        const SizedBox(height: AppSpacing.lg),
        _Ritual(data: data),
        const SizedBox(height: 14),
        _AffirmationCard(index: data.affirmationIndex),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.data});

  final TodayData data;

  @override
  Widget build(BuildContext context) {
    final greeting = context.greeting(data.dayPart);
    final name = data.name.replaceAll('*', '');
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 2,
            children: [
              Text(context.todayDate(data.now), style: AppTextStyles.bodySmall),
              Semantics(
                header: true,
                child: AccentTitle(
                  name.isEmpty ? greeting : '$greeting, *$name*',
                  style: AppTextStyles.h1.copyWith(fontSize: 30, height: 1.1),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        _StreakPill(streak: data.streak),
      ],
    );
  }
}

class _StreakPill extends StatelessWidget {
  const _StreakPill({required this.streak});

  final int streak;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: context.tr(LocaleKeys.todayStreakSemantics).fill({'n': '$streak'}),
      excludeSemantics: true,
      child: Material(
        color: AppColors.surface3.withValues(alpha: 0.85),
        shape: const StadiumBorder(side: BorderSide(color: AppColors.line)),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: () => context.push(AppRoutes.todayAchievements),
          child: Container(
            height: AppSizes.minTouch,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 6,
              children: [
                const AppIcon(
                  AppIcons.flame,
                  size: 16,
                  color: AppColors.gold,
                  filled: true,
                ),
                Text(
                  '$streak',
                  style: AppTextStyles.titleSmall.copyWith(fontSize: 14),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SkyPills extends StatelessWidget {
  const _SkyPills({required this.data});

  final TodayData data;

  @override
  Widget build(BuildContext context) {
    final sign = data.sunSign;
    final day = data.personalDay;
    const pillText = TextStyle(fontSize: 12, color: AppColors.textBody);
    return Wrap(
      spacing: 6,
      children: [
        if (sign != null)
          _SkyPill(
            leading: Text(sign.glyph, style: AppTextStyles.glyph(14)),
            child: Text(sign.label(context), style: pillText),
          ),
        _SkyPill(
          onTap: () => context.push(AppRoutes.ritualMoonCalendar),
          leading: MoonPhaseIcon.fromValues(
            illumination: data.illumination,
            waxing: data.waxing,
            size: 13,
          ),
          child: Text(
            '${context.tr(TodayMessage.phaseNameKey(data.phase))} '
            '${data.illuminationPercent}%',
            style: pillText,
          ),
        ),
        if (day != null)
          _SkyPill(
            onTap: () => context.push(AppRoutes.cosmosNumerology),
            semanticLabel: context
                .tr(LocaleKeys.todayPersonalDaySemantics)
                .fill({'n': '$day'}),
            child: Text.rich(
              TextSpan(
                text: '${context.tr(LocaleKeys.todayPersonalDay)} ',
                children: [
                  TextSpan(
                    text: '$day',
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: AppColors.gold,
                    ),
                  ),
                ],
              ),
              style: pillText,
            ),
          ),
      ],
    );
  }
}

/// 30px info pill (InfoPill look) whose tap area is padded to 44px.
class _SkyPill extends StatelessWidget {
  const _SkyPill({
    required this.child,
    this.leading,
    this.onTap,
    this.semanticLabel,
  });

  final Widget child;
  final Widget? leading;
  final VoidCallback? onTap;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final pill = Container(
      height: 30,
      padding: const EdgeInsets.symmetric(horizontal: 11),
      decoration: ShapeDecoration(
        color: AppColors.surface3.withValues(alpha: 0.85),
        shape: const StadiumBorder(side: BorderSide(color: AppColors.line)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [?leading, child],
      ),
    );
    return Semantics(
      button: onTap != null,
      label: semanticLabel,
      excludeSemantics: semanticLabel != null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 7),
          child: pill,
        ),
      ),
    );
  }
}

class _Ritual extends StatelessWidget {
  const _Ritual({required this.data});

  final TodayData data;

  @override
  Widget build(BuildContext context) {
    final p = data.progress;
    final done = p.stepsDone;
    const total = 4;
    final remaining = total - done;
    final steps = [
      (
        LocaleKeys.todayStepMood,
        context.tr(LocaleKeys.todayStepMoodSub),
        p.moodDone,
        AppRoutes.todayMood,
      ),
      (
        LocaleKeys.todayStepCard,
        data.drawnCardName == null
            ? context.tr(LocaleKeys.todayStepCardSub)
            : context.tr(LocaleKeys.todayStepCardSubDone).fill({
                'card': data.drawnCardName!,
              }),
        p.cardDone,
        AppRoutes.tarotDaily,
      ),
      (
        LocaleKeys.todayStepIntention,
        context.tr(LocaleKeys.todayStepIntentionSub),
        p.intentionDone,
        AppRoutes.ritualManifest,
      ),
      (
        LocaleKeys.todayStepClose,
        context.tr(LocaleKeys.todayStepCloseSub),
        p.closed,
        AppRoutes.todayEvening,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          spacing: 14,
          children: [
            ProgressRing(
              progress: done / total,
              semanticLabel: context.tr(LocaleKeys.todayRitualRing).fill({
                'n': '$done',
              }),
              child: ExcludeSemantics(
                child: Text(
                  '$done/$total',
                  style: AppTextStyles.titleSmall.copyWith(fontSize: 13),
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      context.tr(LocaleKeys.todayRitualTitle),
                      style: AppTextStyles.title,
                    ),
                  ),
                  Text(
                    remaining == 0
                        ? context.tr(LocaleKeys.todayRitualComplete)
                        : context.tr(LocaleKeys.todayRitualRemaining).fill({
                            'n': '$remaining',
                          }),
                    style: AppTextStyles.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        for (final (title, sub, isDone, route) in steps)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xs),
            child: RitualStepTile(
              title: context.tr(title),
              subtitle: sub,
              done: isDone,
              onTap: () => context.push(route),
            ),
          ),
      ],
    );
  }
}

class _AffirmationCard extends StatelessWidget {
  const _AffirmationCard({required this.index});

  final int index;

  @override
  Widget build(BuildContext context) {
    final text = context.tr('today_affirmation_${index + 1}');
    return Semantics(
      button: true,
      child: Material(
        color: AppColors.surface1.withValues(alpha: 0.9),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.lineSubtle),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => context.push(AppRoutes.ritualAffirmations),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.sm,
              children: [
                ExcludeSemantics(
                  child: Text(
                    '“',
                    style: AppTextStyles.display.copyWith(
                      fontSize: 36,
                      height: 1,
                      color: AppColors.gold,
                    ),
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 2,
                    children: [
                      Text(
                        context
                            .tr(LocaleKeys.todayAffirmationTitle)
                            .toUpperCase(),
                        style: AppTextStyles.overline.copyWith(
                          letterSpacing: 2,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      Text(
                        text,
                        style: AppTextStyles.quote.copyWith(
                          fontSize: 18,
                          height: 1.25,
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
    );
  }
}
