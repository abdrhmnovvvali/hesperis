import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_decorations.dart';
import '../../../../core/constants/app_durations.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/constants/locale_keys.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../cubits/tarot/spread/spread_draw_cubit.dart';
import '../../../../router/app_router.dart';
import '../../../widgets/background/hesperis_scaffold.dart';
import '../../../widgets/background/star_background.dart';
import '../../../widgets/buttons/hesperis_button.dart';
import '../../../widgets/navigation/hesperis_app_bar.dart';
import '../widgets/card_fan.dart';
import '../widgets/tarot_card_art.dart';
import '../widgets/tarot_input.dart';
import 'spread_labels.dart';

/// Pick 3 face-down cards, then reveal the reading.
class SpreadDrawPage extends StatefulWidget {
  const SpreadDrawPage({super.key});

  @override
  State<SpreadDrawPage> createState() => _SpreadDrawPageState();
}

class _SpreadDrawPageState extends State<SpreadDrawPage> {
  late final _question = TextEditingController(
    text: context.read<SpreadDrawCubit>().state.question,
  );

  @override
  void dispose() {
    _question.dispose();
    super.dispose();
  }

  Future<void> _draw() async {
    FocusScope.of(context).unfocus();
    final cubit = context.read<SpreadDrawCubit>();
    final result = await cubit.draw();
    if (!mounted) return;
    switch (result) {
      case SpreadDrawn(:final reading):
        await context.push(AppRoutes.tarotSpreadResult, extra: reading);
        cubit.reset();
      case SpreadNeedsPremium():
        await context.push(AppRoutes.premium);
      case SpreadDrawFailed():
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.tr(LocaleKeys.tarotDrawFailed))),
        );
      case null:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<SpreadDrawCubit>().state;
    final cubit = context.read<SpreadDrawCubit>();
    final type = state.type;

    return HesperisScaffold(
      glow: StarGlow.bottom,
      density: 60,
      appBar: HesperisAppBar(
        title: context.tr(SpreadLabels.title(type)),
        eyebrow: context.tr(LocaleKeys.tarotSpreadEyebrow).fill({
          'count': '${type.size}',
        }),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.page,
                4,
                AppSpacing.page,
                AppSpacing.md,
              ),
              children: [
                _QuestionField(
                  controller: _question,
                  onChanged: cubit.setQuestion,
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  spacing: AppSpacing.sm,
                  children: [
                    for (var i = 0; i < type.size; i++)
                      Expanded(
                        child: _Slot(
                          index: i,
                          label: context.tr(
                            SpreadLabels.position(type.positions[i]),
                          ),
                          filled: i < state.picked.length,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    state.ready
                        ? context.tr(LocaleKeys.tarotPickReady)
                        : context.tr(LocaleKeys.tarotPickHint).fill({
                            'count': '${state.remaining}',
                          }),
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.textBody,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                CardFan(
                  count: SpreadDrawCubit.fanSize,
                  picked: state.picked,
                  onToggle: cubit.toggle,
                  groupLabel: context.tr(LocaleKeys.tarotDeckLabel),
                  cardLabel: (i) => context.tr(LocaleKeys.tarotDeckCard).fill({
                    'n': '${i + 1}',
                  }),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              0,
              AppSpacing.page,
              28,
            ),
            child: HesperisButton(
              label: context.tr(LocaleKeys.tarotShowReading),
              loading: state.drawing,
              onPressed: state.ready ? _draw : null,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuestionField extends StatelessWidget {
  const _QuestionField({required this.controller, required this.onChanged});

  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.xs,
      children: [
        Text.rich(
          TextSpan(
            text: context.tr(LocaleKeys.tarotQuestionLabel),
            children: [
              TextSpan(
                text: ' (${context.tr(LocaleKeys.optional)})',
                style: const TextStyle(color: AppColors.textTertiary),
              ),
            ],
          ),
          style: AppTextStyles.label,
        ),
        TextField(
          controller: controller,
          onChanged: onChanged,
          textInputAction: TextInputAction.done,
          maxLength: 160,
          style: AppTextStyles.body.copyWith(color: AppColors.textPrimary),
          decoration: tarotInputDecoration(
            hint: context.tr(LocaleKeys.tarotQuestionHint),
          ),
        ),
      ],
    );
  }
}

class _Slot extends StatelessWidget {
  const _Slot({required this.index, required this.label, required this.filled});

  final int index;
  final String label;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return Column(
      spacing: AppSpacing.xs,
      children: [
        AnimatedContainer(
          duration: AppDurations.ms300,
          width: 72,
          height: 112,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            gradient: filled ? AppGradients.tarotCard : null,
            color: filled ? null : AppColors.surface1.withValues(alpha: 0.6),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: filled ? AppColors.gold : AppColors.lineStrong,
            ),
            boxShadow: filled
                ? [
                    BoxShadow(
                      color: AppColors.gold.withValues(alpha: 0.2),
                      blurRadius: 20,
                    ),
                  ]
                : null,
          ),
          child: filled
              ? SvgPicture.string(
                  TarotCardArt.moonEmblem(rings: false),
                  width: 34,
                  height: 34,
                  excludeFromSemantics: true,
                )
              : Text(
                  '${index + 1}',
                  style: AppTextStyles.h3.copyWith(color: AppColors.lineStrong),
                ),
        ),
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
