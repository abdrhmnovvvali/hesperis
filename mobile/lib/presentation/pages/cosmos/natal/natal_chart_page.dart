import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/astro/cosmos/natal_chart.dart';
import '../../../../core/astro/zodiac.dart';
import '../../../../core/base/cubit/base_cubit.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_icons.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/constants/locale_keys.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/extensions/zodiac_l10n.dart';
import '../../../../cubits/cosmos/natal/natal_chart_cubit.dart';
import '../../../../cubits/cosmos/selection_cubit.dart';
import '../../../../cubits/insight/insight_args.dart';
import '../../../../data/models/insight/insight_request.dart';
import '../../../../router/app_router.dart';
import '../../../widgets/app_icon.dart';
import '../../../widgets/background/hesperis_scaffold.dart';
import '../../../widgets/cards/list_row_tile.dart';
import '../../../widgets/feedback/state_views.dart';
import '../../../widgets/inputs/segmented_tabs.dart';
import '../../../widgets/navigation/hesperis_app_bar.dart';
import '../../insight/widgets/insight_entry_card.dart';
import '../widgets/cosmos_l10n.dart';
import '../widgets/cosmos_widgets.dart';
import 'widgets/natal_wheel.dart';
import '../../../../core/helpers/premium_access.dart';

enum NatalTab { planets, houses, aspects }

/// Rows visible without Premium in each list.
const kFreeNatalRows = 2;

/// Row [i] needs Premium (never while Premium can't be bought).
bool _natalRowLocked(int i) => !PremiumAccess.unlocked && i >= kFreeNatalRows;

class NatalChartPage extends StatelessWidget {
  const NatalChartPage({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<NatalChartCubit>();
    final profile = cubit.profile;
    String two(int v) => v.toString().padLeft(2, '0');
    final eyebrow = profile == null
        ? null
        : '${profile.name} · ${two(profile.birthDate.day)}.'
              '${two(profile.birthDate.month)}.${profile.birthDate.year}';

    return HesperisScaffold(
      appBar: HesperisAppBar(
        title: context.tr(LocaleKeys.cosmosNatalTitle),
        eyebrow: eyebrow,
      ),
      body: profile == null
          ? const CosmosNoProfile()
          : BlocBuilder<NatalChartCubit, BaseState<NatalChart>>(
              builder: (context, state) => switch (state) {
                Success(:final data) => _Body(chart: data),
                Failure() || NetworkFailure() => Padding(
                  padding: const EdgeInsets.all(AppSpacing.page),
                  child: ErrorView(onRetry: cubit.load),
                ),
                _ => const Center(
                  child: CircularProgressIndicator(color: AppColors.gold),
                ),
              },
            ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.chart});

  final NatalChart chart;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SelectionCubit<NatalTab>, NatalTab>(
      builder: (context, tab) => ListView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.page,
          AppSpacing.xxs,
          AppSpacing.page,
          AppSpacing.xl + context.bottomPadding,
        ),
        children: [
          Center(
            child: LayoutBuilder(
              builder: (context, c) => NatalWheel(
                chart: chart,
                size: c.maxWidth < 300 ? c.maxWidth : 300,
                semanticLabel: context.tr(LocaleKeys.cosmosNatalSemantics),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            [
              context.tr(
                chart.exact
                    ? LocaleKeys.cosmosNatalPrecisionExact
                    : LocaleKeys.cosmosNatalPrecision,
              ),
              if (!chart.timeKnown)
                context.tr(LocaleKeys.cosmosNatalTimeUnknown),
            ].join(' '),
            style: const TextStyle(fontSize: 11, color: AppColors.textTertiary),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 14),
          _ElementBars(balance: chart.elementBalance),
          const SizedBox(height: 14),
          InsightEntryCard(
            title: context.tr(LocaleKeys.insightsNatalCardTitle),
            subtitle: context.tr(LocaleKeys.insightsNatalCardSub),
            onTap: () => openInsight(
              context,
              const InsightArgs(request: NatalInsightRequest()),
            ),
          ),
          const SizedBox(height: 14),
          Semantics(
            label: context.tr(LocaleKeys.cosmosNatalTabsSemantics),
            container: true,
            child: SegmentedTabs(
              labels: [
                context.tr(LocaleKeys.cosmosNatalTabPlanets),
                context.tr(LocaleKeys.cosmosNatalTabHouses),
                context.tr(LocaleKeys.cosmosNatalTabAspects),
              ],
              selectedIndex: tab.index,
              onChanged: (i) => context.read<SelectionCubit<NatalTab>>().select(
                NatalTab.values[i],
              ),
            ),
          ),
          const SizedBox(height: 14),
          ...switch (tab) {
            NatalTab.planets => _planetRows(context),
            NatalTab.houses => _houseRows(context),
            NatalTab.aspects => _aspectRows(context),
          },
        ],
      ),
    );
  }

  List<Widget> _planetRows(BuildContext context) => [
    for (final (i, p) in chart.positions.indexed)
      _Row(
        locked: _natalRowLocked(i),
        leading: GlyphBox(glyph: p.planet.glyph),
        title:
            '${p.planet.label(context)} · ${p.sign.label(context)} '
            '${p.degreeInSign}°',
        subtitle: [
          p.planet.theme(context),
          if (p.house != null)
            context.tr(LocaleKeys.cosmosNatalInHouse).fill({'n': '${p.house}'}),
          if (p.retrograde) context.tr(LocaleKeys.cosmosNatalRetro),
        ].join(' · '),
      ),
  ];

  /// Ascendant, midheaven and the 12 cusps; an explanation when the chart
  /// has no houses (offline, or birth time / place unknown).
  List<Widget> _houseRows(BuildContext context) {
    final houses = chart.houses;
    final asc = chart.ascendant;
    if (houses == null || asc == null) {
      return [
        _HousesPending(needsData: chart.exact || !_profileComplete(context)),
      ];
    }
    String at(ChartPoint p) => '${p.sign.label(context)} ${p.degreeInSign}°';
    final mc = chart.midheaven;
    final rows = <Widget Function(bool locked)>[
      (locked) => _Row(
        locked: locked,
        leading: GlyphBox(glyph: asc.sign.glyph),
        title: '${context.tr(LocaleKeys.cosmosNatalAscendant)} · ${at(asc)}',
        subtitle: context.tr(LocaleKeys.cosmosNatalAscendantTheme),
      ),
      if (mc != null)
        (locked) => _Row(
          locked: locked,
          leading: GlyphBox(glyph: mc.sign.glyph),
          title: '${context.tr(LocaleKeys.cosmosNatalMidheaven)} · ${at(mc)}',
          subtitle: context.tr(LocaleKeys.cosmosNatalMidheavenTheme),
        ),
      for (final (i, cusp) in houses.indexed)
        (locked) {
          final planets = chart.inHouse(i + 1);
          return _Row(
            locked: locked,
            leading: GlyphBox(glyph: cusp.sign.glyph),
            title:
                '${context.tr(LocaleKeys.cosmosNatalHouse).fill({'n': '${i + 1}'})}'
                ' · ${at(cusp)}',
            subtitle: planets.isEmpty
                ? context.tr(LocaleKeys.cosmosNatalHouseEmpty)
                : planets.map((p) => p.planet.label(context)).join(', '),
          );
        },
    ];
    return [for (final (i, row) in rows.indexed) row(_natalRowLocked(i))];
  }

  bool _profileComplete(BuildContext context) =>
      context.read<NatalChartCubit>().profile?.canComputeAscendant ?? false;

  List<Widget> _aspectRows(BuildContext context) {
    if (chart.aspects.isEmpty) {
      return [
        Text(
          context.tr(LocaleKeys.cosmosNatalNoAspects),
          style: AppTextStyles.bodySmall,
          textAlign: TextAlign.center,
        ),
      ];
    }
    return [
      for (final (i, a) in chart.aspects.indexed)
        _Row(
          locked: _natalRowLocked(i),
          leading: GlyphBox(
            glyph: a.type.symbol,
            glyphSize: 15,
            color: aspectColor(a.type),
          ),
          title: context.tr(LocaleKeys.cosmosAspectTitle).fill({
            'a': a.a.label(context),
            'aspect': a.type.label(context),
            'b': a.b.label(context),
          }),
          subtitle: '${a.type.theme(context)} · ${a.orb.toStringAsFixed(1)}°',
        ),
    ];
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.locked,
    required this.leading,
    required this.title,
    required this.subtitle,
  });

  final bool locked;
  final Widget leading;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Semantics(
      hint: locked ? context.tr(LocaleKeys.cosmosLocked) : null,
      child: ListRowTile(
        title: title,
        subtitle: subtitle,
        leading: leading,
        trailing: locked
            ? AppIcon(
                AppIcons.lock,
                size: 16,
                strokeWidth: 1.8,
                color: AppColors.textTertiary,
                semanticLabel: context.tr(LocaleKeys.cosmosLocked),
              )
            : const SizedBox.shrink(),
        onTap: locked ? () => context.push(AppRoutes.premium) : null,
      ),
    ),
  );
}

class _ElementBars extends StatelessWidget {
  const _ElementBars({required this.balance});

  final Map<ZodiacElement, int> balance;

  @override
  Widget build(BuildContext context) {
    final top = balance.values.fold<int>(1, (a, b) => a > b ? a : b);
    return Semantics(
      label: context.tr(LocaleKeys.cosmosElementBalance),
      container: true,
      child: Row(
        spacing: 6,
        children: [
          for (final e in ZodiacElement.values)
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 5,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          e.label(context),
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        '${balance[e]}%',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(2),
                    child: SizedBox(
                      height: 4,
                      child: Stack(
                        children: [
                          const Positioned.fill(
                            child: ColoredBox(color: AppColors.line),
                          ),
                          FractionallySizedBox(
                            widthFactor: balance[e]! / top,
                            child: const ColoredBox(
                              color: AppColors.gold,
                              child: SizedBox.expand(),
                            ),
                          ),
                        ],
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

class _HousesPending extends StatelessWidget {
  const _HousesPending({required this.needsData});

  /// True: birth time or place is missing. False: the chart is the
  /// on-device fallback (offline).
  final bool needsData;

  @override
  Widget build(BuildContext context) => CosmosPanel(
    padding: const EdgeInsets.all(AppSpacing.md),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.sm,
      children: [
        const GlyphBox(glyph: '↑', size: 40, radius: AppRadii.sm, serif: true),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              Text(
                context.tr(
                  needsData
                      ? LocaleKeys.cosmosNatalHousesNeedTitle
                      : LocaleKeys.cosmosNatalHousesTitle,
                ),
                style: AppTextStyles.titleSmall.copyWith(fontSize: 14),
              ),
              Text(
                context.tr(
                  needsData
                      ? LocaleKeys.cosmosNatalHousesNeedBody
                      : LocaleKeys.cosmosNatalHousesBody,
                ),
                style: AppTextStyles.bodySmall,
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
