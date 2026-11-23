import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/base/cubit/base_cubit.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_decorations.dart';
import '../../../core/constants/app_icons.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/constants/locale_keys.dart';
import '../../../core/extensions/context_extensions.dart';
import '../../../cubits/me/overview/me_overview_cubit.dart';
import '../../../data/models/local/journal_entry_model.dart';
import '../../../router/app_router.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/background/hesperis_scaffold.dart';
import '../../widgets/feedback/state_views.dart';
import '../../widgets/inputs/select_chip.dart';
import '../../widgets/navigation/hesperis_tab_bar.dart';
import 'widgets/journal_entry_tile.dart';
import 'widgets/me_formatters.dart';
import 'widgets/me_tiles.dart';
import 'widgets/mood_moon_card.dart';
import 'widgets/profile_header.dart';

/// Root of the Me tab: profile, mood & Moon chart, tools, private journal.
class MePage extends StatefulWidget {
  const MePage({super.key});

  @override
  State<MePage> createState() => _MePageState();
}

class _MePageState extends State<MePage> {
  GoRouter? _router;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final router = GoRouter.maybeOf(context);
    if (router != _router) {
      _router?.routerDelegate.removeListener(_onRouteChanged);
      _router = router?..routerDelegate.addListener(_onRouteChanged);
    }
  }

  @override
  void dispose() {
    _router?.routerDelegate.removeListener(_onRouteChanged);
    super.dispose();
  }

  /// Reload whenever the user lands back on /me (after editing, or after
  /// another tab wrote a journal entry / mood).
  void _onRouteChanged() {
    final path = _router?.routerDelegate.currentConfiguration.uri.path;
    if (path == AppRoutes.me && mounted) {
      context.read<MeOverviewCubit>().load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset =
        kTabBarHeight + MediaQuery.viewPaddingOf(context).bottom;
    return HesperisScaffold(
      bottom: const SizedBox.shrink(),
      body: Stack(
        children: [
          Positioned.fill(
            child: BlocBuilder<MeOverviewCubit, BaseState<MeOverview>>(
              builder: (context, state) => switch (state) {
                Success(:final data) => _Content(
                  data: data,
                  bottomPadding: bottomInset + 72,
                ),
                Failure() => Center(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.page),
                    child: ErrorView(
                      onRetry: context.read<MeOverviewCubit>().load,
                    ),
                  ),
                ),
                _ => const Padding(
                  padding: EdgeInsets.all(AppSpacing.page),
                  child: Column(
                    spacing: AppSpacing.md,
                    children: [SkeletonCard(lines: 1), SkeletonCard()],
                  ),
                ),
              },
            ),
          ),
          Positioned(
            right: AppSpacing.page,
            bottom: bottomInset + AppSpacing.md,
            child: _NewEntryFab(
              onTap: () => context.push(AppRoutes.meJournalNew),
            ),
          ),
        ],
      ),
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({required this.data, required this.bottomPadding});

  final MeOverview data;
  final double bottomPadding;

  @override
  Widget build(BuildContext context) {
    final shadow = data.shadow;
    final topicIndex = shadow.allDone ? null : shadow.currentTopic;
    final lang = Localizations.localeOf(context).languageCode;
    return ListView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.xs,
        AppSpacing.page,
        bottomPadding,
      ),
      children: [
        ProfileHeader(
          profile: data.profile,
          moonSign: data.moonSign,
          risingSign: data.risingSign,
          onSettings: () => context.push(AppRoutes.meSettings),
        ),
        const SizedBox(height: 14),
        MoodMoonCard(week: data.week, insight: data.insight),
        const SizedBox(height: 14),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 10,
            children: [
              Expanded(
                child: MeToolTile(
                  icon: shadowIconWidget,
                  title: context.tr(LocaleKeys.meShadowTitle),
                  subtitle: topicIndex == null
                      ? context.tr(LocaleKeys.meShadowAllDone)
                      : context.tr(LocaleKeys.meShadowProgress).fill({
                          'n': '${topicIndex + 1}',
                          'total': '${shadowTopicCount()}',
                          'topic': shadowTopicTitle(topicIndex, lang),
                        }),
                  highlighted: true,
                  onTap: () => context.push(AppRoutes.meShadow),
                ),
              ),
              Expanded(
                child: MeToolTile(
                  icon: testIconWidget,
                  title: context.tr(LocaleKeys.meTestsTitle),
                  subtitle: data.loveResult == null
                      ? context.tr(LocaleKeys.meTestsNew)
                      : context.tr(LocaleKeys.meTestsResult).fill({
                          'result': data.loveResult!.dominant.label(context),
                        }),
                  onTap: () => context.push(AppRoutes.meTest),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        const _JournalHeader(),
        const SizedBox(height: AppSpacing.xs),
        BlocBuilder<JournalFilterCubit, JournalType?>(
          builder: (context, filter) {
            final entries = data.filtered(filter);
            final now = DateTime.now();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.xs,
              children: [
                _Filters(selected: filter),
                if (entries.isEmpty)
                  EmptyState(
                    title: context.tr(LocaleKeys.meJournalEmptyTitle),
                    message: context.tr(LocaleKeys.meJournalEmptyBody),
                  )
                else
                  for (final e in entries)
                    JournalEntryTile(
                      entry: e,
                      date: MeFormat.relative(context, e.createdAt, now),
                      onTap: () => context.push(AppRoutes.meJournalEntry(e.id)),
                    ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _JournalHeader extends StatelessWidget {
  const _JournalHeader();

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Semantics(
          header: true,
          child: Text(
            context.tr(LocaleKeys.meJournalTitle),
            style: AppTextStyles.title,
          ),
        ),
      ),
      const AppIcon(AppIcons.lock, size: 12, color: AppColors.textSecondary),
      const SizedBox(width: 5),
      Text(
        context.tr(LocaleKeys.meJournalPrivate),
        style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
      ),
    ],
  );
}

class _Filters extends StatelessWidget {
  const _Filters({required this.selected});

  final JournalType? selected;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<JournalFilterCubit>();
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      child: Row(
        spacing: 6,
        children: [
          SelectChip(
            label: context.tr(LocaleKeys.meFilterAll),
            selected: selected == null,
            height: AppSizes.minTouch,
            onTap: () => cubit.select(null),
          ),
          for (final t in JournalType.values)
            SelectChip(
              label: t.label(context),
              selected: selected == t,
              height: AppSizes.minTouch,
              onTap: () => cubit.select(t),
            ),
        ],
      ),
    );
  }
}

class _NewEntryFab extends StatelessWidget {
  const _NewEntryFab({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: context.tr(LocaleKeys.meNewEntry),
    excludeSemantics: true,
    child: DecoratedBox(
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: AppShadows.primaryButton,
      ),
      child: Material(
        color: AppColors.gold,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: const SizedBox.square(
            dimension: 56,
            child: Center(
              child: AppIcon(
                AppIcons.plus,
                color: AppColors.bgBase,
                strokeWidth: 2.2,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
