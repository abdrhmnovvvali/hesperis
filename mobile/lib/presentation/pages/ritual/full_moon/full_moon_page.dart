import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/astro/moon_calculator.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_icons.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/constants/locale_keys.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../cubits/ritual/full_moon/full_moon_cubit.dart';
import '../../../../data/data_sources/local/ritual/moon_cycle.dart';
import '../../../widgets/astro/moon_phase_icon.dart';
import '../../../widgets/background/hesperis_scaffold.dart';
import '../../../widgets/background/star_background.dart';
import '../../../widgets/buttons/hesperis_button.dart';
import '../../../widgets/buttons/circle_icon_button.dart';
import '../../../widgets/navigation/hesperis_app_bar.dart';
import '../../../widgets/progress/step_indicator.dart';
import '../widgets/ritual_dialogs.dart';
import '../widgets/ritual_l10n.dart';
import '../widgets/ritual_palette.dart';
import 'breathing_moon.dart';

/// Guided 4-step Full Moon release ritual.
class FullMoonPage extends StatefulWidget {
  const FullMoonPage({super.key});

  @override
  State<FullMoonPage> createState() => _FullMoonPageState();
}

class _FullMoonPageState extends State<FullMoonPage> {
  final _release = TextEditingController();
  late final DateTime _fullMoon = MoonCycle.ritualFullMoon(DateTime.now());
  late final DateTime _intentionDate = MoonCycle.previousNewMoon(_fullMoon);
  late final DateTime _nextNewMoon = MoonCycle.nextNewMoon(_fullMoon);

  static const _names = [
    LocaleKeys.ritualFmBreath,
    LocaleKeys.ritualFmGratitude,
    LocaleKeys.ritualFmRelease,
    LocaleKeys.ritualFmComplete,
  ];
  static const _titles = [
    LocaleKeys.ritualFmTitle1,
    LocaleKeys.ritualFmTitle2,
    LocaleKeys.ritualFmTitle3,
    LocaleKeys.ritualFmTitle4,
  ];
  static const _bodies = [
    LocaleKeys.ritualFmBody1,
    LocaleKeys.ritualFmBody2,
    LocaleKeys.ritualFmBody3,
    LocaleKeys.ritualFmBody4,
  ];
  static const _ctas = [
    LocaleKeys.ritualFmCta1,
    LocaleKeys.ritualFmCta2,
    LocaleKeys.ritualFmCta3,
    LocaleKeys.ritualFmCta4,
  ];

  @override
  void dispose() {
    _release.dispose();
    super.dispose();
  }

  Future<void> _next(FullMoonState state) async {
    final cubit = context.read<FullMoonCubit>();
    if (state.step == FullMoonState.steps - 1) {
      context.pop();
      return;
    }
    final wasSaved = state.saved;
    await cubit.next(
      releaseText: _release.text,
      journalTitle: context.tr(LocaleKeys.ritualFmJournalTitle),
      prompt: context.tr(LocaleKeys.ritualFmTitle3),
    );
    if (!mounted) return;
    FocusScope.of(context).unfocus();
    if (!wasSaved && cubit.state.saved) {
      showRitualSnack(context, context.tr(LocaleKeys.ritualFmSaved));
    }
  }

  void _back(FullMoonState state) {
    if (state.step == 0) {
      context.pop();
    } else {
      context.read<FullMoonCubit>().back();
    }
  }

  @override
  Widget build(BuildContext context) {
    final sign = MoonCalculator.sign(_fullMoon);
    return BlocBuilder<FullMoonCubit, FullMoonState>(
      builder: (context, state) {
        final i = state.step;
        final body = context.tr(_bodies[i]).fill({
          'date': RitualFormat.dayMonth(
            context,
            i == 1 ? _intentionDate : _nextNewMoon,
          ),
        });
        return HesperisScaffold(
          glow: StarGlow.center,
          density: 80,
          appBar: HesperisAppBar(
            title: context.tr(LocaleKeys.ritualToolFullMoon),
            eyebrow:
                '${RitualFormat.dayMonth(context, _fullMoon)} · '
                '${sign.inSign(context)}',
            onBack: () => _back(state),
            action: CircleIconButton(
              icon: AppIcons.close,
              semanticLabel: context.tr(LocaleKeys.ritualClose),
              onPressed: () => context.pop(),
            ),
          ),
          body: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl,
                AppSpacing.xxs,
                AppSpacing.xl,
                28,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight - 32,
                ),
                child: IntrinsicHeight(
                  child: Column(
                    children: [
                      StepIndicator(total: FullMoonState.steps, current: i + 1),
                      const SizedBox(height: 18),
                      BreathingMoon(
                        intensity: i / (FullMoonState.steps - 1),
                        breathing: i == 0,
                        inLabel: context.tr(LocaleKeys.ritualBreathIn),
                        holdLabel: context.tr(LocaleKeys.ritualBreathHold),
                        outLabel: context.tr(LocaleKeys.ritualBreathOut),
                        moon: const MoonPhaseIcon.fromValues(
                          illumination: 1,
                          waxing: true,
                          size: 150,
                          realistic: true,
                        ),
                        semanticLabel: context.tr(
                          LocaleKeys.ritualPhaseFullMoon,
                        ),
                      ),
                      const SizedBox(height: 18),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 300),
                        child: Column(
                          key: ValueKey(i),
                          spacing: AppSpacing.xs,
                          children: [
                            Text(
                              context.tr(LocaleKeys.ritualFmStep).fill({
                                'n': '${i + 1}',
                                'name': context.tr(_names[i]),
                              }).toUpperCase(),
                              textAlign: TextAlign.center,
                              style: AppTextStyles.overline,
                            ),
                            Semantics(
                              header: true,
                              child: Text(
                                context.tr(_titles[i]),
                                textAlign: TextAlign.center,
                                style: AppTextStyles.h1.copyWith(
                                  fontSize: 30,
                                  height: 1.15,
                                ),
                              ),
                            ),
                            Text(
                              body,
                              textAlign: TextAlign.center,
                              style: AppTextStyles.bodySmall.copyWith(
                                fontSize: 15,
                                height: 1.55,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (i == FullMoonState.releaseStep) ...[
                        const SizedBox(height: 18),
                        _ReleaseField(controller: _release),
                      ],
                      const Spacer(),
                      const SizedBox(height: AppSpacing.lg),
                      Row(
                        spacing: 10,
                        children: [
                          CircleIconButton(
                            icon: AppIcons.back,
                            size: 56,
                            color: AppColors.textPrimary,
                            semanticLabel: context.tr(LocaleKeys.ritualFmPrev),
                            onPressed: () => _back(state),
                          ),
                          Expanded(
                            child: HesperisButton(
                              label: context.tr(_ctas[i]),
                              onPressed: () => _next(state),
                            ),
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
      },
    );
  }
}

class _ReleaseField extends StatelessWidget {
  const _ReleaseField({required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    final style = AppTextStyles.h3.copyWith(fontSize: 18, height: 1.35);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.xs,
      children: [
        Text(
          context.tr(LocaleKeys.ritualFmReleaseLabel),
          style: AppTextStyles.label,
        ),
        TextField(
          controller: controller,
          minLines: 3,
          maxLines: 5,
          textCapitalization: TextCapitalization.sentences,
          style: style,
          decoration: InputDecoration(
            hintText: context.tr(LocaleKeys.ritualFmReleaseHint),
            hintStyle: style.copyWith(color: AppColors.textTertiary),
            filled: true,
            fillColor: RitualPalette.input,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 12,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppRadii.md),
              borderSide: const BorderSide(color: AppColors.line),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppRadii.md),
              borderSide: const BorderSide(color: AppColors.gold, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }
}
