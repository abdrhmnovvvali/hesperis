import 'package:hesperis/cubits/today/achievements/achievements_cubit.dart';
import 'package:hesperis/cubits/today/evening/evening_cubit.dart';
import 'package:hesperis/cubits/today/mood/mood_cubit.dart';
import 'package:hesperis/cubits/today/today/today_cubit.dart';
import 'package:hesperis/data/models/local/user_profile_local_model.dart';
import 'package:hesperis/presentation/pages/today/achievements/achievements_page.dart';
import 'package:hesperis/presentation/pages/today/evening/evening_close_page.dart';
import 'package:hesperis/presentation/pages/today/mood/mood_checkin_page.dart';
import 'package:hesperis/presentation/pages/today/today_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hesperis/core/helpers/app_localizations.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import 'today_fakes.dart';

/// Smoke renders: every Today screen lays out without overflow errors.
void main() {
  final now = DateTime(2026, 11, 21, 19, 30);
  final stores = TodayStores();

  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  setUp(() async {
    // Cached asset futures from a previous test's fake-async zone never
    // complete in the next test, so start each test with a clean cache.
    rootBundle.clear();
    await stores.open();
  });
  tearDown(stores.close);

  Future<void> pump(WidgetTester tester, Widget child) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('az'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: child,
      ),
    );
    // Let the JSON localizations (async asset load) settle.
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
    }
    await tester.pump(const Duration(milliseconds: 700));
  }

  testWidgets('Today page', (tester) async {
    await tester.runAsync(() => stores.activeDay(DateTime(2026, 11, 21)));
    final cubit = TodayCubit(
      MemoryProfile(
        UserProfileLocalModel(
          name: 'Nərmin',
          birthDate: DateTime(1997, 11, 14),
        ),
      ),
      stores.progress,
      FakeTarot(),
      () => 'az',
      clock: () => now,
    );
    await tester.runAsync(cubit.load);
    await pump(
      tester,
      BlocProvider.value(value: cubit, child: const TodayPage()),
    );
    expect(find.text('2/4'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Mood check-in sheet', (tester) async {
    await pump(
      tester,
      BlocProvider(
        create: (_) => MoodCubit(stores.progress, clock: () => now),
        child: const Scaffold(body: MoodCheckinPage()),
      ),
    );
    await tester.tap(find.text('Yaxşı'));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('Evening close', (tester) async {
    await pump(
      tester,
      BlocProvider(
        create: (_) =>
            EveningCubit(stores.progress, stores.journal, clock: () => now),
        child: const EveningClosePage(),
      ),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Achievements', (tester) async {
    final cubit = AchievementsCubit(
      stores.progress,
      stores.journal,
      clock: () => now,
    );
    await tester.runAsync(cubit.load);
    await pump(
      tester,
      BlocProvider.value(
        value: cubit,
        child: const AchievementsPage(celebrate: true),
      ),
    );
    expect(find.text('İlk addım'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
