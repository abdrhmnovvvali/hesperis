import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/constants/app_colors.dart';
import '../../../../../core/constants/app_decorations.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/constants/app_spacing.dart';
import '../../../../../core/constants/app_text_styles.dart';
import '../../../../../core/constants/locale_keys.dart';
import '../../../../../core/di/locator.dart';
import '../../../../../core/extensions/context_extensions.dart';
import '../../../../../cubits/tarot/deep/deep_unlock_cubit.dart';
import '../../../../../data/models/tarot_reading/tarot_reading_model.dart';
import '../../../../widgets/app_icon.dart';
import '../../../../widgets/buttons/hesperis_button.dart';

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
  final premium = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.surface1,
    barrierColor: AppColors.bgDeep.withValues(alpha: 0.7),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.xxl)),
      side: BorderSide(color: AppColors.line),
    ),
    showDragHandle: true,
    builder: (_) =>
        BlocProvider.value(value: cubit, child: const _DeepUnlockSheet()),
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
        return PopScope(
          canPop: !state.watching,
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.page,
              0,
              AppSpacing.page,
              AppSpacing.lg + MediaQuery.paddingOf(context).bottom,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const _Emblem(),
                const SizedBox(height: AppSpacing.lg),
                Semantics(
                  header: true,
                  child: Text(
                    context.tr(LocaleKeys.tarotDeepUnlockTitle),
                    textAlign: TextAlign.center,
                    style: AppTextStyles.h2,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  context.tr(LocaleKeys.tarotDeepUnlockBody),
                  textAlign: TextAlign.center,
                  style: AppTextStyles.body.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                _ProgressDots(watched: state.watched, total: state.required),
                AnimatedSize(
                  duration: const Duration(milliseconds: 200),
                  child: error == null
                      ? const SizedBox(width: double.infinity)
                      : Padding(
                          padding: const EdgeInsets.only(top: AppSpacing.sm),
                          child: Semantics(
                            liveRegion: true,
                            child: Text(
                              context.tr(_errorKey(error)),
                              textAlign: TextAlign.center,
                              style: AppTextStyles.bodySmall.copyWith(
                                color: AppColors.error,
                              ),
                            ),
                          ),
                        ),
                ),
                const SizedBox(height: AppSpacing.lg),
                HesperisButton(
                  label: context.tr(LocaleKeys.tarotDeepWatch).fill({
                    'n': '${state.nextVideo}',
                    'total': '${state.required}',
                  }),
                  loading: state.watching,
                  onPressed: state.unlocked ? null : cubit.watch,
                ),
                const SizedBox(height: AppSpacing.sm),
                HesperisButton.secondary(
                  label: context.tr(LocaleKeys.tarotDeepGoPremium),
                  icon: AppIcons.sparkle,
                  onPressed: state.watching
                      ? null
                      : () => Navigator.of(context).pop(true),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  context.tr(LocaleKeys.tarotDeepUnlockNote),
                  textAlign: TextAlign.center,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textTertiary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// 0/3 … 3/3 videos as gold dots.
class _ProgressDots extends StatelessWidget {
  const _ProgressDots({required this.watched, required this.total});

  final int watched;
  final int total;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: context.tr(LocaleKeys.tarotDeepProgress).fill({
        'n': '$watched',
        'total': '$total',
      }),
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.sm,
        children: [
          for (var i = 0; i < total; i++)
            AnimatedContainer(
              duration: const Duration(milliseconds: 350),
              curve: Curves.easeOutCubic,
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: i < watched ? AppColors.gold : AppColors.transparent,
                border: Border.all(
                  color: i < watched ? AppColors.gold : AppColors.line,
                  width: 1.5,
                ),
                boxShadow: i < watched ? AppShadows.goldGlow : null,
              ),
            ),
        ],
      ),
    );
  }
}

/// Lock in a softly glowing disc (same mark style as the sign-in sheet).
class _Emblem extends StatelessWidget {
  const _Emblem();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: AppGradients.heroCard,
        border: Border.all(color: AppColors.line),
        boxShadow: AppShadows.goldGlow,
      ),
      child: const Center(
        child: AppIcon(AppIcons.lock, size: 26, color: AppColors.gold),
      ),
    );
  }
}
