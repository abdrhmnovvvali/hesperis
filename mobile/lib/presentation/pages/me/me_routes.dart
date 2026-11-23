import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/locator.dart';
import '../../../core/helpers/app_global_keys.dart';
import '../../../cubits/me/account_links/account_links_cubit.dart';
import '../../../cubits/me/journal_editor/journal_editor_cubit.dart';
import '../../../cubits/me/love_test/love_test_cubit.dart';
import '../../../cubits/me/overview/me_overview_cubit.dart';
import '../../../cubits/me/settings/me_settings_cubit.dart';
import '../../../cubits/me/shadow_work/shadow_work_cubit.dart';
import 'journal_editor/journal_editor_page.dart';
import 'love_test/love_test_page.dart';
import 'me_page.dart';
import 'settings/me_settings_page.dart';
import 'shadow_work/shadow_work_page.dart';

/// Root screen of the Me tab (inside the tab shell, tab bar visible).
Widget meRoot() => MultiBlocProvider(
  providers: [
    BlocProvider<MeOverviewCubit>(create: (_) => locator()..load()),
    BlocProvider<JournalFilterCubit>(create: (_) => locator()),
  ],
  child: const MePage(),
);

GoRoute _detail(String path, Widget Function(GoRouterState state) build) =>
    GoRoute(
      path: path,
      parentNavigatorKey: AppGlobalKeys().navigatorKey,
      builder: (_, state) => build(state),
    );

Widget _editor(GoRouterState state, {String? id}) =>
    BlocProvider<JournalEditorCubit>(
      // Keyed so /me/journal/a → /me/journal/b gets a fresh cubit.
      key: ValueKey(state.uri.toString()),
      create: (_) => locator<JournalEditorCubit>(
        param1: JournalEditorArgs.fromQuery(
          state.uri.queryParameters,
          entryId: id,
        ),
      ),
      child: const JournalEditorPage(),
    );

/// Detail routes under /me. Full paths live in `AppRoutes`.
final List<RouteBase> meRoutes = [
  // `journal/new` must come before `journal/:id`.
  _detail('journal/new', _editor),
  _detail(
    'journal/:id',
    (state) => _editor(state, id: state.pathParameters['id']),
  ),
  _detail(
    'shadow',
    (_) => BlocProvider<ShadowWorkCubit>(
      create: (_) => locator()..load(),
      child: const ShadowWorkPage(),
    ),
  ),
  _detail(
    'test',
    (_) => BlocProvider<LoveTestCubit>(
      create: (_) => locator()..load(),
      child: const LoveTestPage(),
    ),
  ),
  _detail(
    'settings',
    (_) => MultiBlocProvider(
      providers: [
        BlocProvider<MeSettingsCubit>(create: (_) => locator()..load()),
        BlocProvider<AccountLinksCubit>(create: (_) => locator()..load()),
      ],
      child: const MeSettingsPage(),
    ),
  ),
];
