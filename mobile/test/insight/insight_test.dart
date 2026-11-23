import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hesperis/core/astro/cosmos/compatibility.dart';
import 'package:hesperis/core/astro/zodiac.dart';
import 'package:hesperis/core/base/cubit/base_cubit.dart';
import 'package:hesperis/core/constants/locale_keys.dart';
import 'package:hesperis/core/di/locator.dart';
import 'package:hesperis/core/helpers/app_localizations.dart';
import 'package:hesperis/core/services/internet_checker_service.dart';
import 'package:hesperis/cubits/insight/insight_args.dart';
import 'package:hesperis/cubits/insight/insight_cubit.dart';
import 'package:hesperis/cubits/insight/insight_result_cubit.dart';
import 'package:hesperis/cubits/insight/insight_unlock_cubit.dart';
import 'package:hesperis/cubits/me/journal_editor/journal_editor_cubit.dart';
import 'package:hesperis/data/contracts/insight/insight_contract.dart';
import 'package:hesperis/data/contracts/session/session_contract.dart';
import 'package:hesperis/data/data_sources/remote/ads/rewarded_ad_data_source.dart';
import 'package:hesperis/data/data_sources/remote/insight/insight_remote_data_source.dart';
import 'package:hesperis/data/models/insight/insight_model.dart';
import 'package:hesperis/data/models/insight/insight_request.dart';
import 'package:hesperis/data/models/local/journal_entry_model.dart';
import 'package:hesperis/data/repositories/insight/insight_repository.dart';
import 'package:hesperis/presentation/pages/insight/insight_page.dart';

import '../me/fakes.dart';

// ── Fakes ─────────────────────────────────────────────────────────────────

InsightModel insightWith({
  int watched = 0,
  bool unlocked = false,
  InsightUnlockSource? by,
  InsightKind kind = InsightKind.dream,
}) => InsightModel(
  id: 'i1',
  kind: kind,
  unlocked: unlocked,
  unlockedBy: unlocked ? (by ?? InsightUnlockSource.ads) : null,
  adsWatched: watched,
);

const sampleResult = InsightResultModel(
  title: 'The open door',
  summary: 'summary',
  sections: [
    InsightSection(heading: 'Symbols', body: 'A door'),
    InsightSection(heading: 'Feelings', body: 'Calm'),
  ],
  advice: 'advice',
);

const dreamText = 'I walked through an open door by the sea.';

DioException dioError(int status, [Object? data]) => DioException(
  requestOptions: RequestOptions(path: '/x'),
  response: Response(
    requestOptions: RequestOptions(path: '/x'),
    statusCode: status,
    data: data,
  ),
  type: DioExceptionType.badResponse,
);

class FakeRemote extends InsightRemoteDataSource {
  FakeRemote() : super(Dio());

  Object? createError;
  Object? resultError;
  Map<String, Object?>? createdBody;
  final List<String?> resultTexts = [];
  final List<InsightModel> gets = [];
  int getCalls = 0;
  final List<String> reported = [];

  @override
  Future<InsightModel> create({
    required String kind,
    required String language,
    required Map<String, Object> fields,
  }) async {
    if (createError != null) throw createError!;
    createdBody = {...fields, 'kind': kind, 'language': language};
    return insightWith();
  }

  @override
  Future<InsightModel> get(String id) async {
    getCalls++;
    return gets.length > 1 ? gets.removeAt(0) : gets.first;
  }

  @override
  Future<InsightResultModel> result(String id, {String? dreamText}) async {
    resultTexts.add(dreamText);
    if (resultError != null) throw resultError!;
    return sampleResult;
  }

  @override
  Future<InsightModel> reportAdReward(String id, String transactionId) async {
    reported.add(transactionId);
    return insightWith(watched: reported.length);
  }
}

class FakeAds implements RewardedAdDataSource {
  FakeAds(this.result);

  RewardedAdResult result;
  final List<(String, String)> shown = [];

  @override
  Future<RewardedAdResult> show({
    required String userId,
    required String customData,
  }) async {
    shown.add((userId, customData));
    return result;
  }
}

class FakeSession implements SessionContract {
  FakeSession({this.ok = true});

  final bool ok;

  @override
  bool get hasSession => ok;

  @override
  Future<bool> ensureSession() async => ok;
}

class FakeInternet implements InternetCheckerService {
  @override
  Future<bool> hasInternetConnection() async => true;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Contract fake for the cubits: every watched ad counts one video.
class FakeInsights implements InsightContract {
  FakeInsights({this.outcome});

  InsightAdOutcome? outcome;
  InsightModel current = insightWith();

  /// Served in turn; the last one repeats.
  List<InsightResultOutcome> results = [const InsightReady(sampleResult)];
  final List<String?> resultTexts = [];
  int creates = 0;
  int gets = 0;
  Object? createError;

  @override
  Future<InsightModel> create(InsightRequest request, String language) async {
    creates++;
    if (createError != null) throw createError!;
    return current;
  }

  @override
  Future<InsightModel> get(String id) async {
    gets++;
    return current;
  }

  @override
  Future<InsightResultOutcome> result(String id, {String? dreamText}) async {
    resultTexts.add(dreamText);
    return results.length > 1 ? results.removeAt(0) : results.first;
  }

  @override
  Future<InsightAdOutcome> watchAd(InsightModel insight) async {
    final fixed = outcome;
    if (fixed != null) return fixed;
    final watched = insight.adsWatched + 1;
    current = insightWith(watched: watched, unlocked: watched >= 3);
    return InsightAdRewarded(current);
  }
}

const dreamArgs = InsightArgs(request: DreamInsightRequest(dreamText));

void main() {
  group('InsightRequest', () {
    test('kind-specific fields', () {
      expect(const DreamInsightRequest('  hello dream  ').fields, {
        'text': 'hello dream',
      });
      expect(const NatalInsightRequest().fields, isEmpty);
      expect(
        const CompatibilityInsightRequest(
          sign: ZodiacSign.aries,
          partnerSign: ZodiacSign.pisces,
          mode: CompatibilityMode.work,
        ).fields,
        {'sign': 'aries', 'partnerSign': 'pisces', 'mode': 'work'},
      );
    });

    test('dream needs 10 chars and is cut to 3000', () {
      expect(DreamInsightRequest.accepts(' short '), isFalse);
      expect(DreamInsightRequest.accepts('ten chars!'), isTrue);
      expect(DreamInsightRequest('a' * 3500).cleanText.length, 3000);
    });

    test('numerology keeps the master number, reduces the others', () {
      // 29.11.1990: 2+9+1+1+1+9+9+0 = 32 → 5; birthday 29 → 11 → 2.
      final r = NumerologyInsightRequest.fromBirth(
        DateTime(1990, 11, 29),
        DateTime(2026, 11, 23),
      );
      expect(r.lifePath, 5);
      expect(r.birthday, 2);
      expect(r.personalYear, inInclusiveRange(1, 9));

      // 14.11.1997: 1+4+1+1+1+9+9+7 = 33 (master).
      final master = NumerologyInsightRequest.fromBirth(
        DateTime(1997, 11, 14),
        DateTime(2026),
      );
      expect(master.lifePath, 33);
      expect(master.fields.keys, ['lifePath', 'birthday', 'personalYear']);
    });
  });

  test('InsightModel / InsightResultModel parse the contract', () {
    final model = InsightModel.fromJson(const {
      'id': 'i1',
      'kind': 'compatibility',
      'unlocked': true,
      'unlockedBy': 'free',
      'adsWatched': 0,
      'adsRequired': 3,
    });
    expect(model.kind, InsightKind.compatibility);
    expect(model.unlockedBy, InsightUnlockSource.free);

    final result = InsightResultModel.fromJson(sampleResult.toJson());
    expect(result, sampleResult);
  });

  group('InsightRepository', () {
    late FakeRemote remote;
    late FakeAds ads;

    InsightRepository repo({bool trustClient = true}) => InsightRepository(
      remote,
      ads,
      FakeSession(),
      trustClient: trustClient,
      userId: () => 'user-1',
      pollInterval: const Duration(milliseconds: 1),
      pollTimeout: const Duration(milliseconds: 40),
    );

    setUp(() {
      remote = FakeRemote();
      ads = FakeAds(RewardedAdResult.earned);
    });

    test('create sends kind, language and the fields', () async {
      await repo().create(
        const CompatibilityInsightRequest(
          sign: ZodiacSign.leo,
          partnerSign: ZodiacSign.libra,
          mode: CompatibilityMode.love,
        ),
        'ru',
      );
      expect(remote.createdBody, {
        'kind': 'compatibility',
        'language': 'ru',
        'sign': 'leo',
        'partnerSign': 'libra',
        'mode': 'love',
      });
    });

    test('natal 404 → InsightNoBirthProfile', () async {
      remote.createError = dioError(404);
      expect(
        repo().create(const NatalInsightRequest(), 'az'),
        throwsA(isA<InsightNoBirthProfile>()),
      );
    });

    test('result resends the dream and maps 403 / 503', () async {
      final ready = await repo().result('i1', dreamText: dreamText);
      expect(ready, isA<InsightReady>());
      expect(remote.resultTexts, [dreamText]);

      remote.resultError = dioError(403, {
        'code': 'locked',
        'adsWatched': 1,
        'adsRequired': 3,
      });
      final locked = await repo().result('i1');
      expect((locked as InsightLocked).adsWatched, 1);

      remote.resultError = dioError(503);
      expect(await repo().result('i1'), isA<InsightBusy>());

      remote.resultError = DioException(
        requestOptions: RequestOptions(path: '/x'),
        type: DioExceptionType.receiveTimeout,
      );
      expect(await repo().result('i1'), isA<InsightBusy>());

      remote.resultError = dioError(500);
      expect(repo().result('i1'), throwsA(isA<DioException>()));
    });

    test('no session → InsightUnavailable', () {
      final offline = InsightRepository(
        remote,
        ads,
        FakeSession(ok: false),
        trustClient: true,
      );
      expect(
        offline.create(const NatalInsightRequest(), 'az'),
        throwsA(isA<InsightUnavailable>()),
      );
    });

    test('ad gets our user id and i:<insight id>', () async {
      final outcome = await repo().watchAd(insightWith());
      expect(ads.shown, [('user-1', 'i:i1')]);
      expect((outcome as InsightAdRewarded).insight.adsWatched, 1);
      expect(remote.reported, hasLength(1));
      expect(remote.getCalls, 0);
    });

    test('polling path waits for the server callback', () async {
      remote.gets.addAll([insightWith(), insightWith(watched: 1)]);
      final outcome = await repo(trustClient: false).watchAd(insightWith());
      expect(outcome, isA<InsightAdRewarded>());
      expect(remote.reported, isEmpty);

      remote.gets
        ..clear()
        ..add(insightWith());
      expect(
        await repo(trustClient: false).watchAd(insightWith()),
        isA<InsightAdNotVerified>(),
      );
    });

    test('failed / dismissed ads are not reported', () async {
      ads.result = RewardedAdResult.failedToLoad;
      expect(await repo().watchAd(insightWith()), isA<InsightAdUnavailable>());
      ads.result = RewardedAdResult.dismissed;
      expect(await repo().watchAd(insightWith()), isA<InsightAdDismissed>());
      expect(remote.reported, isEmpty);
    });
  });

  group('InsightUnlockCubit', () {
    test('progress 0 → 3 unlocks', () async {
      final cubit = InsightUnlockCubit(FakeInsights(), insightWith());
      for (var n = 1; n <= 3; n++) {
        expect(cubit.state.nextVideo, n);
        await cubit.watch();
        expect(cubit.state.watched, n);
      }
      expect(cubit.state.unlocked, isTrue);
      await cubit.watch();
      expect(cubit.state.watched, 3);
      await cubit.close();
    });

    test('ad problems map to errors and keep progress', () async {
      final insights = FakeInsights(outcome: const InsightAdUnavailable());
      final cubit = InsightUnlockCubit(insights, insightWith(watched: 1));
      await cubit.watch();
      expect(cubit.state.error, InsightUnlockError.noAd);
      expect(cubit.state.watched, 1);
      insights.outcome = const InsightAdDismissed();
      await cubit.watch();
      expect(cubit.state.error, InsightUnlockError.dismissed);
      insights.outcome = const InsightAdNotVerified();
      await cubit.watch();
      expect(cubit.state.error, InsightUnlockError.notVerified);
      await cubit.close();
    });

    test('refresh picks up a late server confirmation', () async {
      final insights = FakeInsights()..current = insightWith(watched: 2);
      final cubit = InsightUnlockCubit(insights, insightWith(watched: 1));
      await cubit.refresh();
      expect(cubit.state.watched, 2);
      await cubit.close();
    });
  });

  group('insight cubits', () {
    setUp(() async {
      await locator.reset();
      locator.registerSingleton<InternetCheckerService>(FakeInternet());
    });

    test('InsightCubit creates once, then re-reads with GET', () async {
      final insights = FakeInsights();
      final cubit = InsightCubit(insights, dreamArgs, language: () => 'en');
      await cubit.load();
      expect(cubit.data, insightWith());
      await cubit.load();
      expect(insights.creates, 1);
      expect(insights.gets, 1);
      await cubit.close();
    });

    test('InsightCubit maps offline and missing birth profile', () async {
      final insights = FakeInsights()..createError = const InsightUnavailable();
      var cubit = InsightCubit(insights, dreamArgs, language: () => 'az');
      await cubit.load();
      expect(
        (cubit.state as Failure<InsightModel>).failure.messageKey,
        LocaleKeys.errorNetwork,
      );
      await cubit.close();

      insights.createError = const InsightNoBirthProfile();
      cubit = InsightCubit(
        insights,
        const InsightArgs(request: NatalInsightRequest()),
        language: () => 'az',
      );
      await cubit.load();
      expect(
        (cubit.state as Failure<InsightModel>).failure.messageKey,
        LocaleKeys.insightsErrNoProfile,
      );
      await cubit.close();
    });

    test('result: retries while busy, resends the dream, reports it', () async {
      final insights = FakeInsights()
        ..results = [
          const InsightBusy(),
          const InsightBusy(),
          const InsightReady(sampleResult),
        ];
      InsightResultModel? reported;
      final cubit = InsightResultCubit(
        insights,
        InsightArgs(
          request: const DreamInsightRequest(dreamText),
          onResult: (r) => reported = r,
        ),
        retryInterval: const Duration(milliseconds: 1),
      );
      await cubit.load('i1');
      expect(cubit.data, sampleResult);
      expect(reported, sampleResult);
      expect(insights.resultTexts, [dreamText, dreamText, dreamText]);
      await cubit.close();
    });

    test('result: gives up with "taking longer" after the timeout', () async {
      final insights = FakeInsights()..results = [const InsightBusy()];
      final cubit = InsightResultCubit(
        insights,
        const InsightArgs(request: NatalInsightRequest()),
        retryInterval: const Duration(milliseconds: 1),
        retryTimeout: const Duration(milliseconds: 20),
      );
      await cubit.load('i1');
      expect(
        (cubit.state as Failure<InsightResultModel>).failure.messageKey,
        LocaleKeys.insightsTakingLonger,
      );
      expect(insights.resultTexts.first, isNull);
      expect(insights.resultTexts.length, greaterThan(1));
      await cubit.close();
    });

    test('result: locked → failure', () async {
      final insights = FakeInsights()
        ..results = [const InsightLocked(adsWatched: 1, adsRequired: 3)];
      final cubit = InsightResultCubit(insights, dreamArgs);
      await cubit.load('i1');
      expect(
        (cubit.state as Failure<InsightResultModel>).failure.messageKey,
        LocaleKeys.insightsErrLocked,
      );
      await cubit.close();
    });

    test('result: a saved interpretation shows without the server', () async {
      final insights = FakeInsights();
      final cubit = InsightResultCubit(
        insights,
        const InsightArgs(
          request: DreamInsightRequest(dreamText),
          cached: sampleResult,
        ),
      );
      expect(cubit.showCached(), isTrue);
      expect(cubit.data, sampleResult);
      expect(insights.resultTexts, isEmpty);
      await cubit.close();
    });
  });

  group('dream interpretation in the journal', () {
    test('entry JSON keeps it; old entries without it still load', () {
      final entry = JournalEntryModel(
        id: 'j1',
        type: JournalType.dream,
        body: dreamText,
        createdAt: DateTime.utc(2026, 11, 23),
        interpretation: sampleResult,
        interpretationHash: 42,
      );
      final back = JournalEntryModel.fromJson(entry.toJson());
      expect(back, entry);

      final old = JournalEntryModel.fromJson(const {
        'id': 'j0',
        'type': 'dream',
        'body': 'old',
        'created_at': '2025-01-01T00:00:00.000Z',
      });
      expect(old.interpretation, isNull);
      expect(old.toJson().containsKey('interpretation'), isFalse);
    });

    JournalEditorCubit editor(FakeJournal journal, JournalEditorArgs args) =>
        JournalEditorCubit(
          journal,
          FakeTarot(),
          FakeProgress(),
          args: args,
          clock: () => DateTime(2026, 11, 23, 8),
        );

    test('new entry: saved together with the entry', () async {
      final journal = FakeJournal();
      final cubit = editor(
        journal,
        const JournalEditorArgs(type: JournalType.dream),
      )..setBody(dreamText);
      await cubit.attachInterpretation(sampleResult, dreamText);
      expect(journal.store, isEmpty);
      expect(cubit.state.interpretationIsCurrent, isTrue);
      expect(cubit.state.dirty, isTrue);

      await cubit.save();
      final saved = journal.store.values.single;
      expect(saved.interpretation, sampleResult);

      // Editing the dream makes the reading stale (offer a new one).
      cubit.setBody('$dreamText And then I flew.');
      expect(cubit.state.interpretationIsCurrent, isFalse);
      await cubit.close();
    });

    test('existing entry: written to the stored entry at once', () async {
      final journal = FakeJournal();
      await journal.save(
        JournalEntryModel(
          id: 'j1',
          type: JournalType.dream,
          body: dreamText,
          createdAt: DateTime(2026, 11, 22),
          title: 'Sea',
        ),
      );
      final cubit = editor(journal, const JournalEditorArgs(entryId: 'j1'));
      await cubit.attachInterpretation(sampleResult, dreamText);
      expect(journal.store['j1']!.interpretation, sampleResult);
      expect(journal.store['j1']!.title, 'Sea');
      expect(cubit.state.dirty, isFalse);
      await cubit.close();
    });
  });

  group('insight page', () {
    setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
    // The asset cache keeps futures from the previous test's fake zone.
    setUp(rootBundle.clear);

    Future<void> pumpPage(WidgetTester tester, FakeInsights insights) async {
      await locator.reset();
      locator
        ..registerSingleton<InternetCheckerService>(FakeInternet())
        ..registerFactoryParam<InsightUnlockCubit, InsightModel, void>(
          (insight, _) => InsightUnlockCubit(insights, insight),
        );
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('az'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: MultiBlocProvider(
            providers: [
              BlocProvider(
                create: (_) =>
                    InsightCubit(insights, dreamArgs, language: () => 'az'),
              ),
              BlocProvider(
                create: (_) => InsightResultCubit(
                  insights,
                  dreamArgs,
                  retryInterval: const Duration(milliseconds: 1),
                ),
              ),
            ],
            child: const InsightPage(),
          ),
        ),
      );
      // Let the translations load.
      for (var i = 0; i < 10; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump();
      }
    }

    testWidgets('free dream: no sheet, straight to the text', (tester) async {
      final insights = FakeInsights()
        ..current = insightWith(unlocked: true, by: InsightUnlockSource.free);
      await pumpPage(tester, insights);
      await tester.pumpAndSettle();
      expect(find.text('Video izlə (1/3)'), findsNothing);
      expect(find.text('The open door'), findsOneWidget);
      expect(find.text('Bugünkü pulsuz yuxu yozumun'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('locked: 3 videos in the sheet open the text', (tester) async {
      final insights = FakeInsights();
      await pumpPage(tester, insights);
      await tester.pumpAndSettle();
      expect(find.text('Video izlə (1/3)'), findsOneWidget);
      for (var n = 1; n <= 3; n++) {
        await tester.tap(find.textContaining('Video izlə'));
        await tester.pumpAndSettle();
      }
      expect(find.textContaining('Video izlə'), findsNothing);
      expect(find.text('The open door'), findsOneWidget);
      expect(find.text('Symbols'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
