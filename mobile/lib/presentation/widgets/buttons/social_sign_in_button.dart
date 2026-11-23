import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/constants/locale_keys.dart';
import '../../../core/extensions/context_extensions.dart';
import '../../../data/models/auth/social_auth_models.dart';

/// "Continue with Apple / Google". Same pill shape, height and type as
/// `HesperisButton` so both sit naturally in the app; the logos follow the
/// brand rules (Apple: white style on dark, Google: the standard "G" on a
/// neutral dark surface).
class SocialSignInButton extends StatelessWidget {
  const SocialSignInButton({
    required this.provider,
    required this.onPressed,
    super.key,
    this.loading = false,
  });

  final SocialProvider provider;
  final VoidCallback? onPressed;
  final bool loading;

  static const _logoSlot = 24.0;

  @override
  Widget build(BuildContext context) {
    final isApple = provider == SocialProvider.apple;
    final bg = isApple ? AppColors.appleButton : AppColors.surface3;
    final fg = isApple ? AppColors.appleButtonText : AppColors.textPrimary;
    final label = context.tr(
      isApple ? LocaleKeys.authContinueApple : LocaleKeys.authContinueGoogle,
    );
    final enabled = onPressed != null && !loading;

    final logo = isApple
        ? SizedBox(
            width: 17,
            height: 21,
            child: CustomPaint(painter: AppleLogoPainter(color: fg)),
          )
        : SvgPicture.asset('assets/icons/google_g.svg', width: 20, height: 20);

    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 150),
        // Dim the other button while one provider is signing in.
        opacity: onPressed == null && !loading ? 0.45 : 1,
        child: SizedBox(
          height: AppSizes.buttonPrimary,
          width: double.infinity,
          child: Material(
            color: bg,
            shape: StadiumBorder(
              side: isApple
                  ? BorderSide.none
                  : const BorderSide(color: AppColors.lineStrong),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: enabled ? onPressed : null,
              splashColor: (isApple ? AppColors.bgBase : AppColors.lavender)
                  .withValues(alpha: 0.12),
              highlightColor: (isApple ? AppColors.bgBase : AppColors.lavender)
                  .withValues(alpha: 0.06),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
                child: loading
                    ? Center(
                        child: SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: fg,
                          ),
                        ),
                      )
                    // Logo in a fixed leading slot, label centred: both
                    // buttons line up whatever the label length.
                    : Row(
                        children: [
                          SizedBox(
                            width: _logoSlot,
                            child: Center(child: logo),
                          ),
                          Expanded(
                            child: Text(
                              label,
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.button.copyWith(color: fg),
                            ),
                          ),
                          const SizedBox(width: _logoSlot),
                        ],
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
