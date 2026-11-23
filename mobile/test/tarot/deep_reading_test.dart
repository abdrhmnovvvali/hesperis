import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hesperis/core/base/cubit/base_cubit.dart';
import 'package:hesperis/core/constants/locale_keys.dart';
import 'package:hesperis/core/di/locator.dart';
import 'package:hesperis/core/helpers/app_localizations.dart';
import 'package:hesperis/core/services/internet_checker_service.dart';
import 'package:hesperis/core/utils/jwt_subject.dart';
import 'package:hesperis/cubits/tarot/deep/deep_reading_cubit.dart';
import 'package:hesperis/cubits/tarot/deep/deep_unlock_cubit.dart';
import 'package:hesperis/cubits/tarot/deep/tarot_reading_cubit.dart';
import 'package:hesperis/cubits/tarot/spread/spread_models.dart';
import 'package:hesperis/data/contracts/session/session_contract.dart';
import 'package:hesperis/data/contracts/tarot_reading/tarot_reading_contract.dart';
import 'package:hesperis/data/data_sources/remote/ads/rewarded_ad_data_source.dart';
import 'package:hesperis/data/data_sources/remote/tarot_reading/tarot_reading_remote_data_source.dart';
import 'package:hesperis/data/models/content/tarot_card_model.dart';
import 'package:hesperis/data/models/tarot_reading/tarot_reading_model.dart';
import 'package:hesperis/data/repositories/tarot_reading/tarot_reading_repository.dart';
import 'package:hesperis/presentation/pages/tarot/spread/widgets/deep_unlock_sheet.dart';

// ── Fakes ─────────────────────────────────────────────────────────────────

TarotReadingModel readingWith({
  int watched = 0,
  bool unlocked = false,
  DeepReadingModel? deep,
}) => TarotReadingModel(
  id: 'r1',
  spread: 'ppf',
  unlocked: unlocked,
  unlockedBy: unlocked ? UnlockSource.ads : null,
  adsWatched: watched,
  deep: deep,
);

const sampleDeep = DeepReadingModel(
  overview: 'overview',
  cards: [
    DeepReadingCard(position: 'past', title: 'a', body: 'A'),
    DeepReadingCard(position: 'present', title: 'b', body: 'B'),
    DeepReadingCard(position: 'future', title: 'c', body: 'C'),
  ],
  advice: 'advice',
);

DioException dioError(int status, [Object? data]) => DioException(
  requestOptions: RequestOptions(path: '/x'),
  response: Response(
    requestOptions: RequestOptions(path: '/x'),
    statusCode: status,
    data: data,
  ),
  type: DioExceptionType.badResponse,
);

class FakeRemote extends TarotReadingRemoteDataSource {
  FakeRemote() : super(Dio());

  Object? deepError;
  final List<TarotReadingModel> gets = [];
  int getCalls = 0;
  final List<String> reportedTransactions = [];
  Map<String, Object?>? createdBody;

  @override
  Future<TarotReadingModel> create({
    required String spread,
    required List<Map<String, Object>> cards,
    required String language,
    String? question,
  }) async {
    createdBody = {
      'spread': spread,
      'cards': cards,
      'language': language,
      'question': question,
    };
    return readingWith();
  }

  @override
  Future<TarotReadingModel> get(String id) async {
    getCalls++;
    return gets.length > 1 ? gets.removeAt(0) : gets.first;
  }

  @override
  Future<DeepReadingModel> deep(String id) async {
    if (deepError != null) throw deepError!;
    return sampleDeep;
  }

  @override
  Future<TarotReadingModel> reportAdReward(
    String id,
    String transactionId,
  ) async {
    reportedTransactions.add(transactionId);
    return readingWith(watched: reportedTransactions.length);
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
class FakeReadings implements TarotReadingContract {
  FakeReadings({this.outcome});

  /// Fixed outcome; null → reward and count one more video.
  AdRewardOutcome? outcome;
  TarotReadingModel current = readingWith();
  DeepReadingResult deepResult = const DeepReady(sampleDeep);
  int creates = 0;

  @override
  Future<TarotReadingModel> create(
    SpreadReading reading,
    String language,
  ) async {
    creates++;
    return current;
  }

  @override
  Future<TarotReadingModel> get(String id) async => current;

  @override
  Future<DeepReadingResult> deep(String id) async => deepResult;

  @override
  Future<AdRewardOutcome> watchAd(TarotReadingModel reading) async {
    final fixed = outcome;
    if (fixed != null) return fixed;
    final watched = reading.adsWatched + 1;
    current = readingWith(watched: watched, unlocked: watched >= 3);
    return AdRewarded(current);
  }

  @override
  Future<TarotReadingModel?> recordReward(
    String readingId, {
    required int before,
  }) async => null;
}

TarotCardModel card(String id) => TarotCardModel(
  id: id,
  arcana: TarotArcana.major,
  number: 0,
  name: id,
  keywords: const [],
  upright: '',
  reversed: '',
  question: '',
  yesNo: YesNo.yes,
);

final spread = SpreadReading(
  type: SpreadType.ppf,
  cards: [
    DrawnCard(card('major_00')),
    DrawnCard(card('cups_01'), reversed: true),
    DrawnCard(card('major_17')),
  ],
  question: '  Will it work?  ',
);

void main() {
  group('TarotReadingRepository', () {
    late FakeRemote remote;
    late FakeAds ads;

    TarotReadingRepository repo({bool trustClient = true}) =>
        TarotReadingRepository(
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

    test('create sends spread, cards in order and trimmed question', () async {
      await repo().create(spread, 'az');
      expect(remote.createdBody, {
        'spread': 'ppf',
        'cards': [
          {'id': 'major_00', 'reversed': false},
          {'id': 'cups_01', 'reversed': true},
          {'id': 'major_17', 'reversed': false},
        ],
        'language': 'az',
        'question': 'Will it work?',
      });
    });

    test('deep maps success / 403 locked / 503 busy', () async {
      expect(await repo().deep('r1'), isA<DeepReady>());

      remote.deepError = dioError(403, {
        'code': 'locked',
        'adsWatched': 2,
        'adsRequired': 3,
      });
      final locked = await repo().deep('r1');
      expect(locked, isA<DeepLocked>());
      expect((locked as DeepLocked).adsWatched, 2);
      expect(locked.adsRequired, 3);

      remote.deepError = dioError(503);
      expect(await repo().deep('r1'), isA<DeepBusy>());
    });

    test('deep rethrows other errors', () async {
      remote.deepError = dioError(500);
      expect(repo().deep('r1'), throwsA(isA<DioException>()));
    });

    test('no session → TarotReadingUnavailable', () async {
      final offline = TarotReadingRepository(
        remote,
        ads,
        FakeSession(ok: false),
        trustClient: true,
      );
      expect(
        offline.create(spread, 'az'),
        throwsA(isA<TarotReadingUnavailable>()),
      );
    });

    test('ad gets our user id and the reading id', () async {
      await repo().watchAd(readingWith());
      expect(ads.shown, [('user-1', 'r1')]);
    });

    test('dev path reports the reward itself, no polling', () async {
      final outcome = await repo().watchAd(readingWith());
      expect(outcome, isA<AdRewarded>());
      expect((outcome as AdRewarded).reading.adsWatched, 1);
      expect(remote.reportedTransactions, hasLength(1));
      expect(remote.getCalls, 0);
    });

    test('polling path waits until adsWatched increases', () async {
      remote.gets.addAll([
        readingWith(),
        readingWith(),
        readingWith(watched: 1),
      ]);
      final outcome = await repo(trustClient: false).watchAd(readingWith());
      expect(outcome, isA<AdRewarded>());
      expect((outcome as AdRewarded).reading.adsWatched, 1);
      expect(remote.getCalls, 3);
      expect(remote.reportedTransactions, isEmpty);
    });

    test('polling path gives up when the server never counts it', () async {
      remote.gets.add(readingWith());
      final outcome = await repo(trustClient: false).watchAd(readingWith());
      expect(outcome, isA<AdNotVerified>());
      expect(remote.reportedTransactions, isEmpty);
    });

    test('failed ad load / dismissed are not reported', () async {
      ads.result = RewardedAdResult.failedToLoad;
      expect(await repo().watchAd(readingWith()), isA<AdUnavailable>());
      ads.result = RewardedAdResult.dismissed;
      expect(await repo().watchAd(readingWith()), isA<AdDismissed>());
      expect(remote.reportedTransactions, isEmpty);
    });

    test('no user id → no ad', () async {
      final noUser = TarotReadingRepository(
        remote,
        ads,
        FakeSession(),
        trustClient: true,
        userId: () => null,
      );
      expect(await noUser.watchAd(readingWith()), isA<AdUnavailable>());
      expect(ads.shown, isEmpty);
    });
  });

  test('jwtSubject reads sub', () {
    String part(Object o) =>
        base64Url.encode(utf8.encode(jsonEncode(o))).replaceAll('=', '');
    final token = '${part({'alg': 'HS256'})}.${part({'sub': 'u-42'})}.sig';
    expect(jwtSubject(token), 'u-42');
    expect(jwtSubject('nope'), isNull);
    expect(jwtSubject(null), isNull);
  });

  test('TarotReadingModel parses the contract', () {
    final model = TarotReadingModel.fromJson(const {
      'id': 'r1',
      'spread': 'love',
      'unlocked': true,
      'unlockedBy': 'premium',
      'adsWatched': 0,
      'adsRequired': 3,
      'deep': {
        'overview': 'o',
        'cards': [
          {'position': 'you', 'title': 't', 'body': 'b'},
        ],
        'advice': 'a',
        'answer': null,
      },
    });
    expect(model.unlockedBy, UnlockSource.premium);
    expect(model.deep!.cards.single.title, 't');
    expect(model.deep!.answer, isNull);
  });

  group('DeepUnlockCubit', () {
    test('progress 0 → 3 unlocks', () async {
      final readings = FakeReadings();
      final cubit = DeepUnlockCubit(readings, readingWith());
      expect(cubit.state.watched, 0);
      expect(cubit.state.nextVideo, 1);

      await cubit.watch();
      expect(cubit.state.watched, 1);
      expect(cubit.state.nextVideo, 2);
      await cubit.watch();
      expect(cubit.state.watched, 2);
      expect(cubit.state.unlocked, isFalse);
      await cubit.watch();
      expect(cubit.state.watched, 3);
      expect(cubit.state.unlocked, isTrue);
      expect(cubit.state.error, isNull);

      // Nothing more to watch once unlocked.
      await cubit.watch();
      expect(cubit.state.watched, 3);
      await cubit.close();
    });

    test('failed ad load keeps progress and shows "no ad"', () async {
      final cubit = DeepUnlockCubit(
        FakeReadings(outcome: const AdUnavailable()),
        readingWith(watched: 1),
      );
      await cubit.watch();
      expect(cubit.state.watched, 1);
      expect(cubit.state.watching, isFalse);
      expect(cubit.state.error, DeepUnlockError.noAd);
      await cubit.close();
    });

    test('dismissed and not verified map to their errors', () async {
      final readings = FakeReadings(outcome: const AdDismissed());
      final cubit = DeepUnlockCubit(readings, readingWith());
      await cubit.watch();
      expect(cubit.state.error, DeepUnlockError.dismissed);
      readings.outcome = const AdNotVerified();
      await cubit.watch();
      expect(cubit.state.error, DeepUnlockError.notVerified);
      await cubit.close();
    });

    test('refresh picks up a late server-side confirmation', () async {
      final readings = FakeReadings()..current = readingWith(watched: 2);
      final cubit = DeepUnlockCubit(readings, readingWith(watched: 1));
      await cubit.refresh();
      expect(cubit.state.watched, 2);
      await cubit.close();
    });
  });

  group('server reading cubits', () {
    setUp(() async {
      await locator.reset();
      locator.registerSingleton<InternetCheckerService>(FakeInternet());
    });

    test('TarotReadingCubit creates once, retries with GET', () async {
      final readings = FakeReadings();
      final cubit = TarotReadingCubit(readings, spread, language: () => 'az');
      await cubit.load();
      expect(cubit.state, isA<Success<TarotReadingModel>>());
      await cubit.load();
      expect(readings.creates, 1);
      await cubit.close();
    });

    test('TarotReadingCubit offline → network failure', () async {
      final cubit = TarotReadingCubit(
        _ThrowingReadings(),
        spread,
        language: () => 'az',
      );
      await cubit.load();
      final state = cubit.state as Failure<TarotReadingModel>;
      expect(state.failure.messageKey, LocaleKeys.errorNetwork);
      await cubit.close();
    });

    test('DeepReadingCubit: ready / busy / locked', () async {
      final readings = FakeReadings();
      final args = DeepReadingArgs(
        spread: spread,
        reading: readingWith(unlocked: true),
      );
      var cubit = DeepReadingCubit(readings, args);
      await cubit.load();
      expect(cubit.data, sampleDeep);
      await cubit.close();

      readings.deepResult = const DeepBusy();
      cubit = DeepReadingCubit(readings, args);
      await cubit.load();
      expect(
        (cubit.state as Failure<DeepReadingModel>).failure.messageKey,
        LocaleKeys.tarotDeepPreparing,
      );
      await cubit.close();

      readings.deepResult = const DeepLocked(adsWatched: 1, adsRequired: 3);
      cubit = DeepReadingCubit(readings, args);
      await cubit.load();
      expect(
        (cubit.state as Failure<DeepReadingModel>).failure.messageKey,
        LocaleKeys.tarotDeepLocked,
      );
      await cubit.close();
    });

    test(
      'DeepReadingCubit uses a deep reading the server already sent',
      () async {
        final readings = FakeReadings()..deepResult = const DeepBusy();
        final cubit = DeepReadingCubit(
          readings,
          DeepReadingArgs(
            spread: spread,
            reading: readingWith(unlocked: true, deep: sampleDeep),
          ),
        );
        await cubit.load();
        expect(cubit.data, sampleDeep);
        await cubit.close();
      },
    );
  });

  group('unlock sheet', () {
    setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

    testWidgets('third video closes the sheet with the unlocked reading', (
      tester,
    ) async {
      final readings = FakeReadings();
      await locator.reset();
      locator.registerFactoryParam<DeepUnlockCubit, TarotReadingModel, void>(
        (reading, _) => DeepUnlockCubit(readings, reading),
      );
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      DeepUnlockSheetResult? result;
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('az'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () async => result = await showDeepUnlockSheet(
                    context,
                    readingWith(),
                  ),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      );
      for (var i = 0; i < 10; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump();
      }

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.text('Video izlə (1/3)'), findsOneWidget);

      for (var n = 1; n <= 3; n++) {
        await tester.tap(find.textContaining('Video izlə'));
        await tester.pumpAndSettle();
      }
      expect(find.textContaining('Video izlə'), findsNothing);
      expect(result, isNotNull);
      expect(result!.reading.unlocked, isTrue);
      expect(result!.premiumRequested, isFalse);
      expect(tester.takeException(), isNull);
    });
  });
}

class _ThrowingReadings extends FakeReadings {
  @override
  Future<TarotReadingModel> create(SpreadReading reading, String language) =>
      throw const TarotReadingUnavailable();
}
