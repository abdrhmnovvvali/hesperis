import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/base/cubit/base_cubit.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_decorations.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/constants/locale_keys.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../cubits/tarot/deep/deep_reading_cubit.dart';
import '../../../../data/models/content/tarot_card_model.dart';
import '../../../../data/models/tarot_reading/tarot_reading_model.dart';
import '../../../widgets/background/hesperis_scaffold.dart';
import '../../../widgets/buttons/hesperis_button.dart';
import '../../../widgets/navigation/hesperis_app_bar.dart';
import '../spread/spread_labels.dart';
import '../widgets/tarot_card.dart';
import 'widgets/deep_writing_view.dart';

/// The AI-written, personal interpretation of one unlocked spread.
class DeepReadingPage extends StatelessWidget {
  const DeepReadingPage({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<DeepReadingCubit>();
    final state = context.watch<DeepReadingCubit>().state;
    final spread = cubit.args.spread;

    return HesperisScaffold(
      density: 60,
      appBar: HesperisAppBar(
        title: context.tr(LocaleKeys.tarotDeepTitle),
        eyebrow: context.tr(SpreadLabels.title(spread.type)),
      ),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 400),
        child: switch (state) {
          Success<DeepReadingModel>(:final data) => _DeepReadingBody(
            key: const ValueKey('body'),
            args: cubit.args,
            deep: data,
          ),
          Failure<DeepReadingModel>(:final failure) => _ErrorBody(
            key: const ValueKey('error'),
            message: failure.message ?? context.tr(failure.messageKey),
            onRetry: cubit.load,
          ),
          NetworkFailure<DeepReadingModel>(:final failure) => _ErrorBody(
            key: const ValueKey('offline'),
            message: context.tr(failure.messageKey),
            onRetry: cubit.load,
          ),
          _ => const DeepWritingView(key: ValueKey('writing')),
        },
      ),
    );
  }
}

class _ErrorBody extends StatelessWidget {
  const _ErrorBody({required this.message, required this.onRetry, super.key});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.lg,
        children: [
          Semantics(
            liveRegion: true,
            child: Text(
              message,
              textAlign: TextAlign.center,
              style: AppTextStyles.body.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),
          HesperisButton.tonal(
            label: context.tr(LocaleKeys.retry),
            onPressed: onRetry,
            expand: false,
          ),
        ],
      ),
    ),
  );
}

class _DeepReadingBody extends StatelessWidget {
  const _DeepReadingBody({required this.args, required this.deep, super.key});

  final DeepReadingArgs args;
  final DeepReadingModel deep;

  @override
  Widget build(BuildContext context) {
    final spread = args.spread;
    final answer = deep.answer;
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        4,
        AppSpacing.page,
        AppSpacing.xxl,
      ),
      children: [
        if (spread.question.isNotEmpty) ...[
          Text(
            '“${spread.question}”',
            style: AppTextStyles.quote.copyWith(
              fontSize: 19,
              color: AppColors.lavender,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        _Section(
          label: context.tr(LocaleKeys.tarotDeepOverview),
          hero: true,
          child: Text(
            deep.overview,
            style: AppTextStyles.quote.copyWith(
              fontStyle: FontStyle.normal,
              fontSize: 19,
              height: 1.4,
            ),
          ),
        ),
        for (var i = 0; i < spread.cards.length; i++) ...[
          const SizedBox(height: 14),
          _CardSection(
            position: context.tr(
              SpreadLabels.position(spread.type.positions[i]),
            ),
            drawn: spread.cards[i],
            text: i < deep.cards.length ? deep.cards[i] : null,
          ),
        ],
        if (answer != null) ...[
          const SizedBox(height: 14),
          _Section(
            label: context.tr(LocaleKeys.tarotDeepAnswer),
            child: Text(answer, style: _bodyStyle),
          ),
        ],
        const SizedBox(height: 14),
        _Section(
          label: context.tr(LocaleKeys.tarotDeepAdvice),
          hero: true,
          child: Text(
            deep.advice,
            style: AppTextStyles.quote.copyWith(fontSize: 18, height: 1.4),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          context.tr(LocaleKeys.tarotDeepAiNote),
          textAlign: TextAlign.center,
          style: AppTextStyles.bodySmall.copyWith(
            color: AppColors.textTertiary,
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}

final _bodyStyle = AppTextStyles.body.copyWith(fontSize: 15, height: 1.6);

class _Section extends StatelessWidget {
  const _Section({required this.label, required this.child, this.hero = false});

  final String label;
  final Widget child;
  final bool hero;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(AppSpacing.md),
    decoration: hero
        ? AppDecorations.heroCard.copyWith(
            borderRadius: BorderRadius.circular(AppRadii.lg),
          )
        : BoxDecoration(
            color: AppColors.surface1.withValues(alpha: 0.92),
            borderRadius: BorderRadius.circular(AppRadii.lg),
            border: Border.all(color: AppColors.lineSubtle),
          ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.xs,
      children: [
        Semantics(
          header: true,
          child: Text(
            label.toUpperCase(),
            style: AppTextStyles.overline.copyWith(letterSpacing: 2),
          ),
        ),
        child,
      ],
    ),
  );
}

/// One drawn card next to what it says in its position.
class _CardSection extends StatelessWidget {
  const _CardSection({
    required this.position,
    required this.drawn,
    required this.text,
  });

  final String position;
  final DrawnCard drawn;
  final DeepReadingCard? text;

  @override
  Widget build(BuildContext context) {
    final card = drawn.card;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface1.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(AppRadii.lg),
        border: Border.all(color: AppColors.lineSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.sm,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.md,
            children: [
              TarotCardFace(
                card: card,
                reversed: drawn.reversed,
                width: 64,
                height: 104,
                uppercaseName: false,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppSpacing.xxs,
                  children: [
                    Text(
                      position.toUpperCase(),
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.5,
                        color: AppColors.gold,
                      ),
                    ),
                    Text(
                      card.name,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.textTertiary,
                      ),
                    ),
                    if (text != null && text!.title.isNotEmpty)
                      Text(text!.title, style: AppTextStyles.h3),
                  ],
                ),
              ),
            ],
          ),
          if (text != null) Text(text!.body, style: _bodyStyle),
        ],
      ),
    );
  }
}
