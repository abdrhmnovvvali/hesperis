import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/constants/locale_keys.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../cubits/today/mood/mood_cubit.dart';
import '../../../widgets/buttons/hesperis_button.dart';
import '../../../widgets/inputs/select_chip.dart';
import '../widgets/mood_moon.dart';
import '../widgets/today_input.dart';

/// Morning mood check-in, shown as a bottom sheet over the dimmed Today
/// screen (route `/today/mood`, see `today_routes.dart`).
class MoodCheckinPage extends StatefulWidget {
  const MoodCheckinPage({super.key});

  @override
  State<MoodCheckinPage> createState() => _MoodCheckinPageState();
}

class _MoodCheckinPageState extends State<MoodCheckinPage> {
  late final TextEditingController _note;

  @override
  void initState() {
    super.initState();
    _note = TextEditingController(text: context.read<MoodCubit>().state.note);
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final cubit = context.read<MoodCubit>();
    await cubit.save();
    if (mounted && cubit.state.saved) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final maxHeight = min(
      690.0,
      media.size.height - media.padding.top - AppSpacing.md,
    );
    return Align(
      alignment: Alignment.bottomCenter,
      child: Padding(
        padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
        child: GestureDetector(
          onVerticalDragEnd: (d) {
            if ((d.primaryVelocity ?? 0) > 400) context.pop();
          },
          child: Semantics(
            scopesRoute: true,
            namesRoute: true,
            explicitChildNodes: true,
            label: context.tr(LocaleKeys.todayMoodDialog),
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: maxHeight),
              child: Material(
                color: AppColors.surface1,
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
                  side: BorderSide(color: AppColors.line),
                ),
                clipBehavior: Clip.antiAlias,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    22,
                    AppSpacing.sm,
                    22,
                    max(AppSpacing.xxl, media.viewPadding.bottom),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: AppColors.line,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Flexible(
                        child: SingleChildScrollView(child: _Form(note: _note)),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      BlocBuilder<MoodCubit, MoodState>(
                        buildWhen: (a, b) =>
                            a.canSave != b.canSave || a.saving != b.saving,
                        builder: (context, state) => HesperisButton(
                          label: context.tr(LocaleKeys.todayMoodSave),
                          loading: state.saving,
                          onPressed: state.canSave ? _save : null,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Form extends StatelessWidget {
  const _Form({required this.note});

  final TextEditingController note;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<MoodCubit>();
    final state = context.watch<MoodCubit>().state;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.lg,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 6,
          children: [
            Text(
              context.tr(LocaleKeys.todayMoodEyebrow).toUpperCase(),
              style: AppTextStyles.overline,
            ),
            Semantics(
              header: true,
              child: Text(
                context.tr(LocaleKeys.todayMoodTitle),
                style: AppTextStyles.h1.copyWith(fontSize: 30, height: 1.1),
              ),
            ),
          ],
        ),
        Semantics(
          label: context.tr(LocaleKeys.todayMoodGroup),
          container: true,
          child: Row(
            spacing: 6,
            children: [
              for (var i = 0; i < moodCount; i++)
                Expanded(
                  child: _MoodOrb(
                    mood: i,
                    selected: state.mood == i,
                    onTap: () => cubit.pickMood(i),
                  ),
                ),
            ],
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    context.tr(LocaleKeys.todayEnergyLabel),
                    style: AppTextStyles.label,
                  ),
                ),
                Text(
                  '${state.energy}/10',
                  style: AppTextStyles.label.copyWith(
                    color: AppColors.gold,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                activeTrackColor: AppColors.gold,
                inactiveTrackColor: AppColors.line,
                thumbColor: AppColors.gold,
                overlayColor: AppColors.gold.withValues(alpha: 0.15),
                trackHeight: 4,
                activeTickMarkColor: AppColors.transparent,
                inactiveTickMarkColor: AppColors.transparent,
                showValueIndicator: ShowValueIndicator.never,
              ),
              child: Slider(
                value: state.energy.toDouble(),
                min: 1,
                max: 10,
                divisions: 9,
                semanticFormatterCallback: (v) => '${v.round()}/10',
                label: context.tr(LocaleKeys.todayEnergyLabel),
                onChanged: (v) => cubit.setEnergy(v.round()),
              ),
            ),
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 10,
          children: [
            Text(
              context.tr(LocaleKeys.todayFeelingsLabel),
              style: AppTextStyles.label,
            ),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                for (final id in moodTagIds)
                  SelectChip(
                    label: context.tr('today_tag_$id'),
                    selected: state.tags.contains(id),
                    onTap: () => cubit.toggleTag(id),
                  ),
              ],
            ),
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.xs,
          children: [
            Text.rich(
              TextSpan(
                text: '${context.tr(LocaleKeys.todayNoteLabel)} ',
                children: [
                  TextSpan(
                    text: '(${context.tr(LocaleKeys.optional)})',
                    style: const TextStyle(color: AppColors.textTertiary),
                  ),
                ],
              ),
              style: AppTextStyles.label,
            ),
            TodayInput(
              controller: note,
              hint: context.tr(LocaleKeys.todayNoteHint),
              semanticLabel: context.tr(LocaleKeys.todayNoteLabel),
              onChanged: cubit.setNote,
              radius: AppRadii.md,
              height: 50,
            ),
          ],
        ),
      ],
    );
  }
}

class _MoodOrb extends StatelessWidget {
  const _MoodOrb({
    required this.mood,
    required this.selected,
    required this.onTap,
  });

  final int mood;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final label = context.tr('today_mood_$mood');
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      button: true,
      label: label,
      excludeSemantics: true,
      child: InkResponse(
        onTap: onTap,
        radius: 34,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            spacing: AppSpacing.xs,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                width: 56,
                height: 56,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected ? AppColors.surface3 : AppColors.surface2,
                  border: Border.all(
                    color: selected ? AppColors.gold : AppColors.line,
                    width: selected ? 1.5 : 1,
                  ),
                  boxShadow: selected
                      ? [
                          BoxShadow(
                            color: AppColors.gold.withValues(alpha: 0.3),
                            blurRadius: 20,
                          ),
                        ]
                      : null,
                ),
                child: MoodMoon(mood: mood),
              ),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.caption.copyWith(
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                  color: selected ? AppColors.gold : AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
