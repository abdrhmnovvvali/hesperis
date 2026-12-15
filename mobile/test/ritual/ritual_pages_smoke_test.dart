import 'dart:io';

import 'package:hesperis/core/helpers/app_localizations.dart';
import 'package:hesperis/cubits/ritual/affirmations/affirmations_cubit.dart';
import 'package:hesperis/cubits/ritual/full_moon/full_moon_cubit.dart';
import 'package:hesperis/cubits/ritual/manifest/manifest_cubit.dart';
import 'package:hesperis/cubits/ritual/moon_calendar/moon_calendar_cubit.dart';
import 'package:hesperis/cubits/ritual/ritual_home/ritual_home_cubit.dart';
import 'package:hesperis/cubits/ritual/vision_board/vision_board_cubit.dart';
import 'package:hesperis/data/contracts/journal/journal_contract.dart';
import 'package:hesperis/data/contracts/progress/progress_contract.dart';
import 'package:hesperis/data/data_sources/local/ritual/affirmation_favorites_data_source.dart';
import 'package:hesperis/data/data_sources/local/ritual/manifest_local_data_source.dart';
import 'package:hesperis/data/data_sources/local/ritual/vision_board_local_data_source.dart';
import 'package:hesperis/data/models/local/daily_progress_model.dart';
import 'package:hesperis/data/models/local/journal_entry_model.dart';
import 'package:hesperis/data/models/local/ritual/manifest_state_model.dart';
import 'package:hesperis/data/models/local/ritual/vision_board_model.dart';
import 'package:hesperis/data/repositories/ritual/affirmation_repository.dart';
import 'package:hesperis/data/repositories/ritual/manifest_repository.dart';
import 'package:hesperis/data/repositories/ritual/vision_board_repository.dart';
import 'package:hesperis/presentation/pages/ritual/affirmations/affirmations_page.dart';
import 'package:hesperis/presentation/pages/ritual/full_moon/full_moon_page.dart';
import 'package:hesperis/presentation/pages/ritual/manifest/manifest_page.dart';
import 'package:hesperis/presentation/pages/ritual/moon_calendar/moon_calendar_page.dart';
import 'package:hesperis/presentation/pages/ritual/ritual_page.dart';
import 'package:hesperis/presentation/pages/ritual/vision_board/vision_board_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hive_ce/hive.dart';

import '../fakes/fake_astro.dart';

class _Journal implements JournalContract {
  final items = <JournalEntryModel>[];
  @override
  List<JournalEntryModel> entries({JournalType? type}) =>
      items.where((e) => type == null || e.type == type).toList();
  @override
  Future<JournalEntryModel> save(JournalEntryModel entry) async {
    items.add(entry);
    return entry;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Progress implements ProgressContract {
  @override
  Future<DailyProgressModel> update(
    DateTime day,
    DailyProgressModel Function(DailyProgressModel current) change,
  ) async => change(DailyProgressModel(date: DailyProgressModel.keyFor(day)));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Pumps each Ritual screen once to catch layout / build errors.
void main() {
  late Directory dir;
  final journal = _Journal();
  final now = DateTime(2026, 11, 21, 10);

  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    dir = await Directory.systemTemp.createTemp('ritual_smoke');
    Hive.init(dir.path);
  });

  // The asset cache keeps futures from the previous test's zone.
  setUp(rootBundle.clear);

  tearDownAll(() async {
    await Hive.close();
    await dir.delete(recursive: true);
  });

  final manifest = ManifestRepository(
    ManifestLocalDataSource(boxName: 'smoke_manifest'),
  );
  final vision = VisionBoardRepository(
    VisionBoardLocalDataSource(boxName: 'smoke_vision'),
  );

  Future<void> pump(WidgetTester tester, Widget page) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('az'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: page,
      ),
    );
    // Localizations load asynchronously from the asset bundle.
    for (var i = 0; i < 20 && find.byType(Text).evaluate().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pump(const Duration(milliseconds: 700));
  }

  void ignoreFontErrors() {
    final original = FlutterError.onError;
    FlutterError.onError = (details) {
      if ('${details.exception}'.contains('GoogleFonts') ||
          '${details.exception}'.contains('font')) {
        return;
      }
      original?.call(details);
    };
    addTearDown(() => FlutterError.onError = original);
  }

  testWidgets('ritual home', (tester) async {
    ignoreFontErrors();
    await tester.runAsync(() async {
      await manifest.start(ManifestMethod.m369, 'Mən bolluq tapıram.', now);
      await vision.add(
        VisionItemModel(
          id: 'g',
          type: VisionItemType.goals,
          category: VisionCategory.career,
          createdAt: now,
          goals: const [VisionGoal(text: 'C1')],
        ),
      );
    });
    final cubit = RitualHomeCubit(
      manifest,
      vision,
      journal,
      FakeAstro(),
      clock: () => now,
    );
    await tester.runAsync(cubit.load);
    await pump(
      tester,
      BlocProvider.value(value: cubit, child: const RitualPage()),
    );
    expect(find.text('Ay dövrü yolun'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('moon calendar', (tester) async {
    ignoreFontErrors();
    await pump(
      tester,
      BlocProvider(
        create: (_) => MoonCalendarCubit(FakeAstro(), clock: () => now),
        child: const MoonCalendarPage(),
      ),
    );
    expect(find.text('Noyabr 2026'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Növbəti ay'));
    await tester.pump();
    expect(find.text('Dekabr 2026'), findsOneWidget);
  });

  for (final method in ManifestMethod.values) {
    testWidgets('manifest ${method.id}', (tester) async {
      ignoreFontErrors();
      final cubit = ManifestCubit(
        method,
        manifest,
        _Progress(),
        journal,
        clock: () => now,
      );
      await tester.runAsync(cubit.load);
      await pump(
        tester,
        BlocProvider.value(value: cubit, child: const ManifestPage()),
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('affirmations', (tester) async {
    ignoreFontErrors();
    await pump(
      tester,
      BlocProvider(
        create: (_) => AffirmationsCubit(
          AffirmationRepository(
            AffirmationFavoritesDataSource(boxName: 'smoke_fav'),
          ),
          'az',
        ),
        child: const AffirmationsPage(),
      ),
    );
    expect(find.text('Niyyət kimi seç'), findsOneWidget);
  });

  testWidgets('vision board', (tester) async {
    ignoreFontErrors();
    final cubit = VisionBoardCubit(vision);
    await tester.runAsync(cubit.load);
    await pump(
      tester,
      BlocProvider.value(value: cubit, child: const VisionBoardPage()),
    );
    expect(find.text('C1'), findsOneWidget);
  });

  testWidgets('vision board select mode', (tester) async {
    ignoreFontErrors();
    final cubit = VisionBoardCubit(vision);
    await tester.runAsync(cubit.load);
    await pump(
      tester,
      BlocProvider.value(value: cubit, child: const VisionBoardPage()),
    );
    await tester.tap(find.text('Seç'));
    await tester.pump();
    expect(find.text('0 seçildi'), findsOneWidget);
    // Tapping a goal tile selects it instead of ticking the goal.
    await tester.tap(find.text('C1'));
    await tester.pump();
    expect(find.text('1 seçildi'), findsOneWidget);
    expect(find.text('Sil (1)'), findsOneWidget);
    expect(cubit.data!.items.first.goals.first.done, isFalse);
    await tester.tap(find.text('Ləğv et'));
    await tester.pump();
    expect(find.text('Seç'), findsOneWidget);
  });

  testWidgets('full moon ritual steps', (tester) async {
    ignoreFontErrors();
    await pump(
      tester,
      BlocProvider(
        create: (_) => FullMoonCubit(journal),
        child: const FullMoonPage(),
      ),
    );
    await tester.tap(find.text('Hazıram'));
    await tester.pump();
    await tester.tap(find.text('Davam et'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Buraxmaq istədiyin'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Qorxu');
    await tester.tap(find.text('Buraxıram'));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump(const Duration(milliseconds: 400));
    expect(journal.items.where((e) => e.body == 'Qorxu'), hasLength(1));
    expect(find.text('Ritualı bitir'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
