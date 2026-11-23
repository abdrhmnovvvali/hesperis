import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/base/cubit/base_cubit.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_decorations.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/constants/locale_keys.dart';
import '../../../core/extensions/context_extensions.dart';
import '../../../core/extensions/zodiac_l10n.dart';
import '../../../cubits/insight/insight_cubit.dart';
import '../../../cubits/insight/insight_result_cubit.dart';
import '../../../data/models/insight/insight_model.dart';
import '../../../data/models/insight/insight_request.dart';
import '../../../router/app_router.dart';
import '../../widgets/background/hesperis_scaffold.dart';
import '../../widgets/buttons/hesperis_button.dart';
import '../../widgets/feedback/ai_writing_view.dart';
import '../../widgets/feedback/unlock_sheet.dart';
import '../../widgets/navigation/hesperis_app_bar.dart';
import 'widgets/insight_unlock_sheet.dart';

/// One AI insight (dream, natal chart, compatibility, numerology): creates
/// it, asks to unlock it when needed, shows the "being written" state and
/// then the text.
class InsightPage extends StatefulWidget {
  const InsightPage({super.key});

  @override
  State<InsightPage> createState() => _InsightPageState();
}

class _InsightPageState extends State<InsightPage> {
  late final _insight = context.read<InsightCubit>();
  late final _result = context.read<InsightResultCubit>();

  /// The sheet opens by itself only once; later via the "Unlock" button.
  bool _sheetShown = false;

  @override
  void initState() {
    super.initState();
    if (!_result.showCached()) _insight.load();
  }

  void _onInsight(BuildContext context, BaseState<InsightModel> state) {
    if (state is! Success<InsightModel>) return;
    final insight = state.data;
    if (insight.unlocked) {
      if (_result.state is Initial) _result.load(insight.id);
    } else if (!_sheetShown) {
      _sheetShown = true;
      _unlock(insight);
    }
  }

  Future<void> _unlock(InsightModel insight) async {
    final result = await showInsightUnlockSheet(context, insight);
    if (!mounted) return;
    _insight.replace(result.insight);
    if (result.premiumRequested && !result.insight.unlocked) {
      await context.push(AppRoutes.premium);
      if (!mounted) return;
      // The server decides premium; re-read the unlock state.
      await _insight.load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final request = _insight.args.request;
    final insightState = context.watch<InsightCubit>().state;
    final resultState = context.watch<InsightResultCubit>().state;
    final writing = AiWritingView(
      key: const ValueKey('writing'),
      steps: [_writingKey(request.kind), ..._writingSteps],
    );

    return BlocListener<InsightCubit, BaseState<InsightModel>>(
      listener: _onInsight,
      child: HesperisScaffold(
        density: 60,
        appBar: HesperisAppBar(
          title: context.tr(_titleKey(request.kind)),
          eyebrow: _eyebrow(context, request),
        ),
        body: AnimatedSwitcher(
          duration: const Duration(milliseconds: 400),
          child: switch (resultState) {
            Success<InsightResultModel>(:final data) => _ResultBody(
              key: const ValueKey('body'),
              request: request,
              result: data,
              free: _insight.data?.unlockedBy == InsightUnlockSource.free,
            ),
            Failure<InsightResultModel>(:final failure) => _ErrorBody(
              key: const ValueKey('error'),
              message: failure.message ?? context.tr(failure.messageKey),
              onRetry: _retryResult,
            ),
            NetworkFailure<InsightResultModel>(:final failure) => _ErrorBody(
              key: const ValueKey('offline'),
              message: context.tr(failure.messageKey),
              onRetry: _retryResult,
            ),
            Loading<InsightResultModel>() => writing,
            _ => switch (insightState) {
              Failure<InsightModel>(:final failure) => _ErrorBody(
                key: const ValueKey('create-error'),
                message: failure.message ?? context.tr(failure.messageKey),
                onRetry: _insight.load,
              ),
              NetworkFailure<InsightModel>(:final failure) => _ErrorBody(
                key: const ValueKey('create-offline'),
                message: context.tr(failure.messageKey),
                onRetry: _insight.load,
              ),
              Success<InsightModel>(:final data) when !data.unlocked =>
                _LockedBody(
                  key: const ValueKey('locked'),
                  onUnlock: () => _unlock(data),
                ),
              _ => writing,
            },
          },
        ),
      ),
    );
  }

  void _retryResult() {
    final insight = _insight.data;
    if (insight == null) {
      _insight.load();
    } else {
      _result.load(insight.id);
    }
  }

  static const _writingSteps = [
    LocaleKeys.insightsWriting2,
    LocaleKeys.insightsWriting3,
  ];

  static String _writingKey(InsightKind kind) => switch (kind) {
    InsightKind.dream => LocaleKeys.insightsWritingDream,
    InsightKind.natal => LocaleKeys.insightsWritingNatal,
    InsightKind.compatibility => LocaleKeys.insightsWritingCompatibility,
    InsightKind.numerology => LocaleKeys.insightsWritingNumerology,
  };

  static String _titleKey(InsightKind kind) => switch (kind) {
    InsightKind.dream => LocaleKeys.insightsTitleDream,
    InsightKind.natal => LocaleKeys.insightsTitleNatal,
    InsightKind.compatibility => LocaleKeys.insightsTitleCompatibility,
    InsightKind.numerology => LocaleKeys.insightsTitleNumerology,
  };

  static String _eyebrow(BuildContext context, InsightRequest request) =>
      switch (request) {
        CompatibilityInsightRequest(:final sign, :final partnerSign) =>
          '${sign.label(context)} · ${partnerSign.label(context)}',
        _ => context.tr(LocaleKeys.insightsEyebrow),
      };
}

class _ErrorBody extends StatelessWidget {
  const _ErrorBody({required this.message, required this.onRetry, super.key});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.lg,
        children: [
          Semantics(
            liveRegion: true,
            child: Text(
              message,
              textAlign: TextAlign.center,
              style: AppTextStyles.body.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),
          HesperisButton.tonal(
            label: context.tr(LocaleKeys.retry),
            onPressed: onRetry,
            expand: false,
          ),
        ],
      ),
    ),
  );
}

/// Still locked after the sheet was closed: a way back into it.
class _LockedBody extends StatelessWidget {
  const _LockedBody({required this.onUnlock, super.key});

  final VoidCallback onUnlock;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const UnlockEmblem(),
          const SizedBox(height: AppSpacing.lg),
          Semantics(
            header: true,
            child: Text(
              context.tr(LocaleKeys.insightsLockedTitle),
              textAlign: TextAlign.center,
              style: AppTextStyles.h2,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            context.tr(LocaleKeys.insightsLockedBody),
            textAlign: TextAlign.center,
            style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.lg),
          HesperisButton(
            label: context.tr(LocaleKeys.insightsUnlockButton),
            onPressed: onUnlock,
          ),
        ],
      ),
    ),
  );
}

class _ResultBody extends StatelessWidget {
  const _ResultBody({
    required this.request,
    required this.result,
    required this.free,
    super.key,
  });

  final InsightRequest request;
  final InsightResultModel result;

  /// Opened with the free dream interpretation of the day.
  final bool free;

  @override
  Widget build(BuildContext context) {
    final request = this.request;
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        4,
        AppSpacing.page,
        AppSpacing.xxl,
      ),
      children: [
        if (free) ...[
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: AppColors.surface3,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                context.tr(LocaleKeys.insightsFreeToday),
                style: const TextStyle(fontSize: 12, color: AppColors.lavender),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        if (request is DreamInsightRequest) ...[
          Text(
            '“${request.cleanText}”',
            maxLines: 4,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.quote.copyWith(
              fontSize: 17,
              color: AppColors.lavender,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        if (result.title.isNotEmpty) ...[
          Semantics(
            header: true,
            child: Text(
              result.title,
              textAlign: TextAlign.center,
              style: AppTextStyles.h2,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        _Section(
          label: context.tr(LocaleKeys.insightsSummary),
          hero: true,
          child: Text(
            result.summary,
            style: AppTextStyles.quote.copyWith(
              fontStyle: FontStyle.normal,
              fontSize: 19,
              height: 1.4,
            ),
          ),
        ),
        for (final section in result.sections) ...[
          const SizedBox(height: 14),
          _Section(
            heading: section.heading,
            child: Text(section.body, style: _bodyStyle),
          ),
        ],
        if (result.advice.isNotEmpty) ...[
          const SizedBox(height: 14),
          _Section(
            label: context.tr(LocaleKeys.insightsAdvice),
            hero: true,
            child: Text(
              result.advice,
              style: AppTextStyles.quote.copyWith(fontSize: 18, height: 1.4),
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        Text(
          context.tr(LocaleKeys.insightsAiNote),
          textAlign: TextAlign.center,
          style: AppTextStyles.bodySmall.copyWith(
            color: AppColors.textTertiary,
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}

final _bodyStyle = AppTextStyles.body.copyWith(fontSize: 15, height: 1.6);

/// A card with an overline [label] or a serif [heading] above its text.
class _Section extends StatelessWidget {
  const _Section({
    required this.child,
    this.label,
    this.heading,
    this.hero = false,
  });

  final String? label;
  final String? heading;
  final Widget child;
  final bool hero;

  @override
  Widget build(BuildContext context) {
    final label = this.label;
    final heading = this.heading;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: hero
          ? AppDecorations.heroCard.copyWith(
              borderRadius: BorderRadius.circular(AppRadii.lg),
            )
          : BoxDecoration(
              color: AppColors.surface1.withValues(alpha: 0.92),
              borderRadius: BorderRadius.circular(AppRadii.lg),
              border: Border.all(color: AppColors.lineSubtle),
            ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.xs,
        children: [
          if (label != null)
            Semantics(
              header: true,
              child: Text(
                label.toUpperCase(),
                style: AppTextStyles.overline.copyWith(letterSpacing: 2),
              ),
            ),
          if (heading != null && heading.isNotEmpty)
            Semantics(
              header: true,
              child: Text(heading, style: AppTextStyles.h3),
            ),
          child,
        ],
      ),
    );
  }
}
