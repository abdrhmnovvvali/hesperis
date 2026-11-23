import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_decorations.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/constants/locale_keys.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../cubits/tarot/yes_no/yes_no_cubit.dart';
import '../../../../data/models/content/tarot_card_model.dart';
import '../../../widgets/background/hesperis_scaffold.dart';
import '../../../widgets/background/star_background.dart';
import '../../../widgets/buttons/hesperis_button.dart';
import '../../../widgets/navigation/hesperis_app_bar.dart';
import '../widgets/tarot_card.dart';
import '../widgets/tarot_card_art.dart';
import '../widgets/tarot_input.dart';

/// Colour and label of each answer.
extension YesNoStyle on YesNo {
  Color get color => switch (this) {
    YesNo.yes => AppColors.success,
    YesNo.maybe => AppColors.warning,
    YesNo.no => AppColors.error,
  };

  String get labelKey => switch (this) {
    YesNo.yes => LocaleKeys.tarotAnswerYes,
    YesNo.maybe => LocaleKeys.tarotAnswerMaybe,
    YesNo.no => LocaleKeys.tarotAnswerNo,
  };
}

/// One yes/no question, one card.
class YesNoPage extends StatefulWidget {
  const YesNoPage({super.key});

  @override
  State<YesNoPage> createState() => _YesNoPageState();
}

class _YesNoPageState extends State<YesNoPage> {
  final _question = TextEditingController();

  @override
  void dispose() {
    _question.dispose();
    super.dispose();
  }

  void _onCta() {
    FocusScope.of(context).unfocus();
    final cubit = context.read<YesNoCubit>();
    if (cubit.state.shown) {
      _question.clear();
      cubit.reset();
    } else {
      cubit.draw();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<YesNoCubit>().state;
    final cubit = context.read<YesNoCubit>();

    return HesperisScaffold(
      glow: StarGlow.center,
      density: 70,
      appBar: HesperisAppBar(title: context.tr(LocaleKeys.tarotSpreadYesNo)),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(22, 4, 22, AppSpacing.md),
              children: [
                Text(
                  context.tr(LocaleKeys.tarotYesNoLabel),
                  style: AppTextStyles.label,
                ),
                const SizedBox(height: AppSpacing.xs),
                TextField(
                  controller: _question,
                  onChanged: cubit.setQuestion,
                  readOnly: state.shown,
                  minLines: 2,
                  maxLines: 3,
                  maxLength: 160,
                  textInputAction: TextInputAction.done,
                  style: AppTextStyles.body.copyWith(
                    color: AppColors.textPrimary,
                  ),
                  decoration: tarotInputDecoration(
                    hint: context.tr(LocaleKeys.tarotYesNoHint),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 400),
                  child: state.drawn == null
                      ? const _Empty(key: ValueKey('empty'))
                      : _Answer(
                          key: ValueKey(state.drawn),
                          drawn: state.drawn!,
                        ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 0, 22, 28),
            child: Column(
              spacing: AppSpacing.md,
              children: [
                const _Legend(),
                HesperisButton(
                  label: context.tr(
                    state.shown
                        ? LocaleKeys.tarotNewQuestion
                        : LocaleKeys.tarotDrawCard,
                  ),
                  loading: state.drawing,
                  onPressed: _onCta,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({super.key});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.lg),
    child: Column(
      spacing: 14,
      children: [
        Container(
          width: 108,
          height: 172,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            gradient: AppGradients.tarotCard,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.lineStrong),
          ),
          child: SvgPicture.string(
            TarotCardArt.moonEmblem(rings: false),
            width: 48,
            height: 48,
            excludeFromSemantics: true,
          ),
        ),
        Text(
          context.tr(LocaleKeys.tarotYesNoFocus),
          style: const TextStyle(fontSize: 14, color: AppColors.textSecondary),
          textAlign: TextAlign.center,
        ),
      ],
    ),
  );
}

class _Answer extends StatelessWidget {
  const _Answer({required this.drawn, super.key});

  final DrawnCard drawn;

  @override
  Widget build(BuildContext context) {
    final answer = drawn.answer;
    final color = answer.color;
    final label = context.tr(answer.labelKey);
    return Column(
      spacing: 14,
      children: [
        SizedBox.square(
          dimension: 220,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        color.withValues(alpha: 0.22),
                        AppColors.bgBase.withValues(alpha: 0),
                      ],
                      stops: const [0, 0.68],
                    ),
                  ),
                ),
              ),
              Positioned.fill(
                child: Padding(
                  padding: const EdgeInsets.all(22),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.gold.withValues(alpha: 0.35),
                      ),
                    ),
                  ),
                ),
              ),
              TarotCardFace(
                card: drawn.card,
                reversed: drawn.reversed,
                width: 108,
                height: 172,
              ),
            ],
          ),
        ),
        Semantics(
          liveRegion: true,
          child: Text(
            label,
            style: AppTextStyles.display.copyWith(
              fontSize: 54,
              height: 1,
              color: color,
              shadows: [
                Shadow(color: color.withValues(alpha: 0.45), blurRadius: 24),
              ],
            ),
          ),
        ),
        Text(
          '${drawn.card.name} · ${context.tr(drawn.reversed ? LocaleKeys.tarotReversed : LocaleKeys.tarotUpright)}',
          style: AppTextStyles.caption,
        ),
        Text(
          drawn.meaning,
          style: AppTextStyles.body.copyWith(height: 1.55),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (final a in YesNo.values)
        Expanded(
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '● ',
                  style: AppTextStyles.glyph(11, color: a.color),
                ),
                TextSpan(text: context.tr(a.labelKey)),
              ],
            ),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 11, color: AppColors.textTertiary),
          ),
        ),
    ],
  );
}
