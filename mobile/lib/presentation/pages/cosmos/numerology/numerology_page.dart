import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/base/cubit/base_cubit.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_decorations.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/constants/locale_keys.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../cubits/cosmos/numerology/numerology_cubit.dart';
import '../../../../cubits/cosmos/selection_cubit.dart';
import '../../../../cubits/insight/insight_args.dart';
import '../../../../data/models/insight/insight_request.dart';
import '../../../../data/data_sources/local/cosmos/numerology_content_data_source.dart';
import '../../../../data/models/cosmos/numerology_reading.dart';
import '../../../widgets/background/hesperis_scaffold.dart';
import '../../../widgets/feedback/state_views.dart';
import '../../../widgets/navigation/hesperis_app_bar.dart';
import '../../insight/widgets/insight_entry_card.dart';
import '../widgets/cosmos_widgets.dart';

/// Life path, personal numbers, strengths and angel numbers.
class NumerologyPage extends StatefulWidget {
  const NumerologyPage({super.key, this.scrollToAngels = false});

  /// Opened from the "Angel numbers" tile: scroll to that section.
  final bool scrollToAngels;

  @override
  State<NumerologyPage> createState() => _NumerologyPageState();
}

class _NumerologyPageState extends State<NumerologyPage> {
  final _angelsKey = GlobalKey();
  String? _lang;
  bool _scrolled = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final lang = Localizations.localeOf(context).languageCode;
    if (lang != _lang) {
      _lang = lang;
      context.read<NumerologyCubit>().load(lang);
    }
  }

  void _maybeScroll() {
    if (!widget.scrollToAngels || _scrolled) return;
    _scrolled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _angelsKey.currentContext;
      if (ctx != null && ctx.mounted) {
        Scrollable.ensureVisible(
          ctx,
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeOutCubic,
          alignment: 0.1,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<NumerologyCubit>();
    return HesperisScaffold(
      appBar: HesperisAppBar(
        title: context.tr(LocaleKeys.cosmosNumerologyTitle),
      ),
      body: cubit.profile == null
          ? const CosmosNoProfile()
          : BlocBuilder<NumerologyCubit, BaseState<NumerologyReading>>(
              builder: (context, state) {
                if (state is Success<NumerologyReading>) _maybeScroll();
                return switch (state) {
                  Success(:final data) => ListView(
                    padding: EdgeInsets.fromLTRB(
                      AppSpacing.page,
                      AppSpacing.xxs,
                      AppSpacing.page,
                      AppSpacing.xl + context.bottomPadding,
                    ),
                    children: [
                      _Hero(reading: data),
                      const SizedBox(height: 14),
                      _AiCard(birth: cubit.profile!.birthDate),
                      const SizedBox(height: 14),
                      _NumberTiles(reading: data),
                      const SizedBox(height: 14),
                      _Strengths(items: data.strengths),
                      const SizedBox(height: 14),
                      _AngelNumbers(key: _angelsKey, lang: _lang!),
                    ],
                  ),
                  Failure() || NetworkFailure() => Padding(
                    padding: const EdgeInsets.all(AppSpacing.page),
                    child: ErrorView(onRetry: () => cubit.load(_lang!)),
                  ),
                  _ => const Padding(
                    padding: EdgeInsets.all(AppSpacing.page),
                    child: SkeletonCard(),
                  ),
                };
              },
            ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.reading});

  final NumerologyReading reading;

  @override
  Widget build(BuildContext context) {
    final master = reading.lifePath.master;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: AppDecorations.heroCard,
      child: Row(
        spacing: 18,
        children: [
          Container(
            width: 92,
            height: 92,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.gold.withValues(alpha: 0.6)),
              gradient: RadialGradient(
                colors: [
                  AppColors.gold.withValues(alpha: 0.22),
                  AppColors.gold.withValues(alpha: 0),
                ],
                stops: const [0, 0.7],
              ),
            ),
            child: Text(
              '${reading.lifePath.number}',
              style: AppTextStyles.display.copyWith(
                fontSize: 56,
                height: 1,
                color: AppColors.gold,
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 4,
              children: [
                Text(
                  context.tr(LocaleKeys.cosmosLifePath).toUpperCase(),
                  style: AppTextStyles.overline.copyWith(letterSpacing: 2),
                ),
                Text(
                  reading.title,
                  style: AppTextStyles.h3.copyWith(fontSize: 24, height: 1.1),
                ),
                Text(
                  reading.breakdown,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                if (master != null)
                  Text(
                    context.tr(LocaleKeys.cosmosMasterNumber).fill({
                      'number': '$master',
                    }),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.gold,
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

/// "AI reading of your numbers" (life path, birthday, personal year).
class _AiCard extends StatelessWidget {
  const _AiCard({required this.birth});

  final DateTime birth;

  @override
  Widget build(BuildContext context) {
    final request = NumerologyInsightRequest.fromBirth(birth, DateTime.now());
    return InsightEntryCard(
      title: context.tr(LocaleKeys.insightsNumerologyCardTitle),
      subtitle: context.tr(LocaleKeys.insightsNumerologyCardSub).fill({
        'lp': '${request.lifePath}',
        'bd': '${request.birthday}',
        'py': '${request.personalYear}',
      }),
      onTap: () => openInsight(context, InsightArgs(request: request)),
    );
  }
}

class _NumberTiles extends StatelessWidget {
  const _NumberTiles({required this.reading});

  final NumerologyReading reading;

  @override
  Widget build(BuildContext context) {
    final tiles = [
      (
        reading.personalYear,
        LocaleKeys.cosmosPersonalYear,
        '${reading.year} · ${reading.personalYear.keyword}',
      ),
      (
        reading.birthday,
        LocaleKeys.cosmosBirthdayNumber,
        reading.birthday.keyword,
      ),
      (
        reading.personalDay,
        LocaleKeys.cosmosPersonalDay,
        reading.personalDay.keyword,
      ),
    ];
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.xs,
        children: [
          for (final t in tiles)
            Expanded(
              child: CosmosPanel(
                padding: const EdgeInsets.all(AppSpacing.sm),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 4,
                  children: [
                    Text(
                      '${t.$1.value}',
                      style: AppTextStyles.h2.copyWith(
                        fontSize: 30,
                        height: 1,
                        color: AppColors.gold,
                      ),
                    ),
                    Text(
                      context.tr(t.$2),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      t.$3,
                      style: const TextStyle(
                        fontSize: 11,
                        height: 1.35,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Strengths extends StatelessWidget {
  const _Strengths({required this.items});

  final List<String> items;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 6,
    children: [
      Semantics(
        header: true,
        child: Text(
          context.tr(LocaleKeys.cosmosStrengths),
          style: AppTextStyles.titleSmall,
        ),
      ),
      Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          for (final s in items)
            Container(
              height: 30,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.surface3,
                borderRadius: BorderRadius.circular(15),
              ),
              child: Text(
                s,
                style: const TextStyle(fontSize: 12, color: AppColors.lavender),
              ),
            ),
        ],
      ),
    ],
  );
}

class _AngelNumbers extends StatelessWidget {
  const _AngelNumbers({required this.lang, super.key});

  final String lang;

  @override
  Widget build(BuildContext context) {
    const numbers = NumerologyContentDataSource.angelNumbers;
    return BlocBuilder<SelectionCubit<int>, int>(
      builder: (context, selected) {
        final meaning = context.read<NumerologyCubit>().angel(selected, lang);
        return Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: const Color(0xEB120F24),
            borderRadius: BorderRadius.circular(AppRadii.lg),
            border: Border.all(color: AppColors.lineSubtle),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 10,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        context.tr(LocaleKeys.cosmosAngelTitle),
                        style: AppTextStyles.h3,
                      ),
                    ),
                  ),
                  Text(
                    context.tr(LocaleKeys.cosmosAngelHint),
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textTertiary,
                    ),
                  ),
                ],
              ),
              for (var row = 0; row < numbers.length; row += 4)
                Row(
                  spacing: 6,
                  children: [
                    for (final n in numbers.skip(row).take(4))
                      Expanded(
                        child: _AngelChip(number: n, selected: n == selected),
                      ),
                  ],
                ),
              Container(
                padding: const EdgeInsets.only(top: 10),
                decoration: const BoxDecoration(
                  border: Border(top: BorderSide(color: AppColors.surface3)),
                ),
                child: Semantics(
                  liveRegion: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 4,
                    children: [
                      Text(
                        '$selected · ${meaning.$1}',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.gold,
                        ),
                      ),
                      Text(
                        meaning.$2,
                        style: const TextStyle(
                          fontSize: 13,
                          height: 1.5,
                          color: AppColors.textBody,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _AngelChip extends StatelessWidget {
  const _AngelChip({required this.number, required this.selected});

  final int number;
  final bool selected;

  @override
  Widget build(BuildContext context) => Semantics(
    inMutuallyExclusiveGroup: true,
    checked: selected,
    button: true,
    child: Material(
      color: selected ? AppColors.surface3 : AppColors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: selected ? AppColors.gold : AppColors.line,
          width: selected ? 1.5 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => context.read<SelectionCubit<int>>().select(number),
        child: SizedBox(
          height: AppSizes.minTouch,
          child: Center(
            child: Text(
              '$number',
              style: AppTextStyles.h3.copyWith(
                fontSize: 19,
                height: 1,
                color: selected ? AppColors.gold : AppColors.lavender,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
