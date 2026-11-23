import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hesperis/core/astro/cosmos/natal_chart.dart';
import 'package:hesperis/core/astro/cosmos/planets.dart';
import 'package:hesperis/core/astro/moon_calculator.dart';
import 'package:hesperis/core/astro/zodiac.dart';
import 'package:hesperis/core/base/hive/base_hive.dart';
import 'package:hesperis/core/di/locator.dart';
import 'package:hesperis/core/services/token_storage_service.dart';
import 'package:hesperis/data/data_sources/local/astro/astro_cache_data_source.dart';
import 'package:hesperis/data/data_sources/remote/account/account_remote_data_source.dart';
import 'package:hesperis/data/data_sources/remote/astro/astro_remote_data_source.dart';
import 'package:hesperis/data/data_sources/remote/auth/auth_remote_data_source.dart';
import 'package:hesperis/data/data_sources/remote/places/places_remote_data_source.dart';
import 'package:hesperis/data/models/astro/astro_event_model.dart';
import 'package:hesperis/data/models/local/settings_local_model.dart';
import 'package:hesperis/data/models/local/user_profile_local_model.dart';
import 'package:hesperis/data/repositories/astro/astro_repository.dart';
import 'package:hesperis/data/repositories/places/places_repository.dart';
import 'package:hesperis/data/repositories/session/session_repository.dart';
import 'package:hive_ce/hive.dart';

/// Scripted HTTP: maps "METHOD path" to a response (or throws).
class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.routes);

  final Map<String, ResponseBody Function()> routes;
  final calls = <String>[];
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final key = '${options.method} ${options.path}';
    calls.add(key);
    requests.add(options);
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

const _bakuPlace = {
  'id': 587084,
  'name': 'Bakı',
  'region': 'Baki',
  'countryCode': 'AZ',
  'country': 'Azərbaycan',
  'latitude': 40.37767,
  'longitude': 49.89201,
  'timezone': 'Asia/Baku',
};

final _profile = UserProfileLocalModel(
  name: 'N',
  birthDate: DateTime(1997, 11, 14),
  birthHour: 8,
  birthMinute: 30,
  birthPlace: 'Bakı',
  latitude: 40.37767,
  longitude: 49.89201,
  timezone: 'Asia/Baku',
);

/// A server chart: every planet in Capricorn except the Sun (Scorpio),
/// ascendant 3° Sagittarius, equal-ish houses.
Map<String, dynamic> _natalJson() => {
  'utc': '1997-11-14T04:30:00.000Z',
  'timeKnown': true,
  'placeKnown': true,
  'houseSystem': 'placidus',
  'ascendant': {'longitude': 243.7, 'sign': 'sagittarius', 'degree': 3.7},
  'midheaven': {'longitude': 169.9, 'sign': 'virgo', 'degree': 19.9},
  'northNode': {'longitude': 166.3, 'sign': 'virgo', 'degree': 16.3},
  'planets': [
    for (final p in Planet.values)
      {
        'planet': p.name,
        'longitude': p == Planet.sun ? 231.8 : 280.0 + p.index,
        'sign': p == Planet.sun ? 'scorpio' : 'capricorn',
        'degree': 1.0,
        'speed': p == Planet.saturn ? -0.05 : 1.0,
        'retrograde': p == Planet.saturn,
        'house': p == Planet.sun ? 12 : 2,
      },
  ],
  'houses': [
    for (var h = 12; h >= 1; h--)
      {
        'house': h,
        'longitude': (243.7 + (h - 1) * 30) % 360,
        'sign': 'aries',
        'degree': 0,
      },
  ],
  'aspects': [
    {'a': 'mars', 'b': 'venus', 'type': 'conjunction', 'orb': 1.0},
    {'a': 'pluto', 'b': 'ascendant', 'type': 'conjunction', 'orb': 0.2},
    {'a': 'sun', 'b': 'moon', 'type': 'sextile', 'orb': 0.5},
  ],
  'elements': {'fire': 0, 'earth': 9, 'air': 0, 'water': 1},
  'modalities': {'cardinal': 9, 'fixed': 1, 'mutable': 0},
};

const _calendarJson = {
  'month': '2026-11',
  'events': [
    {'type': 'newMoon', 'at': '2026-11-09T07:02:42.392Z', 'sign': 'scorpio'},
    {
      'type': 'stationDirect',
      'at': '2026-11-14T00:22:00.000Z',
      'planet': 'venus',
      'sign': 'libra',
    },
    {
      'type': 'lunarEclipse',
      'at': '2026-11-24T14:54:04.191Z',
      'kind': 'penumbral',
      'sign': 'gemini',
    },
    {'type': 'somethingNew', 'at': '2026-11-25T00:00:00.000Z'},
    {
      'type': 'ingress',
      'at': '2026-11-25T23:38:00.000Z',
      'planet': 'mars',
      'sign': 'virgo',
      'retrograde': false,
    },
  ],
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory dir;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('astro_sync');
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

  AstroRepository astroRepo(_FakeAdapter adapter) {
    final dio = _dio(adapter);
    return AstroRepository(
      AstroRemoteDataSource(dio),
      AstroCacheDataSource(boxName: 'astro_test'),
      SessionRepository(AuthRemoteDataSource(dio)),
    );
  }

  group('profile', () {
    test('old JSON without coordinates still loads', () {
      final p = UserProfileLocalModel.fromJson(const {
        'name': 'A',
        'birth_date': '1990-01-02',
        'birth_hour': null,
        'birth_minute': null,
        'birth_place': 'Gəncə',
        'interests': ['love'],
        'relationship': null,
      });
      expect(p.birthPlace, 'Gəncə');
      expect(p.hasCoordinates, isFalse);
      expect(p.canComputeAscendant, isFalse);
    });

    test('coordinates survive a JSON round trip', () {
      final back = UserProfileLocalModel.fromJson(
        jsonDecode(jsonEncode(_profile.toJson())),
      );
      expect(back, _profile);
      expect(back.timezone, 'Asia/Baku');
      expect(back.canComputeAscendant, isTrue);
    });

    test('profile sync sends coordinates and timezone', () async {
      final adapter = _FakeAdapter({'PUT /me/profile': () => _json(200, {})});
      await AccountRemoteDataSource(_dio(adapter)).putProfile(_profile, 'az');
      final body = adapter.requests.single.data as Map<String, dynamic>;
      expect(body['birthPlace'], 'Bakı');
      expect(body['latitude'], 40.37767);
      expect(body['longitude'], 49.89201);
      expect(body['timezone'], 'Asia/Baku');
      expect(body['birthTime'], '08:30');
    });

    test('free-text place sends no coordinates', () async {
      final adapter = _FakeAdapter({'PUT /me/profile': () => _json(200, {})});
      await AccountRemoteDataSource(_dio(adapter)).putProfile(
        UserProfileLocalModel(
          name: 'N',
          birthDate: DateTime(1997, 11, 14),
          birthPlace: 'Kənd',
        ),
        'az',
      );
      final body = adapter.requests.single.data as Map<String, dynamic>;
      expect(body.containsKey('latitude'), isFalse);
      expect(body.containsKey('timezone'), isFalse);
    });
  });

  group('PlacesRepository', () {
    test('parses results and caches per query and language', () async {
      final adapter = _FakeAdapter({
        'POST /auth/anonymous': () => _json(201, _tokens),
        'GET /places/search': () => _json(200, [_bakuPlace]),
      });
      final dio = _dio(adapter);
      final repo = PlacesRepository(
        PlacesRemoteDataSource(dio),
        SessionRepository(AuthRemoteDataSource(dio)),
      );

      final a = await repo.search('Bakı', 'az');
      final b = await repo.search(' bakı ', 'az');

      expect(a!.single.name, 'Bakı');
      expect(a.single.timezone, 'Asia/Baku');
      expect(a.single.subtitle, 'Baki, Azərbaycan');
      expect(identical(a, b), isTrue);
      final get = adapter.requests.singleWhere((r) => r.method == 'GET');
      expect(get.queryParameters, {'q': 'Bakı', 'lang': 'az', 'limit': 8});
    });

    test('short query never hits the network', () async {
      final adapter = _FakeAdapter({});
      final dio = _dio(adapter);
      final repo = PlacesRepository(
        PlacesRemoteDataSource(dio),
        SessionRepository(AuthRemoteDataSource(dio)),
      );
      expect(await repo.search('B', 'az'), isEmpty);
      expect(adapter.calls, isEmpty);
    });

    test('offline → null so the UI can keep the typed text', () async {
      final adapter = _FakeAdapter({});
      final dio = _dio(adapter);
      final repo = PlacesRepository(
        PlacesRemoteDataSource(dio),
        SessionRepository(AuthRemoteDataSource(dio)),
      );
      expect(await repo.search('Bakı', 'az'), isNull);
    });
  });

  group('AstroRepository natal chart', () {
    test('posts birth data and maps houses and ascendant', () async {
      final adapter = _FakeAdapter({
        'POST /auth/anonymous': () => _json(201, _tokens),
        'POST /astro/natal': () => _json(200, _natalJson()),
      });
      final repo = astroRepo(adapter);

      final chart = await repo.natalChart(_profile);

      final body =
          adapter.requests.singleWhere((r) => r.path == '/astro/natal').data
              as Map<String, dynamic>;
      expect(body, {
        'birthDate': '1997-11-14',
        'birthTime': '08:30',
        'latitude': 40.37767,
        'longitude': 49.89201,
        'timezone': 'Asia/Baku',
      });
      expect(chart.exact, isTrue);
      expect(chart.ascendant!.sign, ZodiacSign.sagittarius);
      expect(chart.ascendant!.degreeInSign, 3);
      expect(chart.midheaven!.sign, ZodiacSign.virgo);
      expect(chart.houses, hasLength(12));
      expect(chart.houses!.first.longitude, closeTo(243.7, 1e-9));
      expect(chart.of(Planet.sun).house, 12);
      expect(chart.of(Planet.saturn).retrograde, isTrue);
      expect(chart.inHouse(2), hasLength(9));
      // Point aspects are dropped; tightest first.
      expect(chart.aspects.map((a) => a.type), [
        AspectType.sextile,
        AspectType.conjunction,
      ]);

      // Memory cache: no second request.
      await repo.natalChart(_profile);
      expect(
        adapter.calls.where((c) => c == 'POST /astro/natal'),
        hasLength(1),
      );
    });

    test('works offline after the first fetch (Hive cache)', () async {
      await astroRepo(
        _FakeAdapter({
          'POST /auth/anonymous': () => _json(201, _tokens),
          'POST /astro/natal': () => _json(200, _natalJson()),
        }),
      ).natalChart(_profile);

      final offline = _FakeAdapter({});
      final repo = astroRepo(offline);
      final cached = await repo.cachedNatalChart(_profile);
      final chart = await repo.natalChart(_profile);

      expect(cached!.ascendant!.sign, ZodiacSign.sagittarius);
      expect(chart.exact, isTrue);
      expect(offline.calls, isEmpty);
    });

    test('other birth data is not served from the cache', () async {
      await astroRepo(
        _FakeAdapter({
          'POST /auth/anonymous': () => _json(201, _tokens),
          'POST /astro/natal': () => _json(200, _natalJson()),
        }),
      ).natalChart(_profile);

      final repo = astroRepo(_FakeAdapter({}));
      final other = UserProfileLocalModel(
        name: 'N',
        birthDate: DateTime(1997, 11, 14),
        birthHour: 9,
        birthMinute: 0,
      );
      expect(await repo.cachedNatalChart(other), isNull);
    });

    test('offline with no cache → on-device chart', () async {
      final chart = await astroRepo(_FakeAdapter({})).natalChart(_profile);
      expect(chart.exact, isFalse);
      expect(chart.ascendant, isNull);
      expect(chart.houses, isNull);
      expect(chart.of(Planet.sun).sign, ZodiacSign.scorpio);
    });

    test('without a place the phone offset for the birth date is sent', () {
      final body = AstroRemoteDataSource.natalBody(
        UserProfileLocalModel(name: 'N', birthDate: DateTime(2001, 2, 3)),
      );
      expect(body, {
        'birthDate': '2001-02-03',
        'utcOffsetMinutes': DateTime(2001, 2, 3, 12).timeZoneOffset.inMinutes,
      });
    });
  });

  group('AstroRepository sky and calendar', () {
    test('sky parses Moon, retrogrades and aspects', () async {
      final adapter = _FakeAdapter({
        'POST /auth/anonymous': () => _json(201, _tokens),
        'GET /astro/sky': () => _json(200, {
          'at': '2026-11-22T12:00:00.000Z',
          'planets': [
            for (final p in Planet.values)
              {
                'planet': p.name,
                'longitude': p == Planet.venus ? 204.2 : 10.0,
                'sign': 'aries',
                'degree': 10,
                'speed': 1,
                'retrograde': p == Planet.saturn,
              },
          ],
          'moon': {
            'phase': 'waxingGibbous',
            'angle': 150.9,
            'illumination': 0.936,
            'sign': 'taurus',
          },
          'retrogrades': ['saturn', 'chiron'],
          'aspects': [
            {'a': 'sun', 'b': 'mars', 'type': 'square', 'orb': 1.62},
          ],
        }),
      });
      final sky = await astroRepo(adapter).sky(DateTime.utc(2026, 11, 22, 12));

      expect(sky!.moonPhase, MoonPhase.waxingGibbous);
      expect(sky.moonSign, ZodiacSign.taurus);
      expect(sky.retrogrades, [Planet.saturn]);
      expect(sky.of(Planet.venus)!.sign, ZodiacSign.libra);
      expect(sky.aspects.single.type, AspectType.square);
      final get = adapter.requests.singleWhere((r) => r.method == 'GET');
      expect(get.queryParameters['at'], '2026-11-22T12:00:00.000Z');
    });

    test('sky offline → null', () async {
      expect(await astroRepo(_FakeAdapter({})).sky(DateTime.utc(2026)), isNull);
    });

    test('calendar parses events, skips unknown types, caches', () async {
      final adapter = _FakeAdapter({
        'POST /auth/anonymous': () => _json(201, _tokens),
        'GET /astro/calendar': () => _json(200, _calendarJson),
      });
      final repo = astroRepo(adapter);

      // Not cached yet and network not allowed.
      expect(await repo.calendar(2026, 11, cachedOnly: true), isNull);

      final events = await repo.calendar(2026, 11);
      expect(events!.map((e) => e.type), [
        AstroEventType.newMoon,
        AstroEventType.stationDirect,
        AstroEventType.lunarEclipse,
        AstroEventType.ingress,
      ]);
      expect(events[0].at, DateTime.utc(2026, 11, 9, 7, 2, 42, 392));
      expect(events[1].planet, Planet.venus);
      expect(events[2].eclipseKind, EclipseKind.penumbral);
      expect(events[3].sign, ZodiacSign.virgo);
      final get = adapter.requests.singleWhere((r) => r.method == 'GET');
      expect(get.queryParameters, {'month': '2026-11'});

      // A fresh repository reads it from Hive without the network.
      final offline = _FakeAdapter({});
      final again = await astroRepo(offline)
          .calendar(2026, 11, cachedOnly: true);
      expect(again, events);
      expect(offline.calls, isEmpty);
    });

    test('month overflow is normalised (13 → next January)', () {
      expect(
        AstroRepository.monthKey(2026, 13),
        AstroRepository.monthKey(2027, 1),
      );
    });
  });
}
