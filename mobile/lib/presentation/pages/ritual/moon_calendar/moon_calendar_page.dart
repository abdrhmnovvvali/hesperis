import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/astro/moon_calculator.dart';
import '../../../../core/astro/zodiac.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_icons.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/constants/locale_keys.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../cubits/ritual/moon_calendar/moon_calendar_cubit.dart';
import '../../../../data/data_sources/local/ritual/moon_cycle.dart';
import '../../../../data/models/astro/astro_event_model.dart';
import '../../../widgets/astro/moon_phase_icon.dart';
import '../../../widgets/background/hesperis_scaffold.dart';
import '../../../widgets/buttons/circle_icon_button.dart';
import '../../../widgets/navigation/hesperis_app_bar.dart';
import '../widgets/ritual_card.dart';
import '../widgets/ritual_l10n.dart';

class MoonCalendarPage extends StatelessWidget {
  const MoonCalendarPage({super.key});

  @override
  Widget build(BuildContext context) {
    return HesperisScaffold(
      appBar: HesperisAppBar(title: context.tr(LocaleKeys.ritualCalendarTitle)),
      body: BlocBuilder<MoonCalendarCubit, MoonCalendarState>(
        builder: (context, state) {
          final cubit = context.read<MoonCalendarCubit>();
          return ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              AppSpacing.xxs,
              AppSpacing.page,
              AppSpacing.xl,
            ),
            children: [
              Row(
                children: [
                  CircleIconButton(
                    icon: AppIcons.back,
                    semanticLabel: context.tr(LocaleKeys.ritualPrevMonth),
                    onPressed: cubit.previousMonth,
                  ),
                  Expanded(
                    child: Semantics(
                      header: true,
                      liveRegion: true,
                      child: Text(
                        RitualFormat.monthYear(context, state.month),
                        textAlign: TextAlign.center,
                        style: AppTextStyles.h2,
                      ),
                    ),
                  ),
                  CircleIconButton(
                    icon: AppIcons.chevron,
                    semanticLabel: context.tr(LocaleKeys.ritualNextMonth),
                    onPressed: cubit.nextMonth,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _MonthGrid(state: state, onSelect: cubit.select),
              const SizedBox(height: 14),
              _DayDetail(
                day: state.selected,
                event: state.eventOn(state.selected),
                exact: state.exact,
                extras: state.extrasOn(state.selected),
                moonSign: state.moonSignOn(state.selected),
              ),
              const SizedBox(height: 14),
              _Legend(events: state.events, extras: state.extras),
            ],
          );
        },
      ),
    );
  }
}

class _MonthGrid extends StatelessWidget {
  const _MonthGrid({required this.state, required this.onSelect});

  final MoonCalendarState state;
  final ValueChanged<DateTime> onSelect;

  @override
  Widget build(BuildContext context) {
    final weekdays = context.tr(LocaleKeys.ritualWeekdays).split(',');
    final first = state.month;
    final leading = first.weekday - 1; // Monday first
    final daysInMonth = DateTime(first.year, first.month + 1, 0).day;
    final cells = leading + daysInMonth;
    final rows = (cells / 7).ceil();
    return RitualCard(
      padding: const EdgeInsets.all(AppSpacing.sm),
      child: Column(
        spacing: 6,
        children: [
          ExcludeSemantics(
            child: Row(
              children: [
                for (final w in weekdays)
                  Expanded(
                    child: Text(
                      w,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textTertiary,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          for (var r = 0; r < rows; r++)
            Row(
              children: [
                for (var c = 0; c < 7; c++)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(2),
                      child: _cell(
                        context,
                        r * 7 + c - leading + 1,
                        daysInMonth,
                      ),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _cell(BuildContext context, int day, int daysInMonth) {
    if (day < 1 || day > daysInMonth) return const SizedBox(height: 46);
    final date = DateTime(state.month.year, state.month.month, day);
    return _DayCell(
      date: date,
      selected: date == state.selected,
      today: date == state.today,
      event: state.eventOn(date),
      marked: state.extrasOn(date).isNotEmpty,
      onTap: () => onSelect(date),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.date,
    required this.selected,
    required this.today,
    required this.event,
    required this.onTap,
    this.marked = false,
  });

  final DateTime date;
  final bool selected;
  final bool today;
  final MoonEvent? event;

  /// An eclipse or retrograde station falls on this day.
  final bool marked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final noon = DateTime(date.year, date.month, date.day, 12);
    final phase = switch (event?.type) {
      MoonEventType.newMoon => MoonPhase.newMoon,
      MoonEventType.fullMoon => MoonPhase.fullMoon,
      null => MoonCalculator.phase(noon.toUtc()),
    };
    final isFull = event?.isFull ?? false;
    final moon = MoonPhaseIcon(
      date: event?.utc ?? noon,
      size: isFull && !selected ? 18 : 14,
      glow: isFull && !selected,
      shadowColor: selected ? AppColors.surface3 : AppColors.line,
    );
    return Semantics(
      button: true,
      selected: selected,
      label:
          '${RitualFormat.dayMonth(context, date)}, ${phase.label(context)}'
          '${today ? ', ${context.tr(LocaleKeys.ritualToday)}' : ''}',
      excludeSemantics: true,
      child: Material(
        color: selected ? AppColors.gold : AppColors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.sm),
          side: today && !selected
              ? const BorderSide(color: AppColors.gold)
              : BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            height: 46,
            child: Stack(
              children: [
                if (marked)
                  Positioned(
                    top: 4,
                    right: 4,
                    child: Container(
                      width: 4,
                      height: 4,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: selected ? AppColors.bgBase : AppColors.warning,
                      ),
                    ),
                  ),
                Positioned.fill(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    spacing: 3,
                    children: [
                      Text(
                        '${date.day}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: selected || today
                              ? FontWeight.w600
                              : FontWeight.w400,
                          color: selected
                              ? AppColors.bgBase
                              : today
                              ? AppColors.gold
                              : AppColors.textBody,
                        ),
                      ),
                      SizedBox(
                        height: 18,
                        child: Center(
                          child: selected
                              ? DecoratedBox(
                                  decoration: const BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: AppColors.bgBase,
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.all(1.5),
                                    child: moon,
                                  ),
                                )
                              : event?.type == MoonEventType.newMoon
                              ? DecoratedBox(
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: AppColors.lavender,
                                    ),
                                  ),
                                  child: moon,
                                )
                              : moon,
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

class _DayDetail extends StatelessWidget {
  const _DayDetail({
    required this.day,
    required this.event,
    required this.exact,
    required this.extras,
    this.moonSign,
  });

  final DateTime day;

  /// Server Moon sign for [day]; null → on-device estimate.
  final ZodiacSign? moonSign;

  /// New / Full Moon on [day], if any.
  final MoonEvent? event;

  /// [event] time is exact (server calendar).
  final bool exact;

  /// Eclipses / retrograde stations on [day].
  final List<AstroEventModel> extras;

  @override
  Widget build(BuildContext context) {
    final noon = DateTime(day.year, day.month, day.day, 12).toUtc();
    final e = event;
    final phase = e == null
        ? MoonCalculator.phase(noon)
        : e.isFull
        ? MoonPhase.fullMoon
        : MoonPhase.newMoon;
    final pct = (MoonCalculator.illumination(noon) * 100).round();
    final sign = moonSign ?? MoonCalculator.sign(noon);
    Widget chip(String text) => Container(
      height: 26,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.surface3,
        borderRadius: BorderRadius.circular(13),
      ),
      child: Text(
        text,
        style: const TextStyle(fontSize: 12, color: AppColors.lavender),
      ),
    );
    return Semantics(
      liveRegion: true,
      container: true,
      child: RitualCard(
        hero: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 10,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Expanded(
                  child: Text(
                    phase.label(context),
                    style: AppTextStyles.h3.copyWith(fontSize: 24),
                  ),
                ),
                Text(
                  RitualFormat.dayMonth(context, day),
                  style: AppTextStyles.caption.copyWith(
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                chip(
                  context.tr(LocaleKeys.ritualIllumination).fill({
                    'pct': '$pct',
                  }),
                ),
                chip(
                  context.tr(LocaleKeys.ritualMoonIn).fill({
                    'sign': sign.inSign(context),
                  }),
                ),
                if (e != null && exact)
                  chip(
                    context.tr(LocaleKeys.ritualExactTime).fill({
                      'time': RitualFormat.time(e.utc),
                    }),
                  ),
                for (final x in extras)
                  chip('${x.label(context)} · ${RitualFormat.time(x.at)}'),
              ],
            ),
            Text(
              phase.meaning(context),
              style: AppTextStyles.body.copyWith(fontSize: 14, height: 1.5),
            ),
          ],
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.events, required this.extras});

  final List<MoonEvent> events;
  final List<AstroEventModel> extras;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: AppSpacing.md,
      runSpacing: AppSpacing.xs,
      children: [
        for (final e in events)
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 6,
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: e.isFull ? AppColors.gold : AppColors.bgBase,
                  border: e.isFull
                      ? null
                      : Border.all(color: AppColors.lavender),
                  boxShadow: e.isFull
                      ? const [BoxShadow(color: AppColors.gold, blurRadius: 6)]
                      : null,
                ),
              ),
              Text(
                '${context.tr(e.isFull ? LocaleKeys.ritualPhaseFullMoon : LocaleKeys.ritualPhaseNewMoon)}'
                ' · ${RitualFormat.dayMonthShort(context, e.utc)}',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        for (final x in extras)
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 6,
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.warning,
                ),
              ),
              Text(
                '${x.label(context)}'
                ' · ${RitualFormat.dayMonthShort(context, x.at)}',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
      ],
    );
  }
}
