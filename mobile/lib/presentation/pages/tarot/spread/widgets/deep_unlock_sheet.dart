import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/constants/locale_keys.dart';
import '../../../../../core/di/locator.dart';
import '../../../../../core/extensions/context_extensions.dart';
import '../../../../../cubits/tarot/deep/deep_unlock_cubit.dart';
import '../../../../../data/models/tarot_reading/tarot_reading_model.dart';
import '../../../../widgets/feedback/unlock_sheet.dart';

/// What the unlock sheet ended with.
class DeepUnlockSheetResult {
  const DeepUnlockSheetResult({
    required this.reading,
    this.premiumRequested = false,
  });

  /// Latest server copy (progress may have changed while it was open).
  final TarotReadingModel reading;

  /// "Premium-a keç" was tapped.
  final bool premiumRequested;
}

/// Locked deep reading: 3 rewarded videos for this reading, or Premium.
/// Closes by itself once the server reports the reading unlocked.
Future<DeepUnlockSheetResult> showDeepUnlockSheet(
  BuildContext context,
  TarotReadingModel reading,
) async {
  final cubit = locator<DeepUnlockCubit>(param1: reading)..refresh();
  final premium = await showUnlockModal<bool>(
    context,
    (_) => BlocProvider.value(value: cubit, child: const _DeepUnlockSheet()),
  );
  final latest = cubit.state.reading;
  await cubit.close();
  return DeepUnlockSheetResult(
    reading: latest,
    premiumRequested: premium ?? false,
  );
}

class _DeepUnlockSheet extends StatelessWidget {
  const _DeepUnlockSheet();

  static String _errorKey(DeepUnlockError error) => switch (error) {
    DeepUnlockError.noAd => LocaleKeys.tarotDeepErrNoAd,
    DeepUnlockError.dismissed => LocaleKeys.tarotDeepErrDismissed,
    DeepUnlockError.notVerified => LocaleKeys.tarotDeepErrNotVerified,
    DeepUnlockError.generic => LocaleKeys.errorGeneric,
  };

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<DeepUnlockCubit, DeepUnlockState>(
      listenWhen: (prev, next) => !prev.unlocked && next.unlocked,
      listener: (context, state) async {
        // Let the third dot fill before the reading opens.
        await Future<void>.delayed(const Duration(milliseconds: 450));
        if (context.mounted) Navigator.of(context).pop(false);
      },
      builder: (context, state) {
        final cubit = context.read<DeepUnlockCubit>();
        final error = state.error;
        final counts = {
          'n': '${state.nextVideo}',
          'total': '${state.required}',
        };
        return PopScope(
          canPop: !state.watching,
          child: UnlockSheetBody(
            title: context.tr(LocaleKeys.tarotDeepUnlockTitle),
            body: context.tr(LocaleKeys.tarotDeepUnlockBody),
            note: context.tr(LocaleKeys.tarotDeepUnlockNote),
            watchLabel: context.tr(LocaleKeys.tarotDeepWatch).fill(counts),
            premiumLabel: context.tr(LocaleKeys.tarotDeepGoPremium),
            progressLabel: context.tr(LocaleKeys.tarotDeepProgress).fill({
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
