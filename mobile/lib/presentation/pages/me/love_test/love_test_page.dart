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
import '../../../../cubits/me/love_test/love_test_cubit.dart';
import '../../../../data/data_sources/local/me/me_content.dart';
import '../../../../data/models/local/me/love_test_result_model.dart';
import '../../../widgets/background/hesperis_scaffold.dart';
import '../../../widgets/buttons/hesperis_button.dart';
import '../../../widgets/buttons/circle_icon_button.dart';
import '../../../widgets/navigation/hesperis_app_bar.dart';
import '../../../widgets/text/accent_title.dart';
import '../widgets/me_formatters.dart';

/// "Sevgi dilin": 12 questions → dominant love language.
class LoveTestPage extends StatelessWidget {
  const LoveTestPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<LoveTestCubit, LoveTestState>(
      builder: (context, state) => HesperisScaffold(
        appBar: HesperisAppBar(
          title: context.tr(LocaleKeys.meTestTitle),
          eyebrow: context.tr(LocaleKeys.meTestEyebrow),
          action: CircleIconButton(
            icon: AppIcons.close,
            semanticLabel: MaterialLocalizations.of(context).closeButtonTooltip,
            onPressed: () => context.pop(),
          ),
        ),
        body: !state.ready
            ? const SizedBox.shrink()
            : AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: state.result != null
                    ? _Result(
                        key: const ValueKey('result'),
                        result: state.result!,
                      )
                    : _Question(key: ValueKey(state.index), state: state),
              ),
      ),
    );
  }
}

class _Question extends StatelessWidget {
  const _Question({required this.state, super.key});

  final LoveTestState state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<LoveTestCubit>();
    final lang = Localizations.localeOf(context).languageCode;
    final q = loveQuestions[state.index];
    const letters = ['A', 'B', 'C', 'D'];
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(22, AppSpacing.xxs, 22, 20),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      context.tr(LocaleKeys.meTestProgress).fill({
                        'n': '${state.index + 1}',
                        'total': '${state.total}',
                      }),
                      style: AppTextStyles.caption.copyWith(
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ),
                  Text(
                    context.tr(LocaleKeys.meTestTimeLeft).fill({
                      'min': '${state.minutesLeft}',
                    }),
                    style: AppTextStyles.caption.copyWith(
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              ClipRRect(
                borderRadius: BorderRadius.circular(2),
                child: LinearProgressIndicator(
                  value: (state.index + 1) / state.total,
                  minHeight: 4,
                  backgroundColor: AppColors.line,
                  color: AppColors.gold,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Semantics(
                header: true,
                child: Text(
                  q.text.of(lang),
                  style: AppTextStyles.h1.copyWith(fontSize: 30, height: 1.2),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Semantics(
                container: true,
                label: context.tr(LocaleKeys.meTestAnswersA11y),
                child: Column(
                  spacing: 10,
                  children: [
                    for (var i = 0; i < q.options.length; i++)
                      _OptionCard(
                        letter: letters[i],
                        text: q.options[i].text.of(lang),
                        selected: state.selected == i,
                        onTap: () => cubit.pick(i),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 0, 22, AppSpacing.xl),
          child: Row(
            spacing: 10,
            children: [
              Opacity(
                opacity: state.isFirst ? 0.4 : 1,
                child: CircleIconButton(
                  icon: AppIcons.back,
                  size: AppSizes.buttonPrimary,
                  color: AppColors.textPrimary,
                  semanticLabel: context.tr(LocaleKeys.meTestPrev),
                  onPressed: state.isFirst ? null : cubit.back,
                ),
              ),
              Expanded(
                child: HesperisButton(
                  label: context.tr(
                    state.isLast
                        ? LocaleKeys.meTestFinish
                        : LocaleKeys.meTestNext,
                  ),
                  onPressed: state.canNext ? cubit.next : null,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _OptionCard extends StatelessWidget {
  const _OptionCard({
    required this.letter,
    required this.text,
    required this.selected,
    required this.onTap,
  });

  final String letter;
  final String text;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      button: true,
      label: '$letter. $text',
      excludeSemantics: true,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        decoration: BoxDecoration(
          color: selected ? AppColors.surface3 : const Color(0xEB120F24),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? AppColors.gold : AppColors.lineSubtle,
            width: selected ? 1.5 : 1,
          ),
          boxShadow: selected
              ? const [BoxShadow(color: Color(0x1FE6C98A), blurRadius: 20)]
              : null,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 64),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: 10,
                ),
                child: Row(
                  spacing: 14,
                  children: [
                    Container(
                      width: 30,
                      height: 30,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: selected ? AppColors.gold : null,
                        border: selected
                            ? null
                            : Border.all(color: AppColors.lineStrong),
                      ),
                      child: Text(
                        letter,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: selected
                              ? AppColors.bgBase
                              : AppColors.textSecondary,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        text,
                        style: const TextStyle(
                          fontSize: 15,
                          height: 1.4,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Result extends StatelessWidget {
  const _Result({required this.result, super.key});

  final LoveTestResultModel result;

  @override
  Widget build(BuildContext context) {
    final lang = Localizations.localeOf(context).languageCode;
    final dominant = result.dominant;
    final pct = result.percentages;
    final order = [...LoveLanguage.values]
      ..sort((a, b) => pct[b]!.compareTo(pct[a]!));
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(22, AppSpacing.xs, 22, 20),
            children: [
              Text(
                context.tr(LocaleKeys.meTestResultKicker).toUpperCase(),
                style: AppTextStyles.overline,
              ),
              const SizedBox(height: AppSpacing.xs),
              Semantics(
                header: true,
                child: AccentTitle(
                  '*${dominant.label(context)}*',
                  style: AppTextStyles.h1.copyWith(fontSize: 36, height: 1.1),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                loveDescriptions[dominant.name]!.of(lang),
                style: AppTextStyles.body,
              ),
              const SizedBox(height: AppSpacing.xl),
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: AppDecorations.card(),
                child: Column(
                  spacing: 14,
                  children: [
                    for (final l in order)
                      _PercentRow(
                        label: l.label(context),
                        percent: pct[l]!,
                        highlight: l == dominant,
                      ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                context.tr(LocaleKeys.disclaimer),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textTertiary,
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 0, 22, AppSpacing.xl),
          child: Column(
            spacing: 10,
            children: [
              HesperisButton(
                label: context.tr(LocaleKeys.meTestDone),
                onPressed: () => context.pop(true),
              ),
              HesperisButton.ghost(
                label: context.tr(LocaleKeys.meTestRetake),
                onPressed: context.read<LoveTestCubit>().retake,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PercentRow extends StatelessWidget {
  const _PercentRow({
    required this.label,
    required this.percent,
    required this.highlight,
  });

  final String label;
  final int percent;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$label $percent%',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 6,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: highlight ? FontWeight.w600 : FontWeight.w400,
                    color: highlight ? AppColors.gold : AppColors.textBody,
                  ),
                ),
              ),
              Text(
                '$percent%',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: highlight ? AppColors.gold : AppColors.textSecondary,
                ),
              ),
            ],
          ),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: percent / 100,
              minHeight: 6,
              backgroundColor: AppColors.line,
              color: highlight ? AppColors.gold : AppColors.violet,
            ),
          ),
        ],
      ),
    );
  }
}
