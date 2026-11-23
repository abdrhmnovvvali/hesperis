import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../data/data_sources/local/me/me_content.dart';
import '../../../widgets/app_icon.dart';
import 'me_icons.dart';

int shadowTopicCount() => shadowTopics.length;

String shadowTopicTitle(int index, String languageCode) =>
    shadowTopics[index].title.of(languageCode);

/// Circle with a softly filled right half (Shadow work).
const Widget shadowIconWidget = SizedBox.square(
  dimension: 24,
  child: Stack(
    children: [
      AppIcon(MeIcons.shadow, color: Color(0x4DC9B8F0), filled: true),
      AppIcon(MeIcons.shadow, color: AppColors.lavender, strokeWidth: 1.6),
    ],
  ),
);

const Widget testIconWidget = AppIcon(
  MeIcons.flask,
  color: AppColors.gold,
  strokeWidth: 1.6,
);

/// Half-width tool card on the Me tab (Shadow work, Testlər).
class MeToolTile extends StatelessWidget {
  const MeToolTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    super.key,
    this.highlighted = false,
  });

  final Widget icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
      side: BorderSide(
        color: highlighted ? AppColors.line : AppColors.lineSubtle,
      ),
    );
    return Semantics(
      button: true,
      label: '$title, $subtitle',
      excludeSemantics: true,
      child: Material(
        // Ink paints on the nearest Material; without this it would land
        // on the Scaffold underneath the star background.
        type: MaterialType.transparency,
        child: Ink(
          decoration: ShapeDecoration(
            shape: shape,
            color: highlighted ? null : const Color(0xEB120F24),
            gradient: highlighted
                ? const LinearGradient(
                    begin: Alignment(-0.35, -1),
                    end: Alignment(0.35, 1),
                    colors: [Color(0xFF1A1530), Color(0xFF0F0C1F)],
                  )
                : null,
          ),
          child: InkWell(
            customBorder: shape,
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpacing.xs,
                children: [
                  icon,
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
