import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/astro/cosmos/compatibility.dart';
import '../../../../core/astro/zodiac.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_decorations.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/constants/locale_keys.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/extensions/zodiac_l10n.dart';
import '../../../../cubits/cosmos/compatibility/compatibility_cubit.dart';
import '../../../../cubits/insight/insight_args.dart';
import '../../../../data/models/insight/insight_request.dart';
import '../../../widgets/app_icon.dart';
import '../../../widgets/background/hesperis_scaffold.dart';
import '../../../widgets/background/star_background.dart';
import '../../../widgets/inputs/segmented_tabs.dart';
import '../../../widgets/navigation/hesperis_app_bar.dart';
import '../../../widgets/progress/progress_ring.dart';
import '../../../widgets/progress/rating_bar.dart';
import '../../insight/widgets/insight_entry_card.dart';
import '../widgets/cosmos_icons.dart';
import '../widgets/cosmos_widgets.dart';

/// Symbolic sun-sign compatibility (love / friendship / work).
class CompatibilityPage extends StatelessWidget {
  const CompatibilityPage({super.key}) : _empty = false;

  /// Shown when the user has no birth data.
  const CompatibilityPage.empty({super.key}) : _empty = true;

  final bool _empty;

  @override
  Widget build(BuildContext context) => HesperisScaffold(
    glow: StarGlow.center,
    appBar: HesperisAppBar(title: context.tr(LocaleKeys.cosmosCompatTitle)),
    body: _empty
        ? const CosmosNoProfile()
        : BlocBuilder<CompatibilityCubit, CompatibilityResult>(
            builder: (context, r) => ListView(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.page,
                AppSpacing.xxs,
                AppSpacing.page,
                AppSpacing.xl + context.bottomPadding,
              ),
              children: [
                _Header(result: r),
                const SizedBox(height: 14),
                _SignGrid(selected: r.partner),
                const SizedBox(height: 14),
                Semantics(
                  label: context.tr(LocaleKeys.cosmosCompatModesSemantics),
                  container: true,
                  child: SegmentedTabs(
                    labels: [
                      for (final m in CompatibilityMode.values)
                        context.tr('cosmos_compat_mode_${m.name}'),
                    ],
                    selectedIndex: r.mode.index,
                    onChanged: (i) => context
                        .read<CompatibilityCubit>()
                        .selectMode(CompatibilityMode.values[i]),
                  ),
                ),
                const SizedBox(height: 14),
                _Breakdown(result: r),
                const SizedBox(height: 14),
                InsightEntryCard(
                  title: context.tr(LocaleKeys.insightsCompatCardTitle),
                  subtitle: context.tr(LocaleKeys.insightsCompatCardSub).fill({
                    'a': r.me.label(context),
                    'b': r.partner.label(context),
                    'mode': context.tr('cosmos_compat_mode_${r.mode.name}'),
                  }),
                  onTap: () => openInsight(
                    context,
                    InsightArgs(
                      request: CompatibilityInsightRequest(
                        sign: r.me,
                        partnerSign: r.partner,
                        mode: r.mode,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                const _InviteCard(),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  context.tr(LocaleKeys.cosmosCompatDisclaimer),
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textTertiary,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
  );
}

class _Header extends StatelessWidget {
  const _Header({required this.result});

  final CompatibilityResult result;

  @override
  Widget build(BuildContext context) {
    Widget side(ZodiacSign sign, String name, Color color) => Expanded(
      child: Column(
        spacing: 6,
        children: [
          GlyphBadge(
            glyph: sign.glyph,
            size: 72,
            glyphSize: 32,
            color: color,
            borderColor: color,
          ),
          Text(
            name,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
            textAlign: TextAlign.center,
            maxLines: 2,
          ),
        ],
      ),
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 10,
      children: [
        side(
          result.me,
          context.tr(LocaleKeys.cosmosCompatYou).fill({
            'sign': result.me.label(context),
          }),
          AppColors.gold,
        ),
        ProgressRing(
          progress: result.score / 100,
          size: 96,
          stroke: 5,
          semanticLabel: context.tr(LocaleKeys.cosmosCompatScoreSemantics).fill(
            {'score': '${result.score}'},
          ),
          child: ExcludeSemantics(
            child: Text(
              '${result.score}%',
              style: AppTextStyles.h2.copyWith(height: 1),
            ),
          ),
        ),
        side(result.partner, result.partner.label(context), AppColors.lavender),
      ],
    );
  }
}

class _SignGrid extends StatelessWidget {
  const _SignGrid({required this.selected});

  final ZodiacSign selected;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: AppSpacing.xs,
    children: [
      Text(context.tr(LocaleKeys.cosmosCompatPick), style: AppTextStyles.label),
      for (var row = 0; row < 2; row++)
        Row(
          spacing: 6,
          children: [
            for (final sign in ZodiacSign.values.skip(row * 6).take(6))
              Expanded(
                child: _SignButton(sign: sign, selected: sign == selected),
              ),
          ],
        ),
    ],
  );
}

class _SignButton extends StatelessWidget {
  const _SignButton({required this.sign, required this.selected});

  final ZodiacSign sign;
  final bool selected;

  @override
  Widget build(BuildContext context) => Semantics(
    inMutuallyExclusiveGroup: true,
    checked: selected,
    button: true,
    label: sign.label(context),
    excludeSemantics: true,
    child: Material(
      color: selected ? AppColors.surface3 : const Color(0xE6120F24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: selected ? AppColors.lavender : AppColors.lineSubtle,
          width: selected ? 1.5 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => context.read<CompatibilityCubit>().selectPartner(sign),
        child: SizedBox(
          height: AppSizes.minTouch,
          child: Center(
            child: Text(
              sign.glyph,
              style: AppTextStyles.glyph(
                18,
                color: selected ? AppColors.lavender : AppColors.textSecondary,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _Breakdown extends StatelessWidget {
  const _Breakdown({required this.result});

  final CompatibilityResult result;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(AppSpacing.md),
    decoration: AppDecorations.heroCard.copyWith(
      borderRadius: BorderRadius.circular(AppRadii.lg),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        for (var i = 0; i < result.parts.length; i++)
          RatingBar(
            label: context.tr(
              'cosmos_compat_part_${result.mode.name}_${i + 1}',
            ),
            value: result.parts[i],
            max: 100,
            suffix: '${result.parts[i]}%',
          ),
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            context.tr('cosmos_compat_sum_${result.summaryKey}'),
            style: AppTextStyles.body.copyWith(fontSize: 14, height: 1.5),
          ),
        ),
      ],
    ),
  );
}

class _InviteCard extends StatelessWidget {
  const _InviteCard();

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: CustomPaint(
      painter: DashedBorderPainter(
        color: AppColors.gold.withValues(alpha: 0.5),
      ),
      child: Material(
        color: const Color(0xEB120F24),
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          // TODO(backend): create an invite link (needs auth + friend API).
          onTap: () => ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(context.tr(LocaleKeys.cosmosCompatInviteSoon)),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              spacing: AppSpacing.sm,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: AppColors.gold,
                    shape: BoxShape.circle,
                  ),
                  child: const AppIcon(
                    CosmosIcons.userPlus,
                    size: 20,
                    strokeWidth: 2,
                    color: AppColors.bgBase,
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 2,
                    children: [
                      Text(
                        context.tr(LocaleKeys.cosmosCompatInviteTitle),
                        style: AppTextStyles.titleSmall.copyWith(fontSize: 14),
                      ),
                      Text(
                        context.tr(LocaleKeys.cosmosCompatInviteSub),
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
