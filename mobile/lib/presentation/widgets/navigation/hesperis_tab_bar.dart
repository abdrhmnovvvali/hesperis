import 'dart:ui';

import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_icons.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/constants/locale_keys.dart';
import '../../../core/extensions/context_extensions.dart';
import '../app_icon.dart';

/// Bottom navigation for the 5 main tabs (TabBar in the design).
class HesperisTabBar extends StatelessWidget {
  const HesperisTabBar({
    required this.currentIndex,
    required this.onTap,
    super.key,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;

  static const _tabs = [
    (LocaleKeys.tabToday, AppIcons.today),
    (LocaleKeys.tabCosmos, AppIcons.cosmos),
    (LocaleKeys.tabTarot, AppIcons.tarot),
    (LocaleKeys.tabRitual, AppIcons.ritual),
    (LocaleKeys.tabMe, AppIcons.me),
  ];

  @override
  Widget build(BuildContext context) {
    final bottomInset = context.bottomPadding;
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: DecoratedBox(
          decoration: const BoxDecoration(
            color: Color(0xF00F0C1E),
            border: Border(
              top: BorderSide(color: Color(0x40E6C98A), width: 0.5),
            ),
          ),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              6,
              6,
              6,
              bottomInset > 0 ? bottomInset : 12,
            ),
            child: Row(
              children: [
                for (var i = 0; i < _tabs.length; i++)
                  Expanded(
                    child: _TabItem(
                      label: context.tr(_tabs[i].$1),
                      icon: _tabs[i].$2,
                      selected: i == currentIndex,
                      onTap: () => onTap(i),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TabItem extends StatelessWidget {
  const _TabItem({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.gold : AppColors.textTertiary;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: InkResponse(
        onTap: onTap,
        radius: 32,
        child: SizedBox(
          height: 56,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                width: 4,
                height: 4,
                margin: const EdgeInsets.only(bottom: 3),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected ? AppColors.gold : AppColors.transparent,
                  boxShadow: selected
                      ? const [BoxShadow(color: AppColors.gold, blurRadius: 8)]
                      : null,
                ),
              ),
              AppIcon(icon, color: color, strokeWidth: 1.6),
              const SizedBox(height: 3),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Space the tab bar occupies, for bottom padding of scroll views.
const double kTabBarHeight = AppSizes.tabBar;
