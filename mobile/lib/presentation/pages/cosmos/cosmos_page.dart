import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/astro/cosmos/planets.dart';
import '../../../core/astro/numerology.dart';
import '../../../core/astro/zodiac.dart';
import '../../../core/base/cubit/base_cubit.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_decorations.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/constants/locale_keys.dart';
import '../../../core/extensions/context_extensions.dart';
import '../../../core/extensions/zodiac_l10n.dart';
import '../../../cubits/cosmos/horoscope/cosmos_horoscope_cubit.dart';
import '../../../cubits/cosmos/selection_cubit.dart';
import '../../../data/models/content/horoscope_model.dart';
import '../../../router/app_router.dart';
import '../../widgets/background/hesperis_scaffold.dart';
import '../../widgets/cards/tool_tile.dart';
import '../../widgets/feedback/state_views.dart';
import '../../widgets/inputs/segmented_tabs.dart';
import '../../widgets/navigation/hesperis_tab_bar.dart';
import '../../widgets/progress/rating_bar.dart';
import 'widgets/cosmos_links.dart';
import 'widgets/cosmos_l10n.dart';
import 'widgets/cosmos_widgets.dart';
import 'widgets/transit_banner.dart';
import '../../../core/helpers/premium_access.dart';

/// Cosmos tab root: sign header, transit banner, period horoscope and the
/// astrology / numerology tools.
class CosmosPage extends StatefulWidget {
  const CosmosPage({super.key});

  @override
  State<CosmosPage> createState() => _CosmosPageState();
}

class _CosmosPageState extends State<CosmosPage> {
  String? _lang;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final lang = Localizations.localeOf(context).languageCode;
    if (lang != _lang) {
      _lang = lang;
      _load();
    }
  }

  void _load() => context.read<CosmosHoroscopeCubit>().load(
    context.read<SelectionCubit<HoroscopePeriod>>().state,
    _lang!,
  );

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<CosmosHoroscopeCubit>();
    final sign = cubit.sign;
    final bottom = max(context.bottomPadding, kTabBarHeight) + AppSpacing.md;

    return HesperisScaffold(
      density: 60,
      // The tab bar floats over the content; padding is added below.
      bottom: const SizedBox.shrink(),
      body: sign == null
          ? const CosmosNoProfile()
          : ListView(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.page,
                AppSpacing.xs,
                AppSpacing.page,
                bottom,
              ),
              children: [
                _SignHeader(sign: sign),
                const SizedBox(height: 14),
                const TransitBanner(),
                BlocBuilder<SelectionCubit<HoroscopePeriod>, HoroscopePeriod>(
                  builder: (context, period) => Semantics(
                    label: context.tr(LocaleKeys.cosmosPeriodSemantics),
                    container: true,
                    child: SegmentedTabs(
                      labels: [
                        for (final p in HoroscopePeriod.values)
                          p.label(context),
                      ],
                      selectedIndex: period.index,
                      onChanged: (i) {
                        context.read<SelectionCubit<HoroscopePeriod>>().select(
                          HoroscopePeriod.values[i],
                        );
                        _load();
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                BlocBuilder<CosmosHoroscopeCubit, BaseState<HoroscopeModel>>(
                  builder: (context, state) => AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    child: switch (state) {
                      Success(:final data) => _HoroscopeCard(
                        key: ValueKey(data.period),
                        model: data,
                      ),
                      Failure() ||
                      NetworkFailure() => ErrorView(onRetry: _load),
                      _ => const SkeletonCard(lines: 4),
                    },
                  ),
                ),
                const SizedBox(height: 14),
                _Tools(
                  lifePath: Numerology.lifePath(cubit.profile!.birthDate)
                      .number,
                ),
              ],
            ),
    );
  }
}

class _SignHeader extends StatelessWidget {
  const _SignHeader({required this.sign});

  final ZodiacSign sign;

  @override
  Widget build(BuildContext context) {
    final meta = [
      CosmosDates.signRange(context, sign),
      sign.element.label(context),
      Planet.rulerOf(sign).label(context),
    ].join(' · ');
    return Row(
      spacing: 14,
      children: [
        GlyphBadge(glyph: sign.glyph, glow: true),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 2,
            children: [
              Semantics(
                header: true,
                child: Text(
                  sign.label(context),
                  style: AppTextStyles.h1.copyWith(fontSize: 30, height: 1),
                ),
              ),
              Text(meta, style: AppTextStyles.bodySmall),
            ],
          ),
        ),
      ],
    );
  }
}

class _HoroscopeCard extends StatelessWidget {
  const _HoroscopeCard({required this.model, super.key});

  final HoroscopeModel model;

  @override
  Widget build(BuildContext context) {
    final ratings = [
      (LocaleKeys.cosmosRatingLove, model.love),
      (LocaleKeys.cosmosRatingCareer, model.career),
      (LocaleKeys.cosmosRatingHealth, model.health),
      (LocaleKeys.cosmosRatingEnergy, model.energy),
    ];
    return Semantics(
      button: true,
      hint: context.tr(LocaleKeys.cosmosOpenHoroscope),
      child: Material(
        color: AppColors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadii.xl),
          onTap: () => context.push(CosmosLinks.horoscope(model.period)),
          child: Ink(
            padding: const EdgeInsets.all(18),
            decoration: AppDecorations.heroCard,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 14,
              children: [
                Text(
                  model.summary,
                  style: AppTextStyles.h3.copyWith(fontSize: 19, height: 1.35),
                ),
                Column(
                  spacing: 10,
                  children: [
                    for (var i = 0; i < 4; i += 2)
                      Row(
                        spacing: AppSpacing.md,
                        children: [
                          for (final r in ratings.sublist(i, i + 2))
                            Expanded(
                              child: RatingBar(
                                label: context.tr(r.$1),
                                value: r.$2,
                              ),
                            ),
                        ],
                      ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.only(top: AppSpacing.sm),
                  decoration: const BoxDecoration(
                    border: Border(top: BorderSide(color: AppColors.line)),
                  ),
                  child: Row(
                    spacing: 6,
                    children: [
                      _Lucky(
                        label: context.tr(LocaleKeys.cosmosLuckyColor),
                        value: model.luckyColorName,
                        color: Color(model.luckyColor),
                      ),
                      _Lucky(
                        label: context.tr(LocaleKeys.cosmosLuckyNumber),
                        value: '${model.luckyNumber}',
                      ),
                      _Lucky(
                        label: context.tr(LocaleKeys.cosmosLuckyTime),
                        value: model.luckyTime,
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
  }
}

class _Lucky extends StatelessWidget {
  const _Lucky({required this.label, required this.value, this.color});

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 2,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: AppColors.textTertiary),
        ),
        Row(
          spacing: 6,
          children: [
            if (color != null)
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
            Flexible(
              child: Text(
                value,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textPrimary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

class _Tools extends StatelessWidget {
  const _Tools({required this.lifePath});

  final int lifePath;

  @override
  Widget build(BuildContext context) {
    final tiles = [
      ToolTile(
        mark: Planet.sun.glyph,
        title: context.tr(LocaleKeys.cosmosToolNatal),
        subtitle: context.tr(LocaleKeys.cosmosToolNatalSub),
        premium: !PremiumAccess.unlocked,
        onTap: () => context.push(AppRoutes.cosmosNatal),
      ),
      ToolTile(
        mark: '∞',
        title: context.tr(LocaleKeys.cosmosToolCompat),
        subtitle: context.tr(LocaleKeys.cosmosToolCompatSub),
        onTap: () => context.push(AppRoutes.cosmosCompatibility),
      ),
      ToolTile(
        mark: '$lifePath',
        title: context.tr(LocaleKeys.cosmosToolNumerology),
        subtitle: context.tr(LocaleKeys.cosmosToolNumerologySub),
        onTap: () => context.push(AppRoutes.cosmosNumerology),
      ),
      ToolTile(
        mark: '444',
        title: context.tr(LocaleKeys.cosmosToolAngel),
        subtitle: context.tr(LocaleKeys.cosmosToolAngelSub),
        onTap: () => context.push(CosmosLinks.angelNumbers),
      ),
    ];
    return Column(
      spacing: 10,
      children: [
        for (var i = 0; i < tiles.length; i += 2)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 10,
              children: [
                Expanded(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 98),
                    child: tiles[i],
                  ),
                ),
                Expanded(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 98),
                    child: tiles[i + 1],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
