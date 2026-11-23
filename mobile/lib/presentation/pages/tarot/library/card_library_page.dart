import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/base/cubit/base_cubit.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_icons.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/constants/locale_keys.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../cubits/tarot/library/tarot_library_cubit.dart';
import '../../../../cubits/tarot/tarot_access.dart';
import '../../../../data/models/content/tarot_card_model.dart';
import '../../../../router/app_router.dart';
import '../../../widgets/app_icon.dart';
import '../../../widgets/background/hesperis_scaffold.dart';
import '../../../widgets/feedback/state_views.dart';
import '../../../widgets/inputs/select_chip.dart';
import '../../../widgets/navigation/hesperis_app_bar.dart';
import '../widgets/tarot_card.dart';

const _searchIcon = 'M11 4a7 7 0 1 0 0 14 7 7 0 0 0 0-14zM20 20l-4-4';

/// All 78 cards: search, suit tabs, 3-column grid.
class CardLibraryPage extends StatelessWidget {
  const CardLibraryPage({super.key});

  static const _sectionKeys = {
    LibrarySection.major: LocaleKeys.tarotSuitMajor,
    LibrarySection.cups: LocaleKeys.tarotSuitCups,
    LibrarySection.swords: LocaleKeys.tarotSuitSwords,
    LibrarySection.wands: LocaleKeys.tarotSuitWands,
    LibrarySection.pentacles: LocaleKeys.tarotSuitPentacles,
  };

  Future<void> _open(BuildContext context, TarotCardModel card) async {
    if (TarotAccess.isLocked(card)) {
      await context.push(AppRoutes.premium);
      return;
    }
    final cubit = context.read<TarotLibraryCubit>();
    await context.push(AppRoutes.tarotCard(card.id));
    // Favorites may have changed on the detail screen.
    await cubit.load();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<TarotLibraryCubit>().state;
    final filter = context.watch<LibraryFilterCubit>().state;
    final filterCubit = context.read<LibraryFilterCubit>();

    return HesperisScaffold(
      density: 40,
      appBar: HesperisAppBar(
        title: context.tr(LocaleKeys.tarotLibraryTitle),
        eyebrow: context.tr(LocaleKeys.tarotLibraryButton),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              4,
              AppSpacing.page,
              AppSpacing.sm,
            ),
            child: TextField(
              onChanged: filterCubit.setQuery,
              textInputAction: TextInputAction.search,
              style: AppTextStyles.body.copyWith(color: AppColors.textPrimary),
              decoration: InputDecoration(
                hintText: context.tr(LocaleKeys.tarotSearchHint),
                hintStyle: AppTextStyles.body.copyWith(
                  color: AppColors.textTertiary,
                ),
                semanticCounterText: context.tr(LocaleKeys.tarotSearchLabel),
                filled: true,
                fillColor: AppColors.surface2.withValues(alpha: 0.95),
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
                prefixIcon: const Padding(
                  padding: EdgeInsets.only(left: 16, right: 10),
                  child: AppIcon(
                    _searchIcon,
                    size: 18,
                    color: AppColors.textTertiary,
                    strokeWidth: 1.8,
                  ),
                ),
                prefixIconConstraints: const BoxConstraints(),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadii.xl),
                  borderSide: const BorderSide(color: AppColors.line),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadii.xl),
                  borderSide: const BorderSide(
                    color: AppColors.gold,
                    width: 1.5,
                  ),
                ),
              ),
            ),
          ),
          if (!filter.searching)
            SizedBox(
              height: AppSizes.minTouch,
              child: Semantics(
                label: context.tr(LocaleKeys.tarotSuitsLabel),
                container: true,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.page,
                  ),
                  itemCount: LibrarySection.values.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 6),
                  itemBuilder: (context, i) {
                    final section = LibrarySection.values[i];
                    return Center(
                      child: SelectChip(
                        label: context.tr(_sectionKeys[section]!),
                        selected: section == filter.section,
                        onTap: () => filterCubit.setSection(section),
                      ),
                    );
                  },
                ),
              ),
            ),
          const SizedBox(height: AppSpacing.sm),
          Expanded(
            child: switch (state) {
              Success(:final data) => _Grid(
                cards: filter.apply(data.cards),
                favorites: data.favorites,
                onOpen: (card) => _open(context, card),
              ),
              Failure() || NetworkFailure() => Padding(
                padding: const EdgeInsets.all(AppSpacing.page),
                child: ErrorView(
                  onRetry: context.read<TarotLibraryCubit>().load,
                ),
              ),
              _ => const Center(
                child: CircularProgressIndicator(color: AppColors.gold),
              ),
            },
          ),
        ],
      ),
    );
  }
}

class _Grid extends StatelessWidget {
  const _Grid({
    required this.cards,
    required this.favorites,
    required this.onOpen,
  });

  final List<TarotCardModel> cards;
  final Set<String> favorites;
  final ValueChanged<TarotCardModel> onOpen;

  @override
  Widget build(BuildContext context) {
    if (cards.isEmpty) {
      return Align(
        alignment: const Alignment(0, -0.4),
        child: EmptyState(
          title: context.tr(LocaleKeys.tarotEmptyTitle),
          message: context.tr(LocaleKeys.tarotEmptySub),
        ),
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 10.0;
        final width =
            (constraints.maxWidth - AppSpacing.page * 2 - gap * 2) / 3;
        return GridView.builder(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.page,
            0,
            AppSpacing.page,
            AppSpacing.xl + context.bottomPadding,
          ),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: gap,
            crossAxisSpacing: gap,
            mainAxisExtent: 158,
          ),
          itemCount: cards.length,
          itemBuilder: (context, i) {
            final card = cards[i];
            return _LibraryCard(
              card: card,
              width: width,
              favorite: favorites.contains(card.id),
              locked: TarotAccess.isLocked(card),
              onTap: () => onOpen(card),
            );
          },
        );
      },
    );
  }
}

class _LibraryCard extends StatelessWidget {
  const _LibraryCard({
    required this.card,
    required this.width,
    required this.favorite,
    required this.locked,
    required this.onTap,
  });

  final TarotCardModel card;
  final double width;
  final bool favorite;
  final bool locked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final label = [
      card.name,
      if (favorite) context.tr(LocaleKeys.tarotSaved),
      if (locked) context.tr(LocaleKeys.tarotLocked),
    ].join(', ');
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Stack(
          children: [
            TarotCardFace(
              card: card,
              width: width,
              height: 158,
              highlighted: favorite,
              muted: locked,
              uppercaseName: false,
            ),
            if (locked)
              Positioned.fill(
                child: Container(
                  alignment: Alignment.topRight,
                  padding: const EdgeInsets.all(AppSpacing.xs),
                  decoration: BoxDecoration(
                    color: AppColors.bgBase.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(width * 0.11),
                  ),
                  child: const AppIcon(
                    AppIcons.lock,
                    size: 14,
                    color: AppColors.gold,
                    strokeWidth: 2,
                  ),
                ),
              )
            else if (favorite)
              const Positioned(
                top: AppSpacing.xs,
                right: AppSpacing.xs,
                child: AppIcon(
                  AppIcons.bookmark,
                  size: 14,
                  color: AppColors.gold,
                  filled: true,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
