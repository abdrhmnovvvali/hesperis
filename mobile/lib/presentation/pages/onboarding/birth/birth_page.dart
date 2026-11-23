import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/astro/zodiac.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_icons.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/constants/locale_keys.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/extensions/zodiac_l10n.dart';
import '../../../../cubits/onboarding/onboarding_cubit.dart';
import '../../../../router/app_router.dart';
import '../../../widgets/app_icon.dart';
import '../../../widgets/background/hesperis_scaffold.dart';
import '../../../widgets/buttons/hesperis_button.dart';
import '../../../widgets/inputs/hesperis_text_field.dart';
import '../../../widgets/inputs/place_search_sheet.dart';
import '../../../widgets/text/accent_title.dart';
import '../widgets/onboarding_header.dart';

class BirthPage extends StatefulWidget {
  const BirthPage({super.key});

  @override
  State<BirthPage> createState() => _BirthPageState();
}

class _BirthPageState extends State<BirthPage> {
  late final _name = TextEditingController(
    text: context.read<OnboardingCubit>().state.name,
  );
  late final _place = TextEditingController(
    text: context.read<OnboardingCubit>().state.birthPlace,
  );
  late final _time = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _place.dispose();
    _time.dispose();
    super.dispose();
  }

  Future<void> _pickTime(OnboardingCubit cubit) async {
    var picked = DateTime(
      2000,
      1,
      1,
      cubit.state.birthHour,
      cubit.state.birthMinute,
    );
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface1,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.xxl)),
      ),
      builder: (_) => SizedBox(
        height: 260,
        child: _DarkPicker(
          child: CupertinoDatePicker(
            mode: CupertinoDatePickerMode.time,
            use24hFormat: true,
            initialDateTime: picked,
            onDateTimeChanged: (v) => picked = v,
          ),
        ),
      ),
    );
    cubit.setBirthTime(picked.hour, picked.minute);
  }

  Future<void> _pickPlace(OnboardingCubit cubit) async {
    final pick = await showPlaceSearchSheet(
      context,
      initial: cubit.state.birthPlace,
    );
    if (pick == null || !mounted) return;
    _place.text = pick.name;
    cubit.setBirthPlace(
      pick.name,
      latitude: pick.place?.latitude,
      longitude: pick.place?.longitude,
      timezone: pick.place?.timezone,
    );
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<OnboardingCubit>();
    return HesperisScaffold(
      density: 40,
      body: BlocBuilder<OnboardingCubit, OnboardingState>(
        builder: (context, state) {
          _time.text =
              '${state.birthHour.toString().padLeft(2, '0')}:${state.birthMinute.toString().padLeft(2, '0')}';
          final sun = ZodiacSign.fromDate(state.birthDate);
          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
                  children: [
                    const OnboardingHeader(step: 1),
                    const SizedBox(height: AppSpacing.lg),
                    AccentTitle(
                      context.tr(LocaleKeys.birthTitle),
                      style: AppTextStyles.h1.copyWith(
                        fontSize: 34,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      context.tr(LocaleKeys.birthSubtitle),
                      style: AppTextStyles.bodySmall.copyWith(fontSize: 14),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    HesperisTextField(
                      label: context.tr(LocaleKeys.birthNameLabel),
                      hint: context.tr(LocaleKeys.birthNameHint),
                      controller: _name,
                      onChanged: cubit.setName,
                      textInputAction: TextInputAction.next,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            context.tr(LocaleKeys.birthDateLabel),
                            style: AppTextStyles.label,
                          ),
                        ),
                        _SunPill(
                          sign: sun,
                          label:
                              '${context.tr(LocaleKeys.birthSun)}: ${sun.label(context)}',
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Container(
                      height: 150,
                      decoration: BoxDecoration(
                        color: const Color(0xE616122B),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppColors.line),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: _DarkPicker(
                        child: CupertinoDatePicker(
                          mode: CupertinoDatePickerMode.date,
                          dateOrder: DatePickerDateOrder.dmy,
                          initialDateTime: state.birthDate,
                          minimumDate: DateTime(1920),
                          maximumDate: DateTime.now(),
                          onDateTimeChanged: cubit.setBirthDate,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Opacity(
                            opacity: state.timeUnknown ? 0.4 : 1,
                            child: HesperisTextField(
                              label: context.tr(LocaleKeys.birthTimeLabel),
                              controller: _time,
                              leadingIcon: AppIcons.clock,
                              readOnly: true,
                              onTap: state.timeUnknown
                                  ? null
                                  : () => _pickTime(cubit),
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: HesperisTextField(
                            label: context.tr(LocaleKeys.birthPlaceLabel),
                            hint: context.tr(LocaleKeys.birthPlaceHint),
                            controller: _place,
                            leadingIcon: AppIcons.pin,
                            readOnly: true,
                            onTap: () => _pickPlace(cubit),
                          ),
                        ),
                      ],
                    ),
                    CheckboxListTile(
                      value: state.timeUnknown,
                      onChanged: (v) => cubit.setTimeUnknown(v ?? false),
                      controlAffinity: ListTileControlAffinity.leading,
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      activeColor: AppColors.gold,
                      checkColor: AppColors.bgBase,
                      side: const BorderSide(
                        color: AppColors.lineStrong,
                        width: 1.5,
                      ),
                      title: Text(
                        context.tr(LocaleKeys.birthTimeUnknown),
                        style: AppTextStyles.label,
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const AppIcon(
                          AppIcons.lock,
                          size: 14,
                          color: AppColors.textTertiary,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            context.tr(LocaleKeys.privacyNote),
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textTertiary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    HesperisButton(
                      label: context.tr(LocaleKeys.continueLabel),
                      onPressed: state.canContinueBirth
                          ? () => context.push(AppRoutes.onboardingInterests)
                          : null,
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SunPill extends StatelessWidget {
  const _SunPill({required this.sign, required this.label});

  final ZodiacSign sign;
  final String label;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: const Duration(milliseconds: 300),
    child: Container(
      key: ValueKey(sign),
      height: 26,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: AppColors.surface3,
        borderRadius: BorderRadius.circular(13),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(sign.glyph, style: AppTextStyles.glyph(13)),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(fontSize: 12, color: AppColors.gold),
          ),
        ],
      ),
    ),
  );
}

/// Applies the dark Hesperis look to Cupertino pickers.
class _DarkPicker extends StatelessWidget {
  const _DarkPicker({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => CupertinoTheme(
    data: const CupertinoThemeData(
      brightness: Brightness.dark,
      textTheme: CupertinoTextThemeData(
        dateTimePickerTextStyle: TextStyle(
          fontSize: 19,
          color: AppColors.textPrimary,
        ),
      ),
    ),
    child: child,
  );
}
