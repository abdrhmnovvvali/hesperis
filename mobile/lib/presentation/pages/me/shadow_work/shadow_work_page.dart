import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_icons.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/constants/locale_keys.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../cubits/me/shadow_work/shadow_progress.dart';
import '../../../../cubits/me/shadow_work/shadow_work_cubit.dart';
import '../../../../data/data_sources/local/me/me_content.dart';
import '../../../widgets/app_icon.dart';
import '../../../widgets/background/hesperis_scaffold.dart';
import '../../../widgets/background/star_background.dart';
import '../../../widgets/navigation/hesperis_app_bar.dart';
import '../widgets/me_dialogs.dart';
import '../widgets/me_icons.dart';

/// Guided shadow work: 8 topics × 3 prompts, answers saved to the journal.
class ShadowWorkPage extends StatefulWidget {
  const ShadowWorkPage({super.key});

  @override
  State<ShadowWorkPage> createState() => _ShadowWorkPageState();
}

class _ShadowWorkPageState extends State<ShadowWorkPage> {
  final _answer = TextEditingController();

  @override
  void dispose() {
    _answer.dispose();
    super.dispose();
  }

  void _syncAnswer(ShadowWorkState state) {
    if (_answer.text != state.answer) _answer.text = state.answer;
  }

  Future<void> _later() async {
    await context.read<ShadowWorkCubit>().saveDraft();
    if (mounted) context.pop();
  }

  Future<void> _save(String prompt) async {
    final ok = await context.read<ShadowWorkCubit>().save(prompt);
    if (!ok || !mounted) return;
    showMeSnack(context, context.tr(LocaleKeys.meShadowSaved));
    context.pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final lang = Localizations.localeOf(context).languageCode;
    return BlocConsumer<ShadowWorkCubit, ShadowWorkState>(
      listenWhen: (a, b) => a.answer != b.answer || a.ready != b.ready,
      listener: (_, state) => _syncAnswer(state),
      builder: (context, state) {
        final topic = state.current;
        final prompt = topic.prompts[state.prompt];
        return HesperisScaffold(
          background: AppColors.bgDeep,
          glow: StarGlow.bottom,
          density: 30,
          appBar: HesperisAppBar(
            title: context.tr(LocaleKeys.meShadowTitle),
            eyebrow: context.tr(LocaleKeys.meShadowTopicEyebrow).fill({
              'n': '${state.topic + 1}',
              'total': '${shadowTopics.length}',
            }),
          ),
          body: !state.ready
              ? const SizedBox.shrink()
              : Column(
                  children: [
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.page,
                          AppSpacing.xxs,
                          AppSpacing.page,
                          AppSpacing.md,
                        ),
                        children: [
                          _TopicPills(state: state, lang: lang),
                          const SizedBox(height: AppSpacing.md),
                          _PromptCard(
                            topic: topic.title.of(lang),
                            index: state.prompt,
                            question: prompt.question.of(lang),
                            hint: prompt.hint.of(lang),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Text(
                            context.tr(LocaleKeys.meShadowAnswerLabel),
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          _AnswerField(controller: _answer),
                          const SizedBox(height: AppSpacing.md),
                          const _SupportNote(),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.page,
                        0,
                        AppSpacing.page,
                        AppSpacing.md,
                      ),
                      child: Row(
                        spacing: AppSpacing.xs,
                        children: [
                          Expanded(
                            child: _PillButton(
                              label: context.tr(LocaleKeys.meShadowLater),
                              onTap: _later,
                            ),
                          ),
                          Expanded(
                            child: _PillButton(
                              label: context.tr(LocaleKeys.meSave),
                              filled: true,
                              onTap: state.canSave
                                  ? () => _save(prompt.question.of(lang))
                                  : null,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
        );
      },
    );
  }
}

class _TopicPills extends StatelessWidget {
  const _TopicPills({required this.state, required this.lang});

  final ShadowWorkState state;
  final String lang;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ShadowWorkCubit>();
    return Semantics(
      container: true,
      label: context.tr(LocaleKeys.meShadowTopicsA11y),
      child: Wrap(
        spacing: 6,
        children: [
          for (var i = 0; i < shadowTopics.length; i++)
            _pill(context, cubit, i, state.progress.status(i)),
        ],
      ),
    );
  }

  Widget _pill(
    BuildContext context,
    ShadowWorkCubit cubit,
    int i,
    ShadowTopicStatus status,
  ) {
    final selected = i == state.topic;
    final (Color bg, Color fg, Color border) = switch (status) {
      ShadowTopicStatus.done => (
        AppColors.success.withValues(alpha: 0.1),
        AppColors.success,
        selected ? AppColors.success : AppColors.transparent,
      ),
      ShadowTopicStatus.current => (
        AppColors.surface3,
        AppColors.lavender,
        selected ? AppColors.lavender : AppColors.line,
      ),
      ShadowTopicStatus.locked => (
        AppColors.transparent,
        AppColors.textTertiary,
        AppColors.lineSubtle,
      ),
    };
    final statusLabel = context.tr(switch (status) {
      ShadowTopicStatus.done => LocaleKeys.meShadowDoneA11y,
      ShadowTopicStatus.current => LocaleKeys.meShadowCurrentA11y,
      ShadowTopicStatus.locked => LocaleKeys.meShadowLockedA11y,
    });
    final title = shadowTopics[i].title.of(lang);
    return Semantics(
      button: true,
      selected: selected,
      label: '$title, $statusLabel',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          if (!cubit.selectTopic(i)) {
            showMeSnack(context, context.tr(LocaleKeys.meShadowLocked));
          }
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 9),
          child: Container(
            height: 26,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(13),
              border: Border.all(color: border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 4,
              children: [
                if (status == ShadowTopicStatus.done)
                  AppIcon(AppIcons.check, size: 11, color: fg, strokeWidth: 2),
                Text(title, style: TextStyle(fontSize: 11, color: fg)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PromptCard extends StatelessWidget {
  const _PromptCard({
    required this.topic,
    required this.index,
    required this.question,
    required this.hint,
  });

  final String topic;
  final int index;
  final String question;
  final String hint;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadii.xl),
        border: Border.all(color: AppColors.line),
        gradient: const LinearGradient(
          begin: Alignment(-0.35, -1),
          end: Alignment(0.35, 1),
          colors: [Color(0xFF17132B), Color(0xFF0F0C1F)],
          stops: [0, 0.7],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.sm,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  context.tr(LocaleKeys.meShadowQuestion).fill({
                    'topic': topic,
                    'n': '${index + 1}',
                    'total': '${ShadowProgress.promptsPerTopic}',
                  }).toUpperCase(),
                  style: AppTextStyles.overline.copyWith(
                    color: AppColors.lavender,
                    letterSpacing: 2,
                  ),
                ),
              ),
              Semantics(
                button: true,
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                  onTap: context.read<ShadowWorkCubit>().deeper,
                  child: SizedBox(
                    height: AppSizes.minTouch,
                    child: Center(
                      child: Container(
                        height: 30,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(15),
                          border: Border.all(color: AppColors.line),
                        ),
                        child: Text(
                          context.tr(LocaleKeys.meShadowDeeper),
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: Text(
              question,
              key: ValueKey(question),
              style: AppTextStyles.h2.copyWith(fontSize: 25, height: 1.25),
            ),
          ),
          Text(
            hint,
            style: const TextStyle(
              fontSize: 13,
              height: 1.5,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _AnswerField extends StatelessWidget {
  const _AnswerField({required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder border(Color c) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(18),
      borderSide: BorderSide(color: c),
    );
    return TextField(
      controller: controller,
      onChanged: context.read<ShadowWorkCubit>().setAnswer,
      minLines: 6,
      maxLines: null,
      keyboardType: TextInputType.multiline,
      textCapitalization: TextCapitalization.sentences,
      style: AppTextStyles.body.copyWith(
        color: AppColors.textPrimary,
        height: 1.6,
      ),
      decoration: InputDecoration(
        hintText: context.tr(LocaleKeys.meShadowAnswerHint),
        hintStyle: AppTextStyles.body.copyWith(color: AppColors.textTertiary),
        filled: true,
        fillColor: const Color(0xF20F0C1F),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        enabledBorder: border(AppColors.line),
        focusedBorder: border(AppColors.lavender),
      ),
    );
  }
}

class _SupportNote extends StatelessWidget {
  const _SupportNote();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.lavender.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(AppRadii.md),
        border: Border.all(color: AppColors.lavender.withValues(alpha: 0.2)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 10,
        children: [
          const AppIcon(MeIcons.info, size: 18, color: AppColors.lavender),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.tr(LocaleKeys.meShadowSupport),
                  style: const TextStyle(
                    fontSize: 12,
                    height: 1.5,
                    color: AppColors.lavender,
                  ),
                ),
                Semantics(
                  link: true,
                  child: InkWell(
                    // TODO(support): real help resources screen / links.
                    onTap: () => showMeSnack(
                      context,
                      context.tr(LocaleKeys.meShadowHelpSoon),
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minHeight: AppSizes.minTouch,
                      ),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        widthFactor: 1,
                        child: Text(
                          context.tr(LocaleKeys.meShadowSupportLink),
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.gold,
                            decoration: TextDecoration.underline,
                            decorationColor: AppColors.gold,
                          ),
                        ),
                      ),
                    ),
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

class _PillButton extends StatelessWidget {
  const _PillButton({
    required this.label,
    required this.onTap,
    this.filled = false,
  });

  final String label;
  final VoidCallback? onTap;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Semantics(
      button: true,
      enabled: enabled,
      child: Material(
        color: filled
            ? (enabled ? AppColors.lavender : AppColors.line)
            : AppColors.transparent,
        shape: StadiumBorder(
          side: filled
              ? BorderSide.none
              : const BorderSide(color: AppColors.line),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: SizedBox(
            height: 52,
            child: Center(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: filled ? FontWeight.w600 : FontWeight.w400,
                  color: filled
                      ? (enabled ? AppColors.bgBase : AppColors.textTertiary)
                      : AppColors.lavender,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
