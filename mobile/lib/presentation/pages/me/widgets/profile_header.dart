import 'package:flutter/material.dart';

import '../../../../core/astro/zodiac.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_icons.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/constants/locale_keys.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/extensions/zodiac_l10n.dart';
import '../../../../data/models/local/user_profile_local_model.dart';
import '../../../widgets/buttons/circle_icon_button.dart';

/// Avatar initial, name, Sun · Moon · Rising line and the settings button.
class ProfileHeader extends StatelessWidget {
  const ProfileHeader({
    required this.profile,
    required this.moonSign,
    required this.onSettings,
    super.key,
    this.risingSign,
  });

  final UserProfileLocalModel? profile;
  final ZodiacSign? moonSign;

  /// Null until the server chart is known (needs birth time and place).
  final ZodiacSign? risingSign;
  final VoidCallback onSettings;

  static const _sun = '☉︎';
  static const _moon = '☽︎';

  @override
  Widget build(BuildContext context) {
    final name = profile?.name.trim().isNotEmpty ?? false
        ? profile!.name.trim()
        : context.tr(LocaleKeys.meGuest);
    final sun = profile?.sunSign;
    const meta = TextStyle(fontSize: 12, color: AppColors.textSecondary);
    InlineSpan glyph(String g) => TextSpan(
      text: '$g ',
      style: AppTextStyles.glyph(12, color: AppColors.textSecondary),
    );
    return Row(
      spacing: 14,
      children: [
        ExcludeSemantics(
          child: Container(
            width: 58,
            height: 58,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const RadialGradient(
                colors: [Color(0xFF2A2150), AppColors.surface2],
              ),
              border: Border.all(color: AppColors.gold),
            ),
            child: Text(
              name.characters.first.toUpperCase(),
              style: AppTextStyles.h2.copyWith(
                fontSize: 28,
                color: AppColors.gold,
                height: 1,
              ),
            ),
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 2,
            children: [
              Semantics(
                header: true,
                child: Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.h2.copyWith(fontSize: 28, height: 1),
                ),
              ),
              if (sun != null)
                Text.rich(
                  TextSpan(
                    style: meta,
                    children: [
                      glyph(_sun),
                      TextSpan(text: sun.label(context)),
                      if (moonSign != null) ...[
                        const TextSpan(text: ' · '),
                        glyph(_moon),
                        TextSpan(text: moonSign!.label(context)),
                      ],
                      TextSpan(
                        text: ' · ↑ ${risingSign?.label(context) ?? '—'}',
                      ),
                    ],
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
            ],
          ),
        ),
        CircleIconButton(
          icon: AppIcons.settings,
          semanticLabel: context.tr(LocaleKeys.meSettingsTitle),
          onPressed: onSettings,
        ),
      ],
    );
  }
}
