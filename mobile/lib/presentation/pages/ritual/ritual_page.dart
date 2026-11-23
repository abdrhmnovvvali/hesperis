import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/base/cubit/base_cubit.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/constants/locale_keys.dart';
import '../../../core/extensions/context_extensions.dart';
import '../../../cubits/ritual/ritual_home/ritual_home_cubit.dart';
import '../../../data/data_sources/local/ritual/moon_cycle.dart';
import '../../../data/models/local/ritual/manifest_state_model.dart';
import '../../../router/app_router.dart';
import '../../widgets/astro/moon_phase_icon.dart';
import '../../widgets/background/hesperis_scaffold.dart';
import '../../widgets/feedback/state_views.dart';
import '../../widgets/navigation/hesperis_tab_bar.dart';
import 'widgets/ritual_card.dart';
import 'widgets/ritual_l10n.dart';

/// Ritual tab root: moon hero, cycle path, 369 summary, tools.
class RitualPage extends StatelessWidget {
  const RitualPage({super.key});

  @override
  Widget build(BuildContext context) {
    return HesperisScaffold(
      density: 60,
      // Disable the bottom SafeArea; the list pads for the tab bar itself.
      bottom: const SizedBox.shrink(),
      body: BlocBuilder<RitualHomeCubit, BaseState<RitualHomeData>>(
        builder: (context, state) {
          final bottom =
              max(context.bottomPadding, kTabBarHeight) + AppSpacing.md;
          final padding = EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.xs,
            AppSpacing.page,
            bottom,
          );
          return switch (state) {
            Success(:final data) => RefreshIndicator(
              color: AppColors.gold,
              backgroundColor: AppColors.surface2,
              onRefresh: () =>
                  context.read<RitualHomeCubit>().load(silent: true),
              child: ListView(
                padding: padding,
                children: [_Content(data: data)],
              ),
            ),
            Failure() || NetworkFailure() => ListView(
              padding: padding,
              children: [
                ErrorView(
                  onRetry: () => context.read<RitualHomeCubit>().load(),
                ),
              ],
            ),
            _ => ListView(
              padding: padding,
              children: const [
                SkeletonCard(lines: 2),
                SizedBox(height: 14),
                SkeletonCard(),
                SizedBox(height: 14),
                SkeletonCard(),
              ],
            ),
          };
        },
      ),
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({required this.data});

  final RitualHomeData data;

  Future<void> _open(BuildContext context, String location) async {
    final cubit = context.read<RitualHomeCubit>();
    await context.push(location);
    if (!cubit.isClosed) await cubit.load(silent: true);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        _MoonHero(
          data: data,
          onTap: () => _open(context, AppRoutes.ritualMoonCalendar),
        ),
        _CyclePath(data: data, open: (loc) => _open(context, loc)),
        _ManifestCard(
          data: data,
          onTap: () => _open(context, '${AppRoutes.ritualManifest}?method=369'),
        ),
        _ToolGrid(data: data, open: (loc) => _open(context, loc)),
      ],
    );
  }
}

class _MoonHero extends StatelessWidget {
  const _MoonHero({required this.data, required this.onTap});

  final RitualHomeData data;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final phase = data.phase.label(context);
    return RitualCard(
      hero: true,
      radius: AppRadii.xl,
      onTap: onTap,
      semanticLabel: context.tr(LocaleKeys.ritualMoonHeroLabel).fill({
        'phase': phase,
        'pct': '${(data.illumination * 100).round()}',
      }),
      child: Row(
        children: [
          MoonPhaseIcon(
            date: data.now,
            size: 96,
            glow: true,
            realistic: true,
            shadowColor: AppColors.surface1,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 4,
              children: [
                Text(
                  '$phase · ${data.sign.inSign(context)}'.toUpperCase(),
                  style: AppTextStyles.overline.copyWith(letterSpacing: 2),
                ),
                Text(
                  RitualFormat.countdown(
                    context,
                    toFull: data.waxing,
                    days: data.daysToNextEvent,
                  ),
                  style: AppTextStyles.h3.copyWith(fontSize: 25, height: 1.1),
                ),
                Text(
                  data.phase.hint(context),
                  style: AppTextStyles.bodySmall.copyWith(height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PathStep {
  const _PathStep({
    required this.when,
    required this.title,
    required this.status,
    required this.statusColor,
    required this.location,
    required this.moonLit,
    this.current = false,
    this.past = false,
  });

  final String when;
  final String title;
  final String status;
  final Color statusColor;
  final String location;
  final bool moonLit;
  final bool current;
  final bool past;
}

class _CyclePath extends StatelessWidget {
  const _CyclePath({required this.data, required this.open});

  final RitualHomeData data;
  final ValueChanged<String> open;

  List<_PathStep> _steps(BuildContext context) {
    String when(DateTime d, String phaseKey) =>
        '${RitualFormat.dayMonthShort(context, d)} · ${context.tr(phaseKey)}';
    const manifest369 = '${AppRoutes.ritualManifest}?method=369';
    final active =
        data.manifest369 != null && !data.manifest369!.runComplete(data.now);
    if (data.waxing) {
      return [
        _PathStep(
          when: when(data.previousNewMoon, LocaleKeys.ritualPhaseNewMoon),
          title: context.tr(LocaleKeys.ritualStepIntend),
          status: context.tr(
            data.intentionSet
                ? LocaleKeys.ritualStatusDone
                : LocaleKeys.ritualStatusMissed,
          ),
          statusColor: data.intentionSet
              ? AppColors.success
              : AppColors.textTertiary,
          location: manifest369,
          moonLit: false,
          past: true,
        ),
        _PathStep(
          when: context.tr(LocaleKeys.ritualPathNow),
          title: context.tr(LocaleKeys.ritualStepAmplify),
          status: context.tr(
            active
                ? LocaleKeys.ritualStatus369Active
                : LocaleKeys.ritualStatus369Start,
          ),
          statusColor: AppColors.gold,
          location: manifest369,
          moonLit: true,
          current: true,
        ),
        _PathStep(
          when: when(data.nextFullMoon, LocaleKeys.ritualPhaseFullMoon),
          title: context.tr(LocaleKeys.ritualStepRelease),
          status: RitualFormat.inDays(
            context,
            MoonCycle.daysBetween(data.now, data.nextFullMoon),
          ),
          statusColor: AppColors.textSecondary,
          location: AppRoutes.ritualFullMoon,
          moonLit: true,
        ),
      ];
    }
    return [
      _PathStep(
        when: when(data.previousFullMoon, LocaleKeys.ritualPhaseFullMoon),
        title: context.tr(LocaleKeys.ritualStepRelease),
        status: context.tr(
          data.released
              ? LocaleKeys.ritualStatusDone
              : LocaleKeys.ritualStatusMissed,
        ),
        statusColor: data.released ? AppColors.success : AppColors.textTertiary,
        location: AppRoutes.ritualFullMoon,
        moonLit: true,
        past: true,
      ),
      _PathStep(
        when: context.tr(LocaleKeys.ritualPathNow),
        title: context.tr(LocaleKeys.ritualStepRest),
        status: context.tr(LocaleKeys.ritualStatusRest),
        statusColor: AppColors.gold,
        location: AppRoutes.ritualMoonCalendar,
        moonLit: false,
        current: true,
      ),
      _PathStep(
        when: when(data.nextNewMoon, LocaleKeys.ritualPhaseNewMoon),
        title: context.tr(LocaleKeys.ritualStepIntend),
        status: RitualFormat.inDays(
          context,
          MoonCycle.daysBetween(data.now, data.nextNewMoon),
        ),
        statusColor: AppColors.textSecondary,
        location: manifest369,
        moonLit: false,
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final steps = _steps(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 10,
      children: [
        Semantics(
          header: true,
          child: Text(
            context.tr(LocaleKeys.ritualPathTitle),
            style: AppTextStyles.title,
          ),
        ),
        Stack(
          children: [
            Positioned(
              left: 0,
              right: 0,
              top: 15,
              child: FractionallySizedBox(
                widthFactor: 0.68,
                child: Container(
                  height: 1,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        AppColors.lavender,
                        AppColors.gold,
                        AppColors.line,
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.xs,
              children: [
                for (final s in steps)
                  Expanded(
                    child: _PathStepView(
                      step: s,
                      onTap: () => open(s.location),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}

class _PathStepView extends StatelessWidget {
  const _PathStepView({required this.step, required this.onTap});

  final _PathStep step;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final border = step.current
        ? Border.all(color: AppColors.gold, width: 1.5)
        : Border.all(color: step.past ? AppColors.lavender : AppColors.line);
    return Semantics(
      button: true,
      label: '${step.when}, ${step.title}, ${step.status}',
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadii.sm),
        onTap: onTap,
        child: Opacity(
          opacity: !step.current && !step.past ? 0.85 : 1,
          child: Column(
            spacing: 6,
            children: [
              Container(
                width: 30,
                height: 30,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.bgBase,
                  border: border,
                  boxShadow: step.current
                      ? [
                          BoxShadow(
                            color: AppColors.gold.withValues(alpha: 0.5),
                            blurRadius: 14,
                          ),
                        ]
                      : null,
                ),
                child: Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: step.moonLit ? AppColors.gold : AppColors.surface1,
                    border: Border.all(color: AppColors.gold),
                  ),
                ),
              ),
              Text(
                step.when,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textTertiary,
                ),
              ),
              Text(
                step.title,
                textAlign: TextAlign.center,
                style: AppTextStyles.titleSmall.copyWith(fontSize: 14),
              ),
              Text(
                step.status,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11, color: step.statusColor),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ManifestCard extends StatelessWidget {
  const _ManifestCard({required this.data, required this.onTap});

  final RitualHomeData data;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const method = ManifestMethod.m369;
    final state = data.manifest369;
    final methodTitle = context.tr(LocaleKeys.ritualMethodTitle).fill({
      'method': method.id,
    });
    final header = state == null
        ? methodTitle
        : '$methodTitle · ${RitualFormat.dayN(context, min(state.dayNumber(data.now), method.days))}';
    final session = state?.currentSession(data.now);
    final String action;
    if (state == null) {
      action = context.tr(LocaleKeys.ritualCardStart);
    } else if (state.runComplete(data.now)) {
      action = context.tr(LocaleKeys.ritualCardRunDone);
    } else if (session == null) {
      action = context.tr(LocaleKeys.ritualCardDayDone);
    } else {
      action = context.tr(LocaleKeys.ritualSessionCta).fill({
        'session': RitualFormat.sessionTitle(context, method, session),
      });
    }
    return RitualCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 10,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(child: Text(header, style: AppTextStyles.titleSmall)),
              const SizedBox(width: AppSpacing.xs),
              Text(
                action,
                style: const TextStyle(fontSize: 12, color: AppColors.gold),
              ),
            ],
          ),
          if (state == null)
            Text(
              context.tr(LocaleKeys.ritualCard369Empty),
              style: AppTextStyles.bodySmall,
            )
          else ...[
            Text(
              state.intention,
              style: AppTextStyles.quote.copyWith(
                fontSize: 19,
                height: 1.3,
                color: AppColors.textBody,
              ),
            ),
            _SessionBars(state: state, day: data.now),
          ],
        ],
      ),
    );
  }
}

class _SessionBars extends StatelessWidget {
  const _SessionBars({required this.state, required this.day});

  final ManifestStateModel state;
  final DateTime day;

  @override
  Widget build(BuildContext context) {
    final counts = state.countsFor(day);
    final targets = state.method.sessions;
    return Row(
      spacing: 6,
      children: [
        for (var i = 0; i < targets.length; i++)
          Expanded(
            flex: targets[i],
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 4,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: LinearProgressIndicator(
                    value: counts[i] / targets[i],
                    minHeight: 5,
                    color: AppColors.gold,
                    backgroundColor: AppColors.line,
                  ),
                ),
                Text(
                  '${RitualFormat.sessionName(context, state.method, i)} '
                  '${counts[i]}/${targets[i]}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _ToolGrid extends StatelessWidget {
  const _ToolGrid({required this.data, required this.open});

  final RitualHomeData data;
  final ValueChanged<String> open;

  @override
  Widget build(BuildContext context) {
    final fullMoonDate = data.ritualFullMoon;
    final tiles = [
      _ToolTile(
        mark: '“',
        title: context.tr(LocaleKeys.ritualToolAffirmations),
        subtitle: context.tr(LocaleKeys.ritualToolAffirmationsSub),
        onTap: () => open(AppRoutes.ritualAffirmations),
      ),
      _ToolTile(
        mark: '▦',
        glyph: true,
        title: context.tr(LocaleKeys.ritualToolVision),
        subtitle: data.visionItems == 0
            ? context.tr(LocaleKeys.ritualToolVisionEmpty)
            : context.tr(LocaleKeys.ritualToolVisionSub).fill({
                'n': '${data.visionItems}',
              }),
        onTap: () => open(AppRoutes.ritualVisionBoard),
      ),
      _ToolTile(
        mark: '555',
        title: context.tr(LocaleKeys.ritualTool555),
        subtitle: context.tr(LocaleKeys.ritualTool555Sub),
        onTap: () => open('${AppRoutes.ritualManifest}?method=555'),
      ),
      _ToolTile(
        mark: '○',
        glyph: true,
        title: context.tr(LocaleKeys.ritualToolFullMoon),
        subtitle: RitualFormat.dayMonth(context, fullMoonDate),
        onTap: () => open(AppRoutes.ritualFullMoon),
      ),
    ];
    return Column(
      spacing: 10,
      children: [
        for (var r = 0; r < tiles.length; r += 2)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 10,
              children: [
                Expanded(child: tiles[r]),
                Expanded(child: tiles[r + 1]),
              ],
            ),
          ),
      ],
    );
  }
}

class _ToolTile extends StatelessWidget {
  const _ToolTile({
    required this.mark,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.glyph = false,
  });

  final String mark;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool glyph;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '$title, $subtitle',
      excludeSemantics: true,
      child: RitualCard(
        onTap: onTap,
        radius: 18,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
        child: Row(
          spacing: 10,
          children: [
            Container(
              width: 38,
              height: 38,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.surface3,
                borderRadius: BorderRadius.circular(AppRadii.sm),
              ),
              child: Text(
                mark,
                style: glyph
                    ? AppTextStyles.glyph(17)
                    : AppTextStyles.h3.copyWith(
                        fontSize: 17,
                        color: AppColors.gold,
                        height: 1,
                      ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                spacing: 1,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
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
