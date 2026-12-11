import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/astro/cosmos/planets.dart';
import '../../../../core/base/cubit/base_cubit.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/constants/locale_keys.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/extensions/zodiac_l10n.dart';
import '../../../../cubits/cosmos/horoscope/cosmos_horoscope_cubit.dart';
import '../../../../cubits/cosmos/selection_cubit.dart';
import '../../../../data/models/content/horoscope_model.dart';
import '../../../../router/app_router.dart';
import '../../../widgets/background/hesperis_scaffold.dart';
import '../../../widgets/feedback/state_views.dart';
import '../../../widgets/inputs/select_chip.dart';
import '../../../widgets/navigation/hesperis_app_bar.dart';
import '../../../widgets/progress/progress_ring.dart';
import '../widgets/cosmos_l10n.dart';
import '../widgets/cosmos_widgets.dart';
import '../../../../core/helpers/premium_access.dart';

/// Full horoscope for one period: category energy, do / avoid, transit.
class HoroscopeDetailPage extends StatefulWidget {
  const HoroscopeDetailPage({required this.period, super.key});

  final HoroscopePeriod period;

  @override
  State<HoroscopeDetailPage> createState() => _HoroscopeDetailPageState();
}

class _HoroscopeDetailPageState extends State<HoroscopeDetailPage> {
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

  void _load() =>
      context.read<CosmosHoroscopeCubit>().load(widget.period, _lang!);

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<CosmosHoroscopeCubit>();
    final sign = cubit.sign;
    return HesperisScaffold(
      appBar: HesperisAppBar(
        title: widget.period.title(context),
        eyebrow: sign == null
            ? null
            : '${sign.label(context)} · ${_dateLabel(context, cubit.today)}',
      ),
      body: sign == null
          ? const CosmosNoProfile()
          : BlocBuilder<CosmosHoroscopeCubit, BaseState<HoroscopeModel>>(
              builder: (context, state) => switch (state) {
                Success(:final data) => _Body(model: data),
                Failure(:final failure) => Padding(
                  padding: const EdgeInsets.all(AppSpacing.page),
                  child: ErrorView(
                    onRetry: _load,
                    message: failure.message ?? context.tr(failure.messageKey),
                  ),
                ),
                NetworkFailure() => Padding(
                  padding: const EdgeInsets.all(AppSpacing.page),
                  child: ErrorView(
                    onRetry: _load,
                    message: context.tr(LocaleKeys.horoscopeOffline),
                  ),
                ),
                _ => ListView(
                  padding: const EdgeInsets.all(AppSpacing.page),
                  children: const [
                    SkeletonCard(lines: 2),
                    SizedBox(height: AppSpacing.md),
                    SkeletonCard(lines: 5),
                  ],
                ),
              },
            ),
    );
  }

  String _dateLabel(BuildContext context, DateTime today) =>
      switch (widget.period) {
        HoroscopePeriod.day => CosmosDates.long(context, today),
        HoroscopePeriod.week => CosmosDates.range(
          context,
          today.subtract(Duration(days: today.weekday - 1)),
          today.add(Duration(days: 7 - today.weekday)),
        ),
        HoroscopePeriod.month => CosmosDates.range(
          context,
          DateTime(today.year, today.month),
          DateTime(today.year, today.month + 1, 0),
        ),
      };
}

class _Body extends StatelessWidget {
  const _Body({required this.model});

  final HoroscopeModel model;

  @override
  Widget build(BuildContext context) {
    final categories = HoroscopeCategory.values
        .where(model.sections.containsKey)
        .toList();
    return BlocBuilder<SelectionCubit<HoroscopeCategory>, HoroscopeCategory>(
      builder: (context, selected) {
        final section = model.sections[selected] ?? model.sections.values.first;
        final catLabel = selected.label(context);
        return ListView(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.xs,
            AppSpacing.page,
            AppSpacing.xl + context.bottomPadding,
          ),
          children: [
            Semantics(
              label: context.tr(LocaleKeys.cosmosCategorySemantics),
              container: true,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  spacing: 6,
                  children: [
                    for (final c in categories)
                      SizedBox(
                        height: AppSizes.minTouch,
                        child: Center(
                          child: SelectChip(
                            label: c.label(context),
                            selected: c == selected,
                            onTap: () => context
                                .read<SelectionCubit<HoroscopeCategory>>()
                                .select(c),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              spacing: AppSpacing.md,
              children: [
                ProgressRing(
                  progress: section.score / 100,
                  size: 76,
                  stroke: 5,
                  semanticLabel: context
                      .tr(LocaleKeys.cosmosScoreSemantics)
                      .fill({
                        'category': catLabel,
                        'score': '${section.score}',
                      }),
                  child: ExcludeSemantics(
                    child: Text(
                      '${section.score}',
                      style: AppTextStyles.h3.copyWith(height: 1),
                    ),
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 4,
                    children: [
                      Text(
                        context.tr(LocaleKeys.cosmosEnergyOf).fill({
                          'category': catLabel,
                        }).toUpperCase(),
                        style: AppTextStyles.overline.copyWith(
                          letterSpacing: 2,
                        ),
                      ),
                      Text(
                        section.headline,
                        style: AppTextStyles.h3.copyWith(height: 1.2),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Text(section.body, style: AppTextStyles.body.copyWith(height: 1.6)),
            const SizedBox(height: AppSpacing.md),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 10,
                children: [
                  Expanded(
                    child: _ListCard(
                      title: model.period.dos(context),
                      items: model.dos,
                      color: AppColors.success,
                    ),
                  ),
                  Expanded(
                    child: _ListCard(
                      title: context.tr(LocaleKeys.cosmosDonts),
                      items: model.donts,
                      color: AppColors.error,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            _TransitRow(model: model),
            if (PremiumAccess.purchasable) ...[
              const SizedBox(height: AppSpacing.xl),
              PremiumTeaserCard(
                title: context.tr(LocaleKeys.cosmosTeaserTitle),
                subtitle: context.tr(LocaleKeys.cosmosTeaserSub),
                onTap: () => context.push(AppRoutes.premium),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _ListCard extends StatelessWidget {
  const _ListCard({
    required this.title,
    required this.items,
    required this.color,
  });

  final String title;
  final List<String> items;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.07),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: color.withValues(alpha: 0.25)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.xs,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
        for (final item in items)
          Text(
            '· $item',
            style: const TextStyle(
              fontSize: 13,
              height: 1.35,
              color: AppColors.textBody,
            ),
          ),
      ],
    ),
  );
}

class _TransitRow extends StatelessWidget {
  const _TransitRow({required this.model});

  final HoroscopeModel model;

  /// Planet named in the (localized) transit title, for its glyph.
  Planet? _planet(BuildContext context) {
    final title = model.transitTitle.toLowerCase();
    for (final p in Planet.values) {
      if (title.contains(p.label(context).toLowerCase())) return p;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) => CosmosPanel(
    child: Row(
      spacing: AppSpacing.sm,
      children: [
        GlyphBox(
          glyph: (_planet(context) ?? Planet.sun).glyph,
          size: 40,
          radius: AppRadii.sm,
          glyphSize: 18,
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 2,
            children: [
              Text(
                model.period.transit(context),
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textTertiary,
                ),
              ),
              Text(
                model.transitTitle,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                model.transitBody,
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
  );
}
