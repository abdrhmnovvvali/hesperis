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
import '../../../../core/base/cubit/base_cubit.dart';
import '../../../../cubits/tarot/deep/deep_reading_cubit.dart';
import '../../../../cubits/tarot/deep/tarot_reading_cubit.dart';
import '../../../../cubits/tarot/spread/spread_result_cubit.dart';
import '../../../../cubits/tarot/spread/spread_synthesis.dart';
import '../../../widgets/background/hesperis_scaffold.dart';
import '../../../widgets/buttons/hesperis_button.dart';
import '../../../widgets/buttons/circle_icon_button.dart';
import '../../../widgets/navigation/hesperis_app_bar.dart';
import '../../../../data/models/tarot_reading/tarot_reading_model.dart';
import '../../../../router/app_router.dart';
import '../widgets/tarot_card.dart';
import 'spread_labels.dart';
import 'widgets/deep_unlock_sheet.dart';

/// The three drawn cards, the selected card's meaning and an overall message.
class SpreadResultPage extends StatelessWidget {
  const SpreadResultPage({super.key});

  Future<void> _save(BuildContext context, String synthesis) async {
    final cubit = context.read<SpreadResultCubit>();
    final reading = cubit.state.reading;
    final type = reading.type;
    final lines = [
      for (var i = 0; i < reading.cards.length; i++)
        '${context.tr(SpreadLabels.position(type.positions[i]))}: '
            '${reading.cards[i].card.name} '
            '(${context.tr(reading.cards[i].reversed ? LocaleKeys.tarotReversed : LocaleKeys.tarotUpright)})',
    ];
    final messenger = ScaffoldMessenger.of(context);
    final ok = await cubit.save(
      title: reading.question.isEmpty
          ? context.tr(SpreadLabels.title(type))
          : reading.question,
      body: '${lines.join('\n')}\n\n$synthesis',
    );
    if (!context.mounted) return;
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          context.tr(
            ok ? LocaleKeys.tarotSavedJournal : LocaleKeys.tarotSaveFailed,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<SpreadResultCubit>().state;
    final cubit = context.read<SpreadResultCubit>();
    final reading = state.reading;
    final type = reading.type;
    final active = reading.cards[state.selected];
    final synthesis = SpreadSynthesis.build(reading, context.tr);

    return HesperisScaffold(
      density: 60,
      appBar: HesperisAppBar(
        title: context.tr(LocaleKeys.tarotResultTitle),
        eyebrow: context.tr(SpreadLabels.title(type)),
        action: CircleIconButton(
          icon: AppIcons.share,
          semanticLabel: context.tr(LocaleKeys.tarotShare),
          // Placeholder until share sheets are integrated.
          onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(context.tr(LocaleKeys.tarotShareSoon))),
          ),
        ),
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
                if (reading.question.isNotEmpty) ...[
                  Text(
                    '“${reading.question}”',
                    style: AppTextStyles.quote.copyWith(
                      fontSize: 19,
                      color: AppColors.lavender,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 14),
                ],
                Semantics(
                  label: context.tr(LocaleKeys.tarotCardsTablist),
                  container: true,
                  child: Row(
                    spacing: 10,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (var i = 0; i < reading.cards.length; i++)
                        Expanded(
                          child: _CardTab(
                            position: context.tr(
                              SpreadLabels.position(type.positions[i]),
                            ),
                            selected: i == state.selected,
                            onTap: () => cubit.select(i),
                            child: TarotCardFace(
                              card: reading.cards[i].card,
                              reversed: reading.cards[i].reversed,
                              width: 92,
                              height: 148,
                              highlighted: i == state.selected,
                              glow: i == state.selected,
                              uppercaseName: false,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Semantics(
                  liveRegion: true,
                  child: Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: AppColors.surface1.withValues(alpha: 0.92),
                      borderRadius: BorderRadius.circular(AppRadii.lg),
                      border: Border.all(color: AppColors.lineSubtle),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: AppSpacing.xs,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                active.card.name,
                                style: AppTextStyles.h3,
                              ),
                            ),
                            TarotPill.orientation(
                              label: context.tr(
                                active.reversed
                                    ? LocaleKeys.tarotReversed
                                    : LocaleKeys.tarotUpright,
                              ),
                              reversed: active.reversed,
                            ),
                          ],
                        ),
                        Text(
                          active.meaning,
                          style: AppTextStyles.body.copyWith(
                            fontSize: 14,
                            height: 1.55,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: AppDecorations.heroCard.copyWith(
                    borderRadius: BorderRadius.circular(AppRadii.lg),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: AppSpacing.xs,
                    children: [
                      Text(
                        context
                            .tr(LocaleKeys.tarotOverallMessage)
                            .toUpperCase(),
                        style: AppTextStyles.overline.copyWith(
                          letterSpacing: 2,
                        ),
                      ),
                      Text(
                        synthesis,
                        style: AppTextStyles.quote.copyWith(
                          fontStyle: FontStyle.normal,
                          fontSize: 19,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                const _DeepReadingButton(),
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
            child: Row(
              spacing: AppSpacing.xs,
              children: [
                Expanded(
                  child: HesperisButton.tonal(
                    label: context.tr(LocaleKeys.tarotRedraw),
                    onPressed: () => context.pop(),
                  ),
                ),
                Expanded(
                  child: HesperisButton(
                    label: context.tr(
                      state.saved
                          ? LocaleKeys.tarotSaved
                          : LocaleKeys.tarotSaveJournal,
                    ),
                    icon: state.saved ? AppIcons.check : null,
                    onPressed: state.saved
                        ? null
                        : () => _save(context, synthesis),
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

/// "Daha geniş şərh": opens the deep reading, or the unlock sheet first.
class _DeepReadingButton extends StatelessWidget {
  const _DeepReadingButton();

  Future<void> _open(BuildContext context) async {
    final readings = context.read<TarotReadingCubit>();
    final spread = context.read<SpreadResultCubit>().state.reading;
    var reading = readings.data;
    if (reading == null) return readings.load();

    if (!reading.unlocked) {
      final result = await showDeepUnlockSheet(context, reading);
      if (!context.mounted) return;
      readings.replace(result.reading);
      reading = result.reading;
      if (result.premiumRequested) {
        await context.push(AppRoutes.premium);
        if (!context.mounted) return;
        // The server decides premium; re-read the reading's unlock state.
        await readings.load();
        if (!context.mounted) return;
        reading = readings.data ?? reading;
      }
      if (!reading.unlocked) return;
    }
    await context.push(
      AppRoutes.tarotSpreadDeep,
      extra: DeepReadingArgs(spread: spread, reading: reading),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<TarotReadingCubit>().state;
    final reading = switch (state) {
      Success<TarotReadingModel>(:final data) => data,
      _ => null,
    };
    final failure = switch (state) {
      Failure<TarotReadingModel>(:final failure) => failure,
      NetworkFailure<TarotReadingModel>(:final failure) => failure,
      _ => null,
    };
    final locked = reading != null && !reading.unlocked;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.xs,
      children: [
        Semantics(
          hint: locked ? context.tr(LocaleKeys.tarotDeepUnlockBody) : null,
          child: HesperisButton.secondary(
            label: context.tr(LocaleKeys.tarotDeepButton),
            icon: locked ? AppIcons.lock : AppIcons.sparkle,
            loading: state is Loading || state is Initial,
            onPressed: () => _open(context),
          ),
        ),
        if (failure != null)
          Semantics(
            liveRegion: true,
            child: Text(
              failure.message ?? context.tr(failure.messageKey),
              textAlign: TextAlign.center,
              style: AppTextStyles.bodySmall,
            ),
          ),
      ],
    );
  }
}

class _CardTab extends StatelessWidget {
  const _CardTab({
    required this.position,
    required this.selected,
    required this.onTap,
    required this.child,
  });

  final String position;
  final bool selected;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: position,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          spacing: AppSpacing.xs,
          children: [
            Text(
              position.toUpperCase(),
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                letterSpacing: 1.5,
                color: selected ? AppColors.gold : AppColors.textTertiary,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Opacity(opacity: selected ? 1 : 0.75, child: child),
          ],
        ),
      ),
    );
  }
}
