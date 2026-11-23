import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/base/cubit/base_cubit.dart';
import '../../../../../core/constants/app_colors.dart';
import '../../../../../core/constants/app_decorations.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/constants/app_spacing.dart';
import '../../../../../core/constants/app_text_styles.dart';
import '../../../../../core/constants/locale_keys.dart';
import '../../../../../core/extensions/context_extensions.dart';
import '../../../../../cubits/auth/social_sign_in_cubit.dart';
import '../../../../../data/contracts/auth/auth_contract.dart';
import '../../../../../data/models/auth/social_auth_models.dart';
import '../../../../widgets/app_icon.dart';
import '../../../../widgets/buttons/social_sign_in_button.dart';

/// "Daxil ol" sheet. Resolves to [SignInOutcome.restored] or
/// [SignInOutcome.newAccount] once signed in, null if dismissed.
Future<SignInOutcome?> showSignInSheet(BuildContext context) {
  final cubit = context.read<SocialSignInCubit>();
  return showModalBottomSheet<SignInOutcome>(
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
        BlocProvider.value(value: cubit, child: const _SignInSheet()),
  );
}

class _SignInSheet extends StatelessWidget {
  const _SignInSheet();

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<SocialSignInCubit, BaseState<SignInOutcome>>(
      listener: (context, state) {
        if (state case Success(
          data: SignInOutcome.restored || SignInOutcome.newAccount,
        )) {
          Navigator.of(context).pop(state.data);
        }
      },
      builder: (context, state) {
        final cubit = context.read<SocialSignInCubit>();
        final busy = state is Loading;
        final errorKey = switch (state) {
          Success(data: SignInOutcome.failure) => LocaleKeys.authFailed,
          NetworkFailure(:final failure) => failure.messageKey,
          Failure() => LocaleKeys.authFailed,
          _ => null,
        };
        return PopScope(
          canPop: !busy,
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
                    context.tr(LocaleKeys.authSheetTitle),
                    textAlign: TextAlign.center,
                    style: AppTextStyles.h2,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  context.tr(LocaleKeys.authSheetBody),
                  textAlign: TextAlign.center,
                  style: AppTextStyles.body.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                for (final p in SocialProvider.values)
                  if (cubit.providers.contains(p))
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: SocialSignInButton(
                        provider: p,
                        loading: cubit.activeProvider == p,
                        onPressed: busy ? null : () => cubit.signIn(p),
                      ),
                    ),
                AnimatedSize(
                  duration: const Duration(milliseconds: 200),
                  child: errorKey == null
                      ? const SizedBox(width: double.infinity)
                      : Padding(
                          padding: const EdgeInsets.only(top: AppSpacing.xxs),
                          child: Semantics(
                            liveRegion: true,
                            child: Text(
                              context.tr(errorKey),
                              textAlign: TextAlign.center,
                              style: AppTextStyles.bodySmall.copyWith(
                                color: AppColors.error,
                              ),
                            ),
                          ),
                        ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text.rich(
                  TextSpan(
                    children: [
                      const WidgetSpan(
                        alignment: PlaceholderAlignment.middle,
                        child: Padding(
                          padding: EdgeInsets.only(right: 6),
                          child: AppIcon(
                            AppIcons.lock,
                            size: 13,
                            color: AppColors.textTertiary,
                          ),
                        ),
                      ),
                      TextSpan(text: context.tr(LocaleKeys.authSheetPrivacy)),
                    ],
                  ),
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

/// Gold crescent in a softly glowing disc, the app's sign-in mark.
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
        child: AppIcon(
          AppIcons.ritual,
          size: 28,
          color: AppColors.gold,
          filled: true,
        ),
      ),
    );
  }
}
