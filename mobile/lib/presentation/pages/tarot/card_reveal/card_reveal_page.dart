import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_icons.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/constants/locale_keys.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../cubits/tarot/reveal/card_reveal_cubit.dart';
import '../../../../data/models/content/tarot_card_model.dart';
import '../../../../router/app_router.dart';
import '../../../widgets/app_icon.dart';
import '../../../widgets/background/hesperis_scaffold.dart';
import '../../../widgets/background/star_background.dart';
import '../../../widgets/buttons/hesperis_button.dart';
import '../../../widgets/feedback/state_views.dart';
import '../../../widgets/navigation/hesperis_app_bar.dart';
import '../widgets/flip_card.dart';
import '../widgets/tarot_card.dart';

/// Up/down arrows: read the other orientation.
const _swapIcon = 'M7 4v16M3 16l4 4 4-4M17 20V4M13 8l4-4 4 4';

/// Daily card reveal (`/tarot/daily`) and library card detail
/// (`/tarot/card/:id`).
class CardRevealPage extends StatelessWidget {
  const CardRevealPage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<CardRevealCubit>().state;
    final cubit = context.read<CardRevealCubit>();
    final daily = state.mode == CardRevealMode.daily;
    final card = state.drawn?.card;

    return HesperisScaffold(
      glow: StarGlow.center,
      density: 80,
      appBar: HesperisAppBar(
        title: daily
            ? context.tr(LocaleKeys.tarotDailyTitle)
            : card?.name ?? context.tr(LocaleKeys.tarotLibraryTitle),
        eyebrow: daily ? _today(context) : card?.numeral,
        action: card == null
            ? null
            : _FavoriteButton(
                favorite: state.favorite,
                onPressed: cubit.toggleFavorite,
              ),
      ),
      body: switch (state.status) {
        CardRevealStatus.loading => const Center(
          child: CircularProgressIndicator(color: AppColors.gold),
        ),
        CardRevealStatus.notFound => Center(
          child: EmptyState(
            title: context.tr(LocaleKeys.tarotCardNotFound),
            message: '',
          ),
        ),
        CardRevealStatus.failure => Padding(
          padding: const EdgeInsets.all(AppSpacing.page),
          child: ErrorView(onRetry: () => context.pop()),
        ),
        CardRevealStatus.ready => _Body(state: state),
      },
    );
  }

  static String _today(BuildContext context) {
    final locale = Localizations.localeOf(context).languageCode;
    try {
      return DateFormat('d MMMM', locale).format(DateTime.now());
    } catch (_) {
      return DateFormat('d MMMM').format(DateTime.now());
    }
  }
}

class _FavoriteButton extends StatelessWidget {
  const _FavoriteButton({required this.favorite, required this.onPressed});

  final bool favorite;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final label = context.tr(
      favorite ? LocaleKeys.tarotFavoriteRemove : LocaleKeys.tarotFavoriteAdd,
    );
    return Semantics(
      button: true,
      toggled: favorite,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: AppColors.surface3.withValues(alpha: 0.8),
        shape: const CircleBorder(side: BorderSide(color: AppColors.line)),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox.square(
            dimension: AppSizes.iconButton,
            child: Center(
              child: AppIcon(
                AppIcons.bookmark,
                size: 20,
                color: favorite ? AppColors.gold : AppColors.lavender,
                filled: favorite,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.state});

  final CardRevealState state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<CardRevealCubit>();
    final drawn = state.drawn!;
    final card = drawn.card;
    final revealed = state.revealed;

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(22, 4, 22, AppSpacing.md),
            children: [
              Center(
                child: FlipCard(
                  revealed: revealed,
                  onTap: state.mode == CardRevealMode.daily ? cubit.flip : null,
                  semanticLabel: revealed
                      ? context.tr(LocaleKeys.tarotCardHideLabel).fill({
                          'name': card.name,
                        })
                      : context.tr(LocaleKeys.tarotFlipCard),
                  back: const TarotCardBack(
                    width: 196,
                    height: 320,
                    glow: true,
                  ),
                  front: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.gold.withValues(alpha: 0.28),
                          blurRadius: 60,
                        ),
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.5),
                          blurRadius: 50,
                          offset: const Offset(0, 20),
                        ),
                      ],
                    ),
                    child: TarotCardFace(
                      card: card,
                      reversed: drawn.reversed,
                      width: 196,
                      height: 320,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 400),
                child: revealed
                    ? _Reading(key: const ValueKey('reading'), state: state)
                    : Text(
                        context.tr(LocaleKeys.tarotRevealHint),
                        key: const ValueKey('hint'),
                        style: AppTextStyles.body.copyWith(
                          color: AppColors.textSecondary,
                        ),
                        textAlign: TextAlign.center,
                      ),
              ),
            ],
          ),
        ),
        if (revealed)
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 0, 22, 28),
            child: _Actions(state: state),
          ),
      ],
    );
  }
}

class _Reading extends StatelessWidget {
  const _Reading({required this.state, super.key});

  final CardRevealState state;

  @override
  Widget build(BuildContext context) {
    final card = state.drawn!.card;
    final reversed = state.showsReversed;
    return Column(
      spacing: AppSpacing.sm,
      children: [
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 6,
          runSpacing: 6,
          children: [
            TarotPill.orientation(
              label: context.tr(
                reversed ? LocaleKeys.tarotReversed : LocaleKeys.tarotUpright,
              ),
              reversed: reversed,
            ),
            for (final k in card.keywords) TarotPill(label: k),
          ],
        ),
        Text(
          state.meaning,
          style: AppTextStyles.body.copyWith(height: 1.55),
          textAlign: TextAlign.center,
        ),
        if (card.love != null)
          _Aspect(label: context.tr(LocaleKeys.tarotLove), text: card.love!),
        if (card.career != null)
          _Aspect(
            label: context.tr(LocaleKeys.tarotCareer),
            text: card.career!,
          ),
        const SizedBox(height: AppSpacing.xxs),
        Text(
          card.question,
          style: AppTextStyles.quote.copyWith(color: AppColors.gold),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

class _Aspect extends StatelessWidget {
  const _Aspect({required this.label, required this.text});

  final String label;
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: AppColors.surface1.withValues(alpha: 0.92),
      borderRadius: BorderRadius.circular(AppRadii.md),
      border: Border.all(color: AppColors.lineSubtle),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 4,
      children: [
        Text(label.toUpperCase(), style: AppTextStyles.overline),
        Text(text, style: AppTextStyles.bodySmall.copyWith(height: 1.5)),
      ],
    ),
  );
}

class _Actions extends StatelessWidget {
  const _Actions({required this.state});

  final CardRevealState state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<CardRevealCubit>();
    final card = state.drawn!.card;
    return Row(
      spacing: AppSpacing.xs,
      children: [
        Expanded(
          child: HesperisButton(
            label: context.tr(LocaleKeys.tarotWriteJournal),
            onPressed: () => context.push(_journalLink(card)),
          ),
        ),
        _RoundAction(
          icon: _swapIcon,
          label: context.tr(
            state.showsReversed
                ? LocaleKeys.tarotReadUpright
                : LocaleKeys.tarotReadReversed,
          ),
          selected: state.showOtherSide,
          onTap: cubit.toggleOrientation,
        ),
        _RoundAction(
          icon: AppIcons.share,
          label: context.tr(LocaleKeys.tarotShare),
          // Placeholder until share sheets are integrated.
          onTap: () => ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(context.tr(LocaleKeys.tarotShareSoon))),
          ),
        ),
      ],
    );
  }

  static String _journalLink(TarotCardModel card) =>
      '${AppRoutes.meJournalNew}?type=tarot&card=${card.id}'
      '&prompt=${Uri.encodeQueryComponent(card.question)}';
}

class _RoundAction extends StatelessWidget {
  const _RoundAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.selected = false,
  });

  final String icon;
  final String label;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: label,
    child: Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: selected
            ? AppColors.surface3
            : AppColors.surface2.withValues(alpha: 0.9),
        shape: StadiumBorder(
          side: BorderSide(color: selected ? AppColors.gold : AppColors.line),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 52,
            height: 52,
            child: Center(
              child: AppIcon(
                icon,
                size: 20,
                color: selected ? AppColors.gold : AppColors.lavender,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
