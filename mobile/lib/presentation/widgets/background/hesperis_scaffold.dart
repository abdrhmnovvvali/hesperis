import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import 'star_background.dart';

/// Every Hesperis screen: star background + optional app bar + safe body.
class HesperisScaffold extends StatelessWidget {
  const HesperisScaffold({
    required this.body,
    super.key,
    this.appBar,
    this.bottom,
    this.glow = StarGlow.top,
    this.density = 50,
    this.background = AppColors.bgBase,
    this.floatingActionButton,
  });

  final Widget body;
  final Widget? appBar;
  final Widget? bottom;
  final StarGlow glow;
  final int density;
  final Color background;
  final Widget? floatingActionButton;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      floatingActionButton: floatingActionButton,
      body: Stack(
        children: [
          Positioned.fill(
            child: StarBackground(
              glow: glow,
              density: density,
              color: background,
            ),
          ),
          SafeArea(
            bottom: bottom == null,
            child: Column(
              children: [
                ?appBar,
                Expanded(child: body),
                ?bottom,
              ],
            ),
          ),
        ],
      ),
    );
  }
}
