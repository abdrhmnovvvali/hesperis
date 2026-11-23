import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/locale_keys.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../cubits/me/overview/me_overview_cubit.dart';
import '../../../widgets/astro/moon_phase_icon.dart';
import 'me_formatters.dart';

/// "Əhvalın və Ay": 7 bars (energy / mood), a moon per day, an insight.
class MoodMoonCard extends StatelessWidget {
  const MoodMoonCard({required this.week, required this.insight, super.key});

  final List<MoodDay> week;
  final MoodInsight insight;

  static const _chartHeight = 70.0;

  String _insightText(BuildContext context) {
    final days = '${insight.days}';
    return switch (insight.kind) {
      MoodInsightKind.empty => context.tr(LocaleKeys.meInsightEmpty),
      MoodInsightKind.risingWaxing =>
        context.tr(LocaleKeys.meInsightRisingWaxing).fill({'days': days}),
      MoodInsightKind.risingWaning =>
        context.tr(LocaleKeys.meInsightRisingWaning).fill({'days': days}),
      MoodInsightKind.falling => context.tr(LocaleKeys.meInsightFalling).fill({
        'days': days,
      }),
      MoodInsightKind.steady => context.tr(LocaleKeys.meInsightSteady).fill({
        'avg': '${insight.average}',
      }),
    };
  }

  @override
  Widget build(BuildContext context) {
    final summary = [
      for (final d in week)
        '${MeFormat.weekday(context, d.date)} ${d.score ?? '—'}',
    ].join(', ');
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xEB120F24),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.lineSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(
                child: Text(
                  context.tr(LocaleKeys.meMoodTitle),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              Text(
                context.tr(LocaleKeys.meMoodLast7),
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textTertiary,
                ),
              ),
            ],
          ),
          Semantics(
            label: '${context.tr(LocaleKeys.meMoodChartA11y)}: $summary',
            excludeSemantics: true,
            child: SizedBox(
              height: _chartHeight,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                spacing: 6,
                children: [
                  for (var i = 0; i < week.length; i++)
                    Expanded(
                      child: _Bar(
                        score: week[i].score,
                        today: i == week.length - 1,
                      ),
                    ),
                ],
              ),
            ),
          ),
          ExcludeSemantics(
            child: Row(
              spacing: 6,
              children: [
                for (final d in week)
                  Expanded(
                    child: Column(
                      spacing: 4,
                      children: [
                        MoonPhaseIcon(
                          date: DateTime(
                            d.date.year,
                            d.date.month,
                            d.date.day,
                            21,
                          ),
                          size: 10,
                        ),
                        Text(
                          MeFormat.weekday(context, d.date),
                          maxLines: 1,
                          style: const TextStyle(
                            fontSize: 10,
                            color: AppColors.textTertiary,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          Text(
            _insightText(context),
            style: const TextStyle(fontSize: 12, color: AppColors.lavender),
          ),
        ],
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.score, required this.today});

  final int? score;
  final bool today;

  @override
  Widget build(BuildContext context) {
    final s = score;
    if (s == null) {
      return Align(
        alignment: Alignment.bottomCenter,
        child: Container(
          width: 22,
          height: 4,
          decoration: BoxDecoration(
            color: AppColors.line,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
      );
    }
    return Align(
      alignment: Alignment.bottomCenter,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 22),
        height: MoodMoonCard._chartHeight * s.clamp(1, 10) / 10,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(6),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: today
                ? const [AppColors.goldSoft, AppColors.gold]
                : const [AppColors.violet, AppColors.violetDeep],
          ),
        ),
      ),
    );
  }
}
