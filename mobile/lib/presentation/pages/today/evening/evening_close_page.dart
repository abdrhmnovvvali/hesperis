import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_decorations.dart';
import '../../../../core/constants/app_icons.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/constants/locale_keys.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../cubits/today/evening/evening_cubit.dart';
import '../../../../router/app_router.dart';
import '../../../widgets/background/hesperis_scaffold.dart';
import '../../../widgets/background/star_background.dart';
import '../../../widgets/buttons/hesperis_button.dart';
import '../../../widgets/navigation/hesperis_app_bar.dart';
import '../widgets/today_input.dart';

/// Evening close: intention recap, 3 gratitudes, question of the day.
class EveningClosePage extends StatefulWidget {
  const EveningClosePage({super.key});

  @override
  State<EveningClosePage> createState() => _EveningClosePageState();
}

class _EveningClosePageState extends State<EveningClosePage> {
  late final List<TextEditingController> _gratitude;
  late final TextEditingController _answer;

  @override
  void initState() {
    super.initState();
    final state = context.read<EveningCubit>().state;
    _gratitude = [
      for (final g in state.gratitude) TextEditingController(text: g),
    ];
    _answer = TextEditingController(text: state.answer);
  }

  @override
  void dispose() {
    for (final c in _gratitude) {
      c.dispose();
    }
    _answer.dispose();
    super.dispose();
  }

  String _question(BuildContext context, int index) =>
      context.tr('today_question_${index + 1}');

  Future<void> _close() async {
    final cubit = context.read<EveningCubit>();
    final streak = await cubit.closeDay(
      prompt: _question(context, cubit.state.questionIndex),
      gratitudeTitle: context.tr(LocaleKeys.todayJournalGratitudeTitle),
    );
    if (!mounted || streak == null) return;
    context.pushReplacement(
      Uri(
        path: AppRoutes.todayAchievements,
        queryParameters: {'celebrate': '1'},
      ).toString(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<EveningCubit>();
    final state = context.watch<EveningCubit>().state;
    return HesperisScaffold(
      glow: StarGlow.bottom,
      density: 70,
      appBar: HesperisAppBar(
        title: context.tr(LocaleKeys.todayEveningTitle),
        eyebrow: context.tr(LocaleKeys.todayEveningEyebrow),
      ),
      bottom: Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.page,
          AppSpacing.xs,
          AppSpacing.page,
          context.bottomPadding + AppSpacing.md,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: AppSpacing.xs,
          children: [
            HesperisButton(
              label: context.tr(LocaleKeys.todayEveningTitle),
              icon: AppIcons.ritual,
              loading: state.saving,
              onPressed: state.canClose ? _close : null,
            ),
            Text(
              state.canClose
                  ? (state.projectedStreak > 0
                        ? context.tr(LocaleKeys.todayEveningStreak).fill({
                            'n': '${state.projectedStreak}',
                          })
                        : '')
                  : context.tr(LocaleKeys.todayEveningNeedGratitude),
              textAlign: TextAlign.center,
              style: AppTextStyles.caption.copyWith(
                fontWeight: FontWeight.w400,
                color: AppColors.textTertiary,
              ),
            ),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.page,
          AppSpacing.xs,
          AppSpacing.page,
          AppSpacing.md,
        ),
        children: [
          _IntentionCard(state: state, onKept: cubit.setKept),
          const SizedBox(height: AppSpacing.md),
          Semantics(
            header: true,
            child: Text(
              context.tr(LocaleKeys.todayGratitudeTitle),
              style: AppTextStyles.h3.copyWith(fontSize: 24, height: 1.2),
            ),
          ),
          const SizedBox(height: 10),
          for (var i = 0; i < _gratitude.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                spacing: AppSpacing.sm,
                children: [
                  ExcludeSemantics(
                    child: Container(
                      width: 30,
                      height: 30,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.gold),
                      ),
                      child: Text(
                        '${i + 1}',
                        style: AppTextStyles.h3.copyWith(
                          fontSize: 17,
                          height: 1,
                          color: AppColors.gold,
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: TodayInput(
                      controller: _gratitude[i],
                      semanticLabel: context
                          .tr(LocaleKeys.todayGratitudeItem)
                          .fill({'n': '${i + 1}'}),
                      hint: context.tr(LocaleKeys.todayGratitudeHint),
                      fill: AppColors.surface2.withValues(alpha: 0.95),
                      textInputAction: TextInputAction.next,
                      onChanged: (v) => cubit.setGratitude(i, v),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: AppSpacing.xs),
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: AppDecorations.heroCard.copyWith(
              borderRadius: BorderRadius.circular(AppRadii.lg),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 10,
              children: [
                Text(
                  context.tr(LocaleKeys.todayQuestionTitle).toUpperCase(),
                  style: AppTextStyles.overline.copyWith(letterSpacing: 2),
                ),
                Text(
                  _question(context, state.questionIndex),
                  style: AppTextStyles.h3.copyWith(fontSize: 20, height: 1.25),
                ),
                TodayInput(
                  controller: _answer,
                  semanticLabel: _question(context, state.questionIndex),
                  hint: context.tr(LocaleKeys.todayAnswerHint),
                  fill: AppColors.bgBase.withValues(alpha: 0.6),
                  maxLines: 4,
                  onChanged: cubit.setAnswer,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _IntentionCard extends StatelessWidget {
  const _IntentionCard({required this.state, required this.onKept});

  final EveningState state;
  final ValueChanged<IntentionKept> onKept;

  @override
  Widget build(BuildContext context) {
    final intention = state.intention;
    final at = state.intentionAt;
    final hasIntention = intention != null && intention.isNotEmpty;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface1.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(AppRadii.lg),
        border: Border.all(color: AppColors.lineSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.sm,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  context.tr(LocaleKeys.todayEveningIntention).toUpperCase(),
                  style: AppTextStyles.overline.copyWith(
                    letterSpacing: 2,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              if (at != null)
                Text(
                  '${at.hour.toString().padLeft(2, '0')}:'
                  '${at.minute.toString().padLeft(2, '0')}',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textTertiary,
                  ),
                ),
            ],
          ),
          Text(
            hasIntention
                ? '“$intention”'
                : context.tr(LocaleKeys.todayEveningNoIntention),
            style: hasIntention
                ? AppTextStyles.quote.copyWith(fontSize: 19, height: 1.3)
                : AppTextStyles.bodySmall,
          ),
          if (hasIntention)
            Semantics(
              label: context.tr(LocaleKeys.todayKeptQuestion),
              container: true,
              child: Row(
                spacing: 6,
                children: [
                  for (final k in IntentionKept.values)
                    Expanded(
                      child: _KeptOption(
                        label: context.tr('today_kept_${k.name}'),
                        selected: state.kept == k,
                        onTap: () => onKept(k),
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

class _KeptOption extends StatelessWidget {
  const _KeptOption({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    inMutuallyExclusiveGroup: true,
    checked: selected,
    button: true,
    label: label,
    excludeSemantics: true,
    child: Material(
      color: selected ? AppColors.surface3 : AppColors.transparent,
      shape: StadiumBorder(
        side: BorderSide(color: selected ? AppColors.gold : AppColors.line),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: SizedBox(
          height: AppSizes.minTouch,
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                color: selected ? AppColors.gold : AppColors.lavender,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
