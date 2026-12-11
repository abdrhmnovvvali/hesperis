import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/base/cubit/base_cubit.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_icons.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/constants/locale_keys.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/helpers/configs.dart';
import '../../../../core/helpers/links.dart';
import '../../../../cubits/app/language/language_cubit.dart';
import '../../../../cubits/me/account_links/account_links_cubit.dart';
import '../../../../cubits/me/settings/me_settings_cubit.dart';
import '../../../../data/contracts/auth/auth_contract.dart';
import '../../../../data/models/auth/social_auth_models.dart';
import '../../../../router/app_router.dart';
import '../../../widgets/app_icon.dart';
import '../../../widgets/background/hesperis_scaffold.dart';
import '../../../widgets/background/star_background.dart';
import '../../../widgets/inputs/hesperis_switch.dart';
import '../../../widgets/inputs/segmented_tabs.dart';
import '../../../widgets/navigation/hesperis_app_bar.dart';
import '../widgets/me_dialogs.dart';
import '../widgets/me_formatters.dart';
import 'settings_sheets.dart';
import '../../../../core/helpers/premium_access.dart';

/// "0.1.0 (2)" from the installed build; empty until known (or in tests).
final Future<String> _appVersion = PackageInfo.fromPlatform()
    .then((i) => '${i.version} (${i.buildNumber})')
    .catchError((Object _) => '');

class MeSettingsPage extends StatelessWidget {
  const MeSettingsPage({super.key});

  Future<void> _deleteAccount(BuildContext context) async {
    final cubit = context.read<MeSettingsCubit>();
    final confirmed = await showMeConfirm(
      context,
      title: context.tr(LocaleKeys.meDeleteAccountTitle),
      message: context.tr(LocaleKeys.meDeleteAccountBody),
      confirmLabel: context.tr(LocaleKeys.meDeleteAccountConfirm),
      cancelLabel: context.tr(LocaleKeys.meCancel),
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    final ok = await cubit.deleteAccount();
    if (!context.mounted) return;
    if (ok) {
      context.go(AppRoutes.onboarding);
    } else {
      showMeSnack(context, context.tr(LocaleKeys.meDeleteFailed));
    }
  }

  /// OS prompt if still possible; otherwise (iOS after a refusal) explain
  /// where to turn notifications on.
  Future<void> _enablePush(BuildContext context) async {
    final granted = await context
        .read<MeSettingsCubit>()
        .requestPushPermission();
    if (!context.mounted) return;
    showMeSnack(
      context,
      context.tr(
        granted ? LocaleKeys.meNotifEnabled : LocaleKeys.meNotifSettingsHint,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<MeSettingsCubit, MeSettingsState>(
      builder: (context, state) {
        final cubit = context.read<MeSettingsCubit>();
        final profile = state.profile;
        final prefs = state.prefs;
        final birthValue = profile == null
            ? context.tr(LocaleKeys.meNoProfile)
            : [
                MeFormat.date(profile.birthDate),
                if (profile.birthPlace != null) profile.birthPlace!,
              ].join(' · ');
        return _PushPermissionRefresher(
          child: HesperisScaffold(
            glow: StarGlow.none,
            density: 30,
            appBar: HesperisAppBar(
              title: context.tr(LocaleKeys.meSettingsTitle),
            ),
            body: AbsorbPointer(
              absorbing: state.deleting,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.page,
                  AppSpacing.xxs,
                  AppSpacing.page,
                  AppSpacing.xl,
                ),
                children: [
                  if (PremiumAccess.purchasable) ...[
                    _PremiumCard(onTap: () => context.push(AppRoutes.premium)),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  _Group(
                    title: context.tr(LocaleKeys.meGroupProfile),
                    rows: [
                      _Row(
                        label: context.tr(LocaleKeys.meBirthData),
                        value: birthValue,
                        onTap: () async {
                          final updated = await showBirthSheet(
                            context,
                            profile,
                          );
                          if (updated == null) return;
                          await cubit.saveProfile(updated);
                          if (context.mounted) {
                            showMeSnack(
                              context,
                              context.tr(LocaleKeys.meProfileSaved),
                            );
                          }
                        },
                      ),
                      if (profile != null)
                        _Row(
                          label: context.tr(LocaleKeys.meInterests),
                          value: context.tr(LocaleKeys.meInterestsCount).fill({
                            'n': '${profile.interests.length}',
                          }),
                          onTap: () async {
                            final picked = await showInterestsSheet(
                              context,
                              profile.interests,
                            );
                            if (picked != null) {
                              await cubit.setInterests(picked);
                            }
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  const _AccountSection(),
                  const SizedBox(height: AppSpacing.md),
                  _Group(
                    title: context.tr(LocaleKeys.meGroupNotifications),
                    rows: [
                      if (!state.pushPermitted)
                        _Row(
                          label: context.tr(LocaleKeys.meNotifOff),
                          value: context.tr(LocaleKeys.meNotifTurnOn),
                          color: AppColors.gold,
                          onTap: () => _enablePush(context),
                        ),
                      _Row(
                        label: context.tr(LocaleKeys.notifMorning),
                        toggle: prefs.morningOn,
                        onToggle: cubit.setMorningOn,
                      ),
                      if (prefs.morningOn)
                        _Row(
                          label: context.tr(LocaleKeys.meNotifMorningTime),
                          value: prefs.morningLabel,
                          onTap: () async {
                            final t = await showMeTimeSheet(
                              context,
                              title: context.tr(LocaleKeys.notifMorning),
                              hour: prefs.morningHour,
                              minute: prefs.morningMinute,
                            );
                            if (t != null) await cubit.setMorning(t.$1, t.$2);
                          },
                        ),
                      _Row(
                        label: context.tr(LocaleKeys.notifEvening),
                        toggle: prefs.eveningOn,
                        onToggle: cubit.setEveningOn,
                      ),
                      if (prefs.eveningOn)
                        _Row(
                          label: context.tr(LocaleKeys.meNotifEveningTime),
                          value: prefs.eveningLabel,
                          onTap: () async {
                            final t = await showMeTimeSheet(
                              context,
                              title: context.tr(LocaleKeys.notifEvening),
                              hour: prefs.eveningHour,
                              minute: prefs.eveningMinute,
                            );
                            if (t != null) await cubit.setEvening(t.$1, t.$2);
                          },
                        ),
                      _Row(
                        label: context.tr(LocaleKeys.notifMoon),
                        toggle: prefs.moonEvents,
                        onToggle: cubit.setMoonEvents,
                      ),
                      _Row(
                        label: context.tr(LocaleKeys.notifRetro),
                        toggle: prefs.retrograde,
                        onToggle: cubit.setRetrograde,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _Group(
                    title: context.tr(LocaleKeys.meGroupPrivacy),
                    rows: [
                      // TODO(local_auth): Face ID journal lock row.
                      // TODO(export): encrypted export file + share row.
                      _Row(
                        label: context.tr(LocaleKeys.mePrivacyPolicy),
                        onTap: () => openLink(
                          Links.privacy(
                            context.read<LanguageCubit>().state.languageCode,
                          ),
                        ),
                      ),
                      _Row(
                        label: context.tr(LocaleKeys.meTerms),
                        onTap: () => openLink(
                          Links.terms(
                            context.read<LanguageCubit>().state.languageCode,
                          ),
                        ),
                      ),
                      _Row(
                        label: context.tr(LocaleKeys.meDeleteAccount),
                        color: AppColors.error,
                        onTap: () => _deleteAccount(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _GroupTitle(context.tr(LocaleKeys.meGroupLanguage)),
                  const SizedBox(height: 6),
                  Semantics(
                    label: context.tr(LocaleKeys.meLanguageA11y),
                    container: true,
                    child: BlocBuilder<LanguageCubit, Locale>(
                      builder: (context, locale) {
                        final index = Configs.langs.indexOf(
                          locale.languageCode,
                        );
                        return SegmentedTabs(
                          labels: [
                            for (final l in Configs.langs) l.toUpperCase(),
                          ],
                          selectedIndex: index < 0 ? 0 : index,
                          onChanged: (i) => context
                              .read<LanguageCubit>()
                              .change(Configs.langs[i]),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                  FutureBuilder<String>(
                    future: _appVersion,
                    builder: (context, version) => Text(
                      '${Configs.appName} ${version.data ?? ''} · '
                      '${context.tr(LocaleKeys.disclaimer)}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textTertiary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Re-reads the OS permission when the user comes back to the app (e.g.
/// after enabling notifications in the Settings app).
class _PushPermissionRefresher extends StatefulWidget {
  const _PushPermissionRefresher({required this.child});

  final Widget child;

  @override
  State<_PushPermissionRefresher> createState() =>
      _PushPermissionRefresherState();
}

class _PushPermissionRefresherState extends State<_PushPermissionRefresher> {
  late final AppLifecycleListener _listener = AppLifecycleListener(
    onResume: () => context.read<MeSettingsCubit>().refreshPushPermission(),
  );

  @override
  void initState() {
    super.initState();
    _listener;
  }

  @override
  void dispose() {
    _listener.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _PremiumCard extends StatelessWidget {
  const _PremiumCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadii.lg),
      side: BorderSide(color: AppColors.gold.withValues(alpha: 0.5)),
    );
    return Semantics(
      button: true,
      child: Material(
        // Ink paints on the nearest Material; without this it would land
        // on the Scaffold underneath the star background.
        type: MaterialType.transparency,
        child: Ink(
          decoration: ShapeDecoration(
            shape: shape,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppColors.gold.withValues(alpha: 0.18),
                AppColors.violet.withValues(alpha: 0.2),
              ],
            ),
          ),
          child: InkWell(
            customBorder: shape,
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                spacing: 12,
                children: [
                  const AppIcon(
                    AppIcons.sparkle,
                    size: 22,
                    color: AppColors.gold,
                    filled: true,
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 2,
                      children: [
                        Text(
                          context.tr(LocaleKeys.mePlanFree),
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          context.tr(LocaleKeys.mePlanFreeSub),
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    height: 32,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.gold,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      context.tr(LocaleKeys.meUpgrade),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.bgBase,
                      ),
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

class _GroupTitle extends StatelessWidget {
  const _GroupTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: 4),
    child: Semantics(
      header: true,
      child: Text(
        text.toUpperCase(),
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          letterSpacing: 2,
          color: AppColors.textTertiary,
        ),
      ),
    ),
  );
}

class _Group extends StatelessWidget {
  const _Group({required this.title, required this.rows, this.footer});

  final String title;
  final List<Widget> rows;
  final String? footer;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 6,
    children: [
      _GroupTitle(title),
      Container(
        decoration: BoxDecoration(
          color: const Color(0xEB120F24),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.lineSubtle),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            for (var i = 0; i < rows.length; i++) ...[
              if (i > 0)
                const Divider(
                  height: 1,
                  thickness: 1,
                  indent: 14,
                  endIndent: 14,
                  color: AppColors.surface3,
                ),
              rows[i],
            ],
          ],
        ),
      ),
      if (footer != null)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            footer!,
            style: const TextStyle(fontSize: 12, color: AppColors.textTertiary),
          ),
        ),
    ],
  );
}

class _Row extends StatelessWidget {
  const _Row({
    required this.label,
    this.value,
    this.onTap,
    this.toggle,
    this.onToggle,
    this.color = AppColors.textPrimary,
  });

  final String label;
  final String? value;
  final VoidCallback? onTap;
  final bool? toggle;
  final ValueChanged<bool>? onToggle;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final isSwitch = toggle != null;
    final content = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 52),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        child: LayoutBuilder(
          builder: (context, constraints) => Row(
            spacing: 12,
            children: [
              // The label takes the free space, so the value always sits
              // at the right edge next to the chevron (up to ~half the row).
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(fontSize: 14, color: color),
                ),
              ),
              if (value != null)
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: constraints.maxWidth * 0.5,
                  ),
                  child: Text(
                    value!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.end,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              if (isSwitch)
                HesperisSwitch(
                  value: toggle!,
                  semanticLabel: label,
                  onChanged: (v) => onToggle?.call(v),
                )
              else
                const AppIcon(
                  AppIcons.chevron,
                  size: 16,
                  color: AppColors.textTertiary,
                ),
            ],
          ),
        ),
      ),
    );
    if (isSwitch) {
      return InkWell(onTap: () => onToggle?.call(!toggle!), child: content);
    }
    return Semantics(
      button: true,
      child: InkWell(onTap: onTap, child: content),
    );
  }
}

String _providerName(BuildContext context, SocialProvider p) => context.tr(
  p == SocialProvider.apple
      ? LocaleKeys.authProviderApple
      : LocaleKeys.authProviderGoogle,
);

/// "Hesab": linked Apple / Google identities with Link / Unlink.
class _AccountSection extends StatelessWidget {
  const _AccountSection();

  Future<void> _link(BuildContext context, SocialProvider p) async {
    final cubit = context.read<AccountLinksCubit>();
    final name = _providerName(context, p);
    final outcome = await cubit.link(p);
    if (!context.mounted) return;
    switch (outcome) {
      case LinkOutcome.linked:
        showMeSnack(
          context,
          context.tr(LocaleKeys.accountLinkedOk).fill({'provider': name}),
        );
      case LinkOutcome.cancelled:
        break;
      case LinkOutcome.alreadyLinked:
        showMeSnack(
          context,
          context.tr(LocaleKeys.accountAlreadyLinked).fill({'provider': name}),
        );
      case LinkOutcome.failure:
        showMeSnack(context, context.tr(LocaleKeys.accountLinkFailed));
      case LinkOutcome.identityInUse:
        await _offerSwitch(context, p, name);
    }
  }

  Future<void> _offerSwitch(
    BuildContext context,
    SocialProvider p,
    String name,
  ) async {
    final cubit = context.read<AccountLinksCubit>();
    final confirmed = await showMeConfirm(
      context,
      title: context.tr(LocaleKeys.accountInUseTitle),
      message: context.tr(LocaleKeys.accountInUseBody).fill({'provider': name}),
      confirmLabel: context.tr(LocaleKeys.accountSwitch),
      cancelLabel: context.tr(LocaleKeys.meCancel),
    );
    if (!confirmed || !context.mounted) return;
    final outcome = await cubit.switchTo(p);
    if (!context.mounted) return;
    switch (outcome) {
      case SignInOutcome.restored || SignInOutcome.newAccount:
        // Rebuild every tab with the other account's profile.
        context.go(AppRoutes.splash);
      case SignInOutcome.failure:
        showMeSnack(context, context.tr(LocaleKeys.authFailed));
      case SignInOutcome.cancelled:
        break;
    }
  }

  Future<void> _signOut(BuildContext context) async {
    final settings = context.read<MeSettingsCubit>();
    final confirmed = await showMeConfirm(
      context,
      title: context.tr(LocaleKeys.accountSignOutTitle),
      message: context.tr(LocaleKeys.accountSignOutBody),
      confirmLabel: context.tr(LocaleKeys.accountSignOut),
      cancelLabel: context.tr(LocaleKeys.meCancel),
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    final ok = await settings.signOut();
    if (!context.mounted) return;
    if (ok) {
      context.go(AppRoutes.onboarding);
    } else {
      showMeSnack(context, context.tr(LocaleKeys.accountSignOutFailed));
    }
  }

  Future<void> _unlink(BuildContext context, SocialProvider p) async {
    final cubit = context.read<AccountLinksCubit>();
    final name = _providerName(context, p);
    final confirmed = await showMeConfirm(
      context,
      title: context.tr(LocaleKeys.accountUnlinkTitle).fill({'provider': name}),
      message: context.tr(LocaleKeys.accountUnlinkBody),
      confirmLabel: context.tr(LocaleKeys.accountUnlink),
      cancelLabel: context.tr(LocaleKeys.meCancel),
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    if (!await cubit.unlink(p) && context.mounted) {
      showMeSnack(context, context.tr(LocaleKeys.accountUnlinkFailed));
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AccountLinksCubit, BaseState<AccountLinksData>>(
      builder: (context, state) {
        final cubit = context.read<AccountLinksCubit>();
        final available = cubit.available;
        final List<Widget> rows;
        switch (state) {
          case Success(:final data):
            rows = [
              for (final p in SocialProvider.values)
                if (available.contains(p) || data.identity(p) != null)
                  _AccountRow(
                    name: _providerName(context, p),
                    identity: data.identity(p),
                    busy: data.busy == p,
                    enabled: data.busy == null,
                    canLink: available.contains(p),
                    onLink: () => _link(context, p),
                    onUnlink: () => _unlink(context, p),
                  ),
              // Only a linked account can come back after signing out.
              if (data.identities.isNotEmpty)
                _Row(
                  label: context.tr(LocaleKeys.accountSignOut),
                  color: AppColors.error,
                  onTap: data.busy == null ? () => _signOut(context) : null,
                ),
            ];
          case Failure() || NetworkFailure():
            rows = [
              _Row(
                label: context.tr(LocaleKeys.accountLoadFailed),
                color: AppColors.textSecondary,
                onTap: cubit.load,
              ),
            ];
          case Initial() || Loading():
            rows = [
              const SizedBox(
                height: 52,
                child: Center(
                  child: SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.lavender,
                    ),
                  ),
                ),
              ),
            ];
        }
        // Nothing to show on a device/build without any sign-in provider.
        if (available.isEmpty && (state is! Success || rows.isEmpty)) {
          return const SizedBox.shrink();
        }
        if (rows.isEmpty) return const SizedBox.shrink();
        return _Group(
          title: context.tr(LocaleKeys.accountGroup),
          footer: context.tr(LocaleKeys.accountHint),
          rows: rows,
        );
      },
    );
  }
}

class _AccountRow extends StatelessWidget {
  const _AccountRow({
    required this.name,
    required this.identity,
    required this.busy,
    required this.enabled,
    required this.canLink,
    required this.onLink,
    required this.onUnlink,
  });

  final String name;
  final LinkedIdentity? identity;
  final bool busy;
  final bool enabled;
  final bool canLink;
  final VoidCallback onLink;
  final VoidCallback onUnlink;

  @override
  Widget build(BuildContext context) {
    final linked = identity != null;
    final status = linked
        ? (identity!.email ?? context.tr(LocaleKeys.accountLinked))
        : null;
    final Widget action;
    if (busy) {
      action = const SizedBox.square(
        dimension: 18,
        child: CircularProgressIndicator(
          strokeWidth: 2,
          color: AppColors.lavender,
        ),
      );
    } else if (linked || canLink) {
      action = Semantics(
        label: context
            .tr(
              linked
                  ? LocaleKeys.accountUnlinkA11y
                  : LocaleKeys.accountLinkA11y,
            )
            .fill({'provider': name}),
        button: true,
        excludeSemantics: true,
        child: TextButton(
          onPressed: enabled ? (linked ? onUnlink : onLink) : null,
          style: TextButton.styleFrom(
            minimumSize: const Size(AppSizes.minTouch, AppSizes.minTouch),
            padding: const EdgeInsets.symmetric(horizontal: 10),
          ),
          child: Text(
            context.tr(
              linked ? LocaleKeys.accountUnlink : LocaleKeys.accountLink,
            ),
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: linked ? AppColors.error : AppColors.gold,
            ),
          ),
        ),
      );
    } else {
      action = const SizedBox.shrink();
    }
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 52),
      child: Padding(
        padding: const EdgeInsets.only(left: 14, right: 6),
        child: Row(
          spacing: 12,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                spacing: 2,
                children: [
                  Text(
                    name,
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  if (status != null)
                    Text(
                      status,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                ],
              ),
            ),
            if (linked && !busy)
              const AppIcon(AppIcons.check, size: 16, color: AppColors.success),
            action,
          ],
        ),
      ),
    );
  }
}
