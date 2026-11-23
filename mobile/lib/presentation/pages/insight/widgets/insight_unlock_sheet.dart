import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/locale_keys.dart';
import '../../../../core/di/locator.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../cubits/insight/insight_unlock_cubit.dart';
import '../../../../data/models/insight/insight_model.dart';
import '../../../widgets/feedback/unlock_sheet.dart';

/// What the insight unlock sheet ended with.
class InsightUnlockSheetResult {
  const InsightUnlockSheetResult({
    required this.insight,
    this.premiumRequested = false,
  });

  /// Latest server copy (progress may have changed while it was open).
  final InsightModel insight;

  /// "Open with Premium" was tapped.
  final bool premiumRequested;
}

/// Locked insight: 3 rewarded videos for this insight, or Premium.
/// Closes by itself once the server reports it unlocked.
Future<InsightUnlockSheetResult> showInsightUnlockSheet(
  BuildContext context,
  InsightModel insight,
) async {
  final cubit = locator<InsightUnlockCubit>(param1: insight)..refresh();
  final premium = await showUnlockModal<bool>(
    context,
    (_) => BlocProvider.value(value: cubit, child: const _InsightUnlockSheet()),
  );
  final latest = cubit.state.insight;
  await cubit.close();
  return InsightUnlockSheetResult(
    insight: latest,
    premiumRequested: premium ?? false,
  );
}

class _InsightUnlockSheet extends StatelessWidget {
  const _InsightUnlockSheet();

  static String _errorKey(InsightUnlockError error) => switch (error) {
    InsightUnlockError.noAd => LocaleKeys.insightsErrNoAd,
    InsightUnlockError.dismissed => LocaleKeys.insightsErrDismissed,
    InsightUnlockError.notVerified => LocaleKeys.insightsErrNotVerified,
    InsightUnlockError.generic => LocaleKeys.errorGeneric,
  };

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<InsightUnlockCubit, InsightUnlockState>(
      listenWhen: (prev, next) => !prev.unlocked && next.unlocked,
      listener: (context, state) async {
        // Let the third dot fill before the text loads.
        await Future<void>.delayed(const Duration(milliseconds: 450));
        if (context.mounted) Navigator.of(context).pop(false);
      },
      builder: (context, state) {
        final cubit = context.read<InsightUnlockCubit>();
        final error = state.error;
        return PopScope(
          canPop: !state.watching,
          child: UnlockSheetBody(
            title: context.tr(LocaleKeys.insightsUnlockTitle),
            body: context.tr(LocaleKeys.insightsUnlockBody),
            note: context.tr(LocaleKeys.insightsUnlockNote),
            watchLabel: context.tr(LocaleKeys.insightsWatch).fill({
              'n': '${state.nextVideo}',
              'total': '${state.required}',
            }),
            premiumLabel: context.tr(LocaleKeys.insightsGoPremium),
            progressLabel: context.tr(LocaleKeys.insightsProgress).fill({
              'n': '${state.watched}',
              'total': '${state.required}',
            }),
            watched: state.watched,
            total: state.required,
            watching: state.watching,
            unlocked: state.unlocked,
            error: error == null ? null : context.tr(_errorKey(error)),
            onWatch: cubit.watch,
            onPremium: () => Navigator.of(context).pop(true),
          ),
        );
      },
    );
  }
}
