import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_icons.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/constants/locale_keys.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../cubits/onboarding/onboarding_cubit.dart';
import '../../../../router/app_router.dart';
import '../../../widgets/app_icon.dart';
import '../../../widgets/background/hesperis_scaffold.dart';
import '../../../widgets/background/star_background.dart';
import '../../../widgets/buttons/hesperis_button.dart';
import '../../../widgets/inputs/hesperis_switch.dart';
import '../../../widgets/text/accent_title.dart';
import '../widgets/onboarding_header.dart';

class NotifyPage extends StatelessWidget {
  const NotifyPage({super.key});

  /// [allow]: show the OS prompt and register for pushes. Either way the
  /// chosen reminders are saved and onboarding ends (also on refusal).
  Future<void> _finish(BuildContext context, {required bool allow}) async {
    await context.read<OnboardingCubit>().complete(allowNotifications: allow);
    if (context.mounted) context.go(AppRoutes.today);
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<OnboardingCubit>();
    final state = context.watch<OnboardingCubit>().state;
    final name = state.name.trim();

    final previews = [
      (
        LocaleKeys.notifPreview1Title,
        LocaleKeys.notifPreview1Body,
        context.tr(LocaleKeys.now),
      ),
      (
        LocaleKeys.notifPreview2Title,
        LocaleKeys.notifPreview2Body,
        context.tr(LocaleKeys.yesterday),
      ),
      (LocaleKeys.notifPreview3Title, LocaleKeys.notifPreview3Body, '21:30'),
    ];
    final toggles = [
      (
        NotificationPref.morning,
        LocaleKeys.notifMorning,
        LocaleKeys.notifMorningSub,
      ),
      (
        NotificationPref.evening,
        LocaleKeys.notifEvening,
        LocaleKeys.notifEveningSub,
      ),
      (NotificationPref.moon, LocaleKeys.notifMoon, LocaleKeys.notifMoonSub),
      (
        NotificationPref.retrograde,
        LocaleKeys.notifRetro,
        LocaleKeys.notifRetroSub,
      ),
    ];

    return HesperisScaffold(
      glow: StarGlow.center,
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
              children: [
                const OnboardingHeader(step: 4),
                const SizedBox(height: AppSpacing.md),
                for (final (i, p) in previews.indexed)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Opacity(
                      opacity: [1.0, 0.8, 0.55][i],
                      child: Transform.scale(
                        scale: [1.0, 0.97, 0.94][i],
                        child: _NotificationPreview(
                          title: context.tr(p.$1),
                          body: context.tr(p.$2).fill({'name': name}),
                          time: p.$3,
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: AppSpacing.xs),
                AccentTitle(
                  context.tr(LocaleKeys.notifyTitle),
                  style: AppTextStyles.h1.copyWith(height: 1.1),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  context.tr(LocaleKeys.notifySubtitle),
                  style: AppTextStyles.bodySmall.copyWith(fontSize: 14),
                ),
                const SizedBox(height: AppSpacing.md),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: const Color(0xE6120F24),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.lineSubtle),
                  ),
                  child: Column(
                    children: [
                      for (final (i, t) in toggles.indexed)
                        Container(
                          constraints: const BoxConstraints(minHeight: 56),
                          decoration: BoxDecoration(
                            border: i == 0
                                ? null
                                : const Border(
                                    top: BorderSide(color: AppColors.surface3),
                                  ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      context.tr(t.$2),
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    Text(
                                      context.tr(t.$3),
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              HesperisSwitch(
                                value: state.notifications.contains(t.$1),
                                semanticLabel: context.tr(t.$2),
                                onChanged: (_) =>
                                    cubit.toggleNotification(t.$1),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
            child: Column(
              children: [
                HesperisButton(
                  label: context.tr(LocaleKeys.allowNotifications),
                  loading: state.saving,
                  onPressed: () => _finish(context, allow: true),
                ),
                HesperisButton.ghost(
                  label: context.tr(LocaleKeys.later),
                  onPressed: state.saving
                      ? null
                      : () => _finish(context, allow: false),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NotificationPreview extends StatelessWidget {
  const _NotificationPreview({
    required this.title,
    required this.body,
    required this.time,
  });

  final String title;
  final String body;
  final String time;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    decoration: BoxDecoration(
      color: const Color(0xD91F1A3A),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: AppColors.line),
    ),
    child: Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: AppColors.bgBase,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.line),
          ),
          alignment: Alignment.center,
          child: const AppIcon(
            AppIcons.ritual,
            size: 18,
            color: AppColors.gold,
            filled: true,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    time,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
              Text(
                body,
                style: const TextStyle(fontSize: 13, color: AppColors.textBody),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
