import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:hesperis/core/astro/zodiac.dart';
import 'package:hesperis/core/base/hive/base_hive.dart';
import 'package:hesperis/core/controllers/session_controller.dart';
import 'package:hesperis/core/controllers/settings_controller.dart';
import 'package:hesperis/core/di/locator.dart';
import 'package:hesperis/core/services/token_storage_service.dart';
import 'package:hesperis/data/data_sources/local/me/me_local_data_source.dart';
import 'package:hesperis/data/data_sources/remote/account/account_remote_data_source.dart';
import 'package:hesperis/data/data_sources/remote/auth/auth_remote_data_source.dart';
import 'package:hesperis/data/data_sources/remote/horoscope/horoscope_remote_data_source.dart';
import 'package:hesperis/data/models/content/horoscope_model.dart';
import 'package:hesperis/data/models/local/settings_local_model.dart';
import 'package:hesperis/data/models/remote/response/horoscope_response.dart';
import 'package:hesperis/data/repositories/account/account_repository.dart';
import 'package:hesperis/data/contracts/horoscope/horoscope_contract.dart';
import 'package:hesperis/data/repositories/horoscope/horoscope_repository.dart';
import 'package:hesperis/data/repositories/me/me_repository.dart';
import 'package:hesperis/data/repositories/session/session_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';

/// Scripted HTTP: maps "METHOD path" to a response (or throws).
class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.routes);

  final Map<String, ResponseBody Function()> routes;
  final calls = <String>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final key = '${options.method} ${options.path}';
    calls.add(key);
    await Future<void>.delayed(const Duration(milliseconds: 5));
    final route = routes[key];
    if (route == null) {
      throw DioException.connectionError(
        requestOptions: options,
        reason: 'offline',
      );
    }
    return route();
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _json(int status, Object body) => ResponseBody.fromString(
  jsonEncode(body),
  status,
  headers: {
    Headers.contentTypeHeader: [Headers.jsonContentType],
  },
);

Dio _dio(_FakeAdapter adapter) =>
    Dio(BaseOptions(baseUrl: 'http://api.test'))..httpClientAdapter = adapter;

const _tokens = {
  'accessToken': 'access-1',
  'refreshToken': 'refresh-1',
  'userId': 'u1',
};

const _horoscopeJson = {
  'sign': 'scorpio',
  'period': 'week',
  'periodStart': '2026-11-16',
  'language': 'az',
  'generator': 'sample',
  'summary': 'Serverdən gələn mətn.',
  'ratings': {'love': 4, 'career': 3, 'health': 5, 'energy': 2},
  'lucky': {
    'colorName': 'Lavanda',
    'color': '#C9B8F0',
    'number': 7,
    'time': '19:00–21:00',
  },
  'sections': {
    'general': {'score': 80, 'headline': 'H', 'body': 'B'},
    'love': {'score': 70, 'headline': 'H', 'body': 'B'},
    'career': {'score': 60, 'headline': 'H', 'body': 'B'},
    'money': {'score': 65, 'headline': 'H', 'body': 'B'},
    'health': {'score': 90, 'headline': 'H', 'body': 'B'},
  },
  'dos': ['a', 'b', 'c'],
  'donts': ['x', 'y', 'z'],
  'transit': {'title': 'Mars Şirdə', 'body': 'Cəsarət artır'},
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory dir;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('sync');
    Hive.init(dir.path);
    FlutterSecureStorage.setMockInitialValues({});
    await locator.reset();
    locator
      ..registerSingleton(
        BaseHive<SettingsLocalModel>(
          await Hive.openBox<String>('settings'),
          SettingsLocalModel.fromJson,
        ),
      )
      ..registerSingleton(TokenStorageService(const FlutterSecureStorage()));
  });

  tearDown(() async {
    await Hive.close();
    await dir.delete(recursive: true);
  });

  group('SessionRepository', () {
    test('concurrent callers create exactly one anonymous account', () async {
      final adapter = _FakeAdapter({
        'POST /auth/anonymous': () => _json(201, _tokens),
      });
      final repo = SessionRepository(AuthRemoteDataSource(_dio(adapter)));

      final results = await Future.wait([
        repo.ensureSession(),
        repo.ensureSession(),
        repo.ensureSession(),
      ]);

      expect(results, everyElement(isTrue));
      expect(adapter.calls, ['POST /auth/anonymous']);
      expect(SessionController.accessToken, 'access-1');
      expect(SettingsController.settings.installationId, hasLength(32));
      expect(await repo.ensureSession(), isTrue);
      expect(adapter.calls, hasLength(1));
    });

    test('offline: no session, no tokens, retried next time', () async {
      final adapter = _FakeAdapter({});
      final repo = SessionRepository(AuthRemoteDataSource(_dio(adapter)));

      expect(await repo.ensureSession(), isFalse);
      expect(SessionController.isLoggedIn, isFalse);
      expect(await repo.ensureSession(), isFalse);
      expect(adapter.calls, hasLength(2));
    });
  });

  test('server horoscope JSON maps onto HoroscopeModel', () {
    final m = HoroscopeResponse.parse(_horoscopeJson);
    expect(m.sign, ZodiacSign.scorpio);
    expect(m.period, HoroscopePeriod.week);
    expect(m.date, DateTime(2026, 11, 16));
    expect(m.luckyColor, 0xFFC9B8F0);
    expect(m.sections, hasLength(5));
    expect(m.transitTitle, 'Mars Şirdə');
  });

  group('HoroscopeRepository', () {
    test('uses the server and caches the reading', () async {
      final adapter = _FakeAdapter({
        'POST /auth/anonymous': () => _json(201, _tokens),
        'GET /horoscopes/scorpio': () => _json(200, _horoscopeJson),
      });
      final dio = _dio(adapter);
      final repo = HoroscopeRepository(
        HoroscopeRemoteDataSource(dio),
        SessionRepository(AuthRemoteDataSource(dio)),
      );

      final a = await repo.horoscope(
        ZodiacSign.scorpio,
        HoroscopePeriod.week,
        DateTime(2026, 11, 21),
        'az',
      );
      final b = await repo.horoscope(
        ZodiacSign.scorpio,
        HoroscopePeriod.week,
        DateTime(2026, 11, 21),
        'az',
      );

      expect(a.summary, 'Serverdən gələn mətn.');
      expect(identical(a, b), isTrue);
      expect(adapter.calls.where((c) => c.startsWith('GET')), hasLength(1));
    });

    test('never makes up a reading when the server is down', () async {
      final adapter = _FakeAdapter({});
      final dio = _dio(adapter);
      final repo = HoroscopeRepository(
        HoroscopeRemoteDataSource(dio),
        SessionRepository(AuthRemoteDataSource(dio)),
      );

      await expectLater(
        repo.horoscope(
          ZodiacSign.leo,
          HoroscopePeriod.day,
          DateTime(2026, 11, 21),
          'az',
        ),
        throwsA(isA<HoroscopeUnavailable>()),
      );
    });

    test('a reading still being written surfaces as an error', () async {
      final adapter = _FakeAdapter({
        'POST /auth/anonymous': () => _json(201, _tokens),
        'GET /horoscopes/leo': () => _json(503, {
          'statusCode': 503,
          'message': 'Horoscope is being prepared, try again shortly',
        }),
      });
      final dio = _dio(adapter);
      final repo = HoroscopeRepository(
        HoroscopeRemoteDataSource(dio),
        SessionRepository(AuthRemoteDataSource(dio)),
      );
      await expectLater(
        repo.horoscope(
          ZodiacSign.leo,
          HoroscopePeriod.day,
          DateTime(2026, 11, 21),
          'az',
        ),
        throwsA(isA<DioException>()),
      );
    });
  });

  group('account deletion', () {
    Future<void> signedIn() =>
        SessionController.saveTokens(access: 'a', refresh: 'r');

    test('no server account → nothing to delete', () async {
      final adapter = _FakeAdapter({});
      await AccountRepository(AccountRemoteDataSource(_dio(adapter)))
          .deleteRemote();
      expect(adapter.calls, isEmpty);
    });

    test('401 means already deleted', () async {
      await signedIn();
      final adapter = _FakeAdapter({
        'DELETE /me': () => _json(401, {'message': 'gone'}),
      });
      await AccountRepository(AccountRemoteDataSource(_dio(adapter)))
          .deleteRemote();
      expect(adapter.calls, ['DELETE /me']);
    });

    test('server unreachable → local data is kept', () async {
      await signedIn();
      final account = AccountRepository(
        AccountRemoteDataSource(_dio(_FakeAdapter({}))),
      );
      var wiped = false;
      final me = MeRepository(MeLocalDataSource(), [
        () async => wiped = true,
      ], account.deleteRemote);

      await expectLater(me.deleteAccount(), throwsA(isA<DioException>()));
      expect(wiped, isFalse);
      expect(SessionController.isLoggedIn, isTrue);
    });
  });
}
