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
import '../../../../cubits/ritual/affirmations/affirmations_cubit.dart';
import '../../../../data/data_sources/local/ritual/affirmation_content.dart';
import '../../../../router/app_router.dart';
import '../../../widgets/app_icon.dart';
import '../../../widgets/background/hesperis_scaffold.dart';
import '../../../widgets/background/star_background.dart';
import '../../../widgets/buttons/hesperis_button.dart';
import '../../../widgets/buttons/circle_icon_button.dart';
import '../../../widgets/inputs/select_chip.dart';
import '../../../widgets/navigation/hesperis_app_bar.dart';
import '../widgets/ritual_card.dart';
import '../widgets/ritual_dialogs.dart';
import '../widgets/ritual_icons.dart';
import '../widgets/ritual_palette.dart';

extension AffirmationCategoryL10n on AffirmationCategory {
  String label(BuildContext context) => context.tr(switch (this) {
    AffirmationCategory.morning => LocaleKeys.ritualAffMorning,
    AffirmationCategory.love => LocaleKeys.ritualAffLove,
    AffirmationCategory.abundance => LocaleKeys.ritualAffAbundance,
    AffirmationCategory.selfLove => LocaleKeys.ritualAffSelfLove,
    AffirmationCategory.confidence => LocaleKeys.ritualAffConfidence,
    AffirmationCategory.success => LocaleKeys.ritualAffSuccess,
  });
}

class AffirmationsPage extends StatelessWidget {
  const AffirmationsPage({super.key});

  void _useAsIntention(BuildContext context, String text) => context.push(
    '${AppRoutes.ritualManifest}?method=369'
    '&intention=${Uri.encodeQueryComponent(text)}',
  );

  @override
  Widget build(BuildContext context) {
    return HesperisScaffold(
      glow: StarGlow.center,
      density: 70,
      appBar: HesperisAppBar(
        title: context.tr(LocaleKeys.ritualToolAffirmations),
      ),
      body: BlocBuilder<AffirmationsCubit, AffirmationsState>(
        builder: (context, state) {
          final cubit = context.read<AffirmationsCubit>();
          return LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: IntrinsicHeight(
                  child: Column(
                    children: [
                      const SizedBox(height: AppSpacing.xxs),
                      RitualChipRow(
                        label: context.tr(LocaleKeys.ritualCategory),
                        children: [
                          for (final c in AffirmationCategory.values)
                            SelectChip(
                              label: c.label(context),
                              selected: c == state.category,
                              onTap: () => cubit.selectCategory(c),
                            ),
                        ],
                      ),
                      const SizedBox(height: 28),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.page,
                        ),
                        child: _CardStack(state: state),
                      ),
                      const Spacer(),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.page,
                          AppSpacing.lg,
                          AppSpacing.page,
                          28,
                        ),
                        child: Row(
                          spacing: 10,
                          children: [
                            CircleIconButton(
                              icon: AppIcons.back,
                              size: 56,
                              color: AppColors.textPrimary,
                              semanticLabel: context.tr(
                                LocaleKeys.ritualPrevious,
                              ),
                              onPressed: cubit.previous,
                            ),
                            Expanded(
                              child: HesperisButton(
                                label: context.tr(
                                  LocaleKeys.ritualUseAsIntention,
                                ),
                                onPressed: () => _useAsIntention(
                                  context,
                                  state.current.text,
                                ),
                              ),
                            ),
                            CircleIconButton(
                              icon: AppIcons.chevron,
                              size: 56,
                              color: AppColors.textPrimary,
                              semanticLabel: context.tr(LocaleKeys.ritualNext),
                              onPressed: cubit.next,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _CardStack extends StatelessWidget {
  const _CardStack({required this.state});

  final AffirmationsState state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<AffirmationsCubit>();
    final current = state.current;
    return SizedBox(
      height: 400,
      child: Stack(
        children: [
          const Positioned(
            left: 34,
            right: 34,
            top: 0,
            bottom: 30,
            child: _BackCard(color: AppColors.surface2, opacity: 0.5),
          ),
          const Positioned(
            left: 18,
            right: 18,
            top: 14,
            bottom: 16,
            child: _BackCard(color: RitualPalette.stackMid, opacity: 0.8),
          ),
          Positioned.fill(
            top: 28,
            child: GestureDetector(
              onHorizontalDragEnd: (d) {
                final v = d.primaryVelocity ?? 0;
                if (v < -150) cubit.next();
                if (v > 150) cubit.previous();
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.xl,
                  vertical: 26,
                ),
                decoration: BoxDecoration(
                  gradient: RitualPalette.affirmationCard,
                  borderRadius: BorderRadius.circular(AppRadii.xxl),
                  border: Border.all(
                    color: AppColors.gold.withValues(alpha: 0.45),
                  ),
                  boxShadow: [
                    ...AppShadows.card,
                    BoxShadow(
                      color: AppColors.gold.withValues(alpha: 0.12),
                      blurRadius: 40,
                    ),
                  ],
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${state.category.label(context)} · '
                              '${state.index + 1}/${state.items.length}'
                          .toUpperCase(),
                      style: AppTextStyles.overline,
                    ),
                    Expanded(
                      child: Center(
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 250),
                          child: Semantics(
                            key: ValueKey(current.id),
                            liveRegion: true,
                            child: Text(
                              current.text,
                              textAlign: TextAlign.center,
                              style: AppTextStyles.h1.copyWith(height: 1.2),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 10,
                      children: [
                        _GlassButton(
                          icon: AppIcons.heart,
                          active: state.isFavorite,
                          label: context.tr(
                            state.isFavorite
                                ? LocaleKeys.ritualFavoriteRemove
                                : LocaleKeys.ritualFavoriteAdd,
                          ),
                          onTap: cubit.toggleFavorite,
                        ),
                        _GlassButton(
                          icon: RitualIcons.speaker,
                          label: context.tr(LocaleKeys.ritualListen),
                          // TODO(ritual): play bundled/backend audio.
                          onTap: () => showRitualSnack(
                            context,
                            context.tr(LocaleKeys.ritualAudioSoon),
                          ),
                        ),
                        _GlassButton(
                          icon: RitualIcons.upload,
                          label: context.tr(LocaleKeys.ritualShare),
                          // TODO(ritual): share sheet (needs share_plus).
                          onTap: () => showRitualSnack(
                            context,
                            context.tr(LocaleKeys.ritualShareSoon),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BackCard extends StatelessWidget {
  const _BackCard({required this.color, required this.opacity});

  final Color color;
  final double opacity;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Opacity(
      opacity: opacity,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(AppRadii.xxl),
          border: Border.all(color: AppColors.line),
        ),
      ),
    ),
  );
}

class _GlassButton extends StatelessWidget {
  const _GlassButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.active = false,
  });

  final String icon;
  final String label;
  final VoidCallback onTap;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final color = active ? AppColors.gold : AppColors.lavender;
    return Semantics(
      button: true,
      toggled: icon == AppIcons.heart ? active : null,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: active
            ? AppColors.gold.withValues(alpha: 0.12)
            : RitualPalette.glassButton,
        shape: CircleBorder(
          side: BorderSide(color: active ? AppColors.gold : AppColors.line),
        ),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox.square(
            dimension: 48,
            child: Center(
              child: AppIcon(icon, size: 20, color: color, filled: active),
            ),
          ),
        ),
      ),
    );
  }
}
