import 'package:flutter/material.dart';

import '../../../core/constants/app_spacing.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/constants/locale_keys.dart';
import '../../../core/extensions/context_extensions.dart';
import '../background/hesperis_scaffold.dart';
import 'state_views.dart';

/// Temporary body for tabs whose screen isn't built yet.
class ComingSoonView extends StatelessWidget {
  const ComingSoonView({required this.titleKey, super.key});

  final String titleKey;

  @override
  Widget build(BuildContext context) {
    return HesperisScaffold(
      body: Padding(
        padding: const EdgeInsets.all(AppSpacing.page),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(context.tr(titleKey), style: AppTextStyles.h1),
            const Spacer(),
            Center(
              child: EmptyState(
                title: context.tr(LocaleKeys.comingSoon),
                message: '',
              ),
            ),
            const Spacer(),
          ],
        ),
      ),
    );
  }
}
