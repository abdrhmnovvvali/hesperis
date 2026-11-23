import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hesperis/core/astro/cosmos/natal_chart.dart';
import 'package:hesperis/core/astro/cosmos/planets.dart';
import 'package:hesperis/core/astro/moon_calculator.dart';
import 'package:hesperis/core/astro/zodiac.dart';
import 'package:hesperis/core/base/cubit/base_cubit.dart';
import 'package:hesperis/core/base/hive/base_hive.dart';
import 'package:hesperis/core/di/locator.dart';
import 'package:hesperis/cubits/cosmos/natal/natal_chart_cubit.dart';
import 'package:hesperis/cubits/cosmos/transit/transit_alert_cubit.dart';
import 'package:hesperis/cubits/me/overview/me_overview_cubit.dart';
import 'package:hesperis/cubits/onboarding/onboarding_cubit.dart';
import 'package:hesperis/cubits/onboarding/reveal_chart_cubit.dart';
import 'package:hesperis/cubits/places/place_search_cubit.dart';
import 'package:hesperis/cubits/ritual/moon_calendar/moon_calendar_cubit.dart';
import 'package:hesperis/cubits/ritual/ritual_home/ritual_home_cubit.dart';
import 'package:hesperis/data/contracts/journal/journal_contract.dart';
import 'package:hesperis/data/contracts/places/places_contract.dart';
import 'package:hesperis/data/contracts/profile/profile_contract.dart';
import 'package:hesperis/data/contracts/ritual/manifest_contract.dart';
import 'package:hesperis/data/contracts/ritual/vision_board_contract.dart';
import 'package:hesperis/data/data_sources/local/ritual/moon_cycle.dart';
import 'package:hesperis/data/models/astro/astro_event_model.dart';
import 'package:hesperis/data/models/astro/sky_model.dart';
import 'package:hesperis/data/models/local/journal_entry_model.dart';
import 'package:hesperis/data/models/local/ritual/manifest_state_model.dart';
import 'package:hesperis/data/models/local/ritual/vision_board_model.dart';
import 'package:hesperis/data/models/local/settings_local_model.dart';
import 'package:hesperis/data/models/local/user_profile_local_model.dart';
import 'package:hesperis/data/models/places/place_model.dart';
import 'package:hive_ce/hive.dart';

import '../fakes/fake_astro.dart';
import '../fakes/fake_notifications.dart';
import '../me/fakes.dart';

class _Places implements PlacesContract {
  _Places({this.offline = false});

  final bool offline;
  final queries = <String>[];

  @override
  Future<List<PlaceModel>?> search(String query, String languageCode) async {
    queries.add(query);
    await Future<void>.delayed(const Duration(milliseconds: 5));
    if (offline) return null;
    return [
      PlaceModel(
        id: 1,
        name: query,
        countryCode: 'AZ',
        country: 'Azərbaycan',
        latitude: 40.4,
        longitude: 49.9,
        timezone: 'Asia/Baku',
      ),
    ];
  }
}

class _Profiles implements ProfileContract {
  _Profiles(this.current);

  @override
  final UserProfileLocalModel? current;

  @override
  Future<void> save(UserProfileLocalModel profile) async {}

  @override
  Future<void> syncPending() async {}
}

class _Manifest implements ManifestContract {
  @override
  Future<ManifestStateModel?> load(ManifestMethod method) async => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Vision implements VisionBoardContract {
  @override
  Future<VisionBoardModel> load() async => const VisionBoardModel();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Journal implements JournalContract {
  @override
  List<JournalEntryModel> entries({JournalType? type}) => const [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final _profile = UserProfileLocalModel(
  name: 'N',
  birthDate: DateTime(1997, 11, 14),
  birthHour: 8,
  birthMinute: 30,
  birthPlace: 'Bakı',
  latitude: 40.4,
  longitude: 49.9,
  timezone: 'Asia/Baku',
);

/// On-device positions plus server-only fields.
NatalChart _serverChart() {
  final base = NatalChart.compute(_profile.birthMoment);
  return NatalChart(
    birth: base.birth,
    positions: [
      for (final p in base.positions)
        PlanetPosition(planet: p.planet, longitude: p.longitude, house: 1),
    ],
    aspects: base.aspects,
    timeKnown: true,
    exact: true,
    ascendant: const ChartPoint(243.7),
    midheaven: const ChartPoint(169.9),
    houses: [for (var i = 0; i < 12; i++) ChartPoint((243.7 + i * 30) % 360)],
  );
}

SkyModel _sky({
  List<Planet> retro = const [],
  List<Aspect> aspects = const [],
}) => SkyModel(
  at: DateTime.utc(2026, 11, 22, 12),
  planets: [
    for (final p in Planet.values)
      PlanetPosition(
        planet: p,
        longitude: p == Planet.venus ? 204.2 : 10,
        retrograde: retro.contains(p),
      ),
  ],
  moonPhase: MoonPhase.waxingGibbous,
  moonIllumination: 0.9,
  moonSign: ZodiacSign.taurus,
  retrogrades: retro,
  aspects: aspects,
);

AstroEventModel _event(
  AstroEventType type,
  DateTime at, {
  Planet? planet,
  ZodiacSign? sign,
}) => AstroEventModel(type: type, at: at, planet: planet, sign: sign);

void main() {
  final now = DateTime.utc(2026, 11, 22, 12);

  group('TransitAlertCubit.pick', () {
    test('retrograde personal planet first, ends at its station', () {
      final alert = TransitAlertCubit.pick(
        _sky(retro: [Planet.saturn, Planet.venus]),
        [
          _event(
            AstroEventType.stationDirect,
            DateTime.utc(2026, 12, 20),
            planet: Planet.venus,
          ),
          _event(
            AstroEventType.ingress,
            DateTime.utc(2026, 11, 22, 7),
            planet: Planet.sun,
            sign: ZodiacSign.sagittarius,
          ),
        ],
        now,
      );
      expect(alert.kind, TransitAlertKind.retrograde);
      expect(alert.planet, Planet.venus);
      expect(alert.sign, ZodiacSign.libra);
      expect(alert.date, DateTime.utc(2026, 12, 20));
    });

    test('otherwise the nearest ingress within 3 days', () {
      final alert = TransitAlertCubit.pick(_sky(retro: [Planet.saturn]), [
        _event(
          AstroEventType.ingress,
          DateTime.utc(2026, 11, 22, 7),
          planet: Planet.sun,
          sign: ZodiacSign.sagittarius,
        ),
        _event(
          AstroEventType.ingress,
          DateTime.utc(2026, 11, 22, 10),
          planet: Planet.moon,
          sign: ZodiacSign.taurus,
        ),
        _event(
          AstroEventType.ingress,
          DateTime.utc(2026, 11, 26),
          planet: Planet.mars,
          sign: ZodiacSign.virgo,
        ),
      ], now);
      expect(alert.kind, TransitAlertKind.ingress);
      expect(alert.planet, Planet.sun);
      expect(alert.sign, ZodiacSign.sagittarius);
    });

    test('then a tight personal aspect, else Venus sign', () {
      const square = Aspect(
        a: Planet.sun,
        b: Planet.mars,
        type: AspectType.square,
        orb: 0.8,
      );
      final aspect = TransitAlertCubit.pick(
        _sky(aspects: const [square]),
        const [],
        now,
      );
      expect(aspect.kind, TransitAlertKind.aspect);
      expect(aspect.aspect, square);

      final quiet = TransitAlertCubit.pick(_sky(), const [], now);
      expect(quiet.kind, TransitAlertKind.planetIn);
      expect(quiet.planet, Planet.venus);
      expect(quiet.sign, ZodiacSign.libra);
    });

    test('cubit: server sky + calendar', () async {
      final astro = FakeAstro(
        skyModel: _sky(retro: [Planet.mercury]),
        months: {
          '2026-12': [
            _event(
              AstroEventType.stationDirect,
              DateTime.utc(2026, 12, 5),
              planet: Planet.mercury,
            ),
          ],
        },
      );
      final cubit = TransitAlertCubit(astro, now: () => now);
      await cubit.load();
      expect(cubit.data!.planet, Planet.mercury);
      expect(cubit.data!.date, DateTime.utc(2026, 12, 5));
      await cubit.close();
    });

    test('cubit offline: on-device retrograde check', () async {
      final cubit = TransitAlertCubit(FakeAstro(), now: () => now);
      await cubit.load();
      expect(cubit.state, isA<Success<TransitAlert?>>());
      expect(cubit.data, TransitAlertCubit.offline(now));
      await cubit.close();
    });
  });

  group('PlaceSearchCubit', () {
    test('debounces typing into one request', () async {
      final places = _Places();
      final cubit = PlaceSearchCubit(
        places,
        'az',
        debounce: const Duration(milliseconds: 20),
      );
      cubit
        ..query('Ba')
        ..query('Bak')
        ..query('Bakı');
      await Future<void>.delayed(const Duration(milliseconds: 80));
      expect(places.queries, ['Bakı']);
      expect(cubit.data!.places.single.name, 'Bakı');
      expect(cubit.data!.offline, isFalse);
      await cubit.close();
    });

    test('short query clears; offline is flagged', () async {
      final cubit = PlaceSearchCubit(
        _Places(offline: true),
        'az',
        debounce: Duration.zero,
      )..query('Gəncə');
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(cubit.data!.offline, isTrue);
      cubit.query('G');
      expect(cubit.state, isA<Initial<PlaceResults>>());
      await cubit.close();
    });
  });

  group('natal chart cubits', () {
    test('natal page cubit shows the server chart', () async {
      final cubit = NatalChartCubit(
        FakeAstro(chart: _serverChart()),
        _Profiles(_profile),
      );
      await cubit.load();
      expect(cubit.data!.exact, isTrue);
      expect(cubit.data!.ascendant!.sign, ZodiacSign.sagittarius);
      expect(cubit.data!.houses, hasLength(12));
      await cubit.close();
    });

    test('reveal cubit: rising sign online, on-device offline', () async {
      final online = RevealChartCubit(FakeAstro(chart: _serverChart()));
      await online.load(_profile);
      expect(online.data!.ascendant!.sign, ZodiacSign.sagittarius);

      final offline = RevealChartCubit(FakeAstro());
      await offline.load(_profile);
      expect(offline.data!.ascendant, isNull);
      expect(offline.data!.exact, isFalse);
      await online.close();
      await offline.close();
    });

    test('Me overview shows the cached rising sign', () async {
      final cubit = MeOverviewCubit(
        FakeJournal(),
        FakeProgress(),
        FakeProfile(_profile),
        FakeMe(),
        FakeAstro(chart: _serverChart()),
        clock: () => DateTime(2026, 11, 22),
      );
      await cubit.load();
      expect(cubit.data!.risingSign, ZodiacSign.sagittarius);
      await cubit.close();
    });

    test('Me overview without a chart fetches it once', () async {
      final astro = FakeAstro();
      final cubit = MeOverviewCubit(
        FakeJournal(),
        FakeProgress(),
        FakeProfile(_profile),
        FakeMe(),
        astro,
        clock: () => DateTime(2026, 11, 22),
      );
      await cubit.load();
      await cubit.load();
      expect(cubit.data!.risingSign, isNull);
      expect(astro.calls.where((c) => c == 'natal'), hasLength(1));
      await cubit.close();
    });
  });

  group('onboarding birth place', () {
    late Directory dir;

    setUp(() async {
      dir = await Directory.systemTemp.createTemp('astro_cubits');
      Hive.init(dir.path);
      await locator.reset();
      locator.registerSingleton(
        BaseHive<SettingsLocalModel>(
          await Hive.openBox<String>('settings_astro'),
          SettingsLocalModel.fromJson,
        ),
      );
    });

    tearDown(() async {
      await Hive.close();
      await dir.delete(recursive: true);
    });

    test('picked place keeps coordinates; free text clears them', () {
      final cubit =
          OnboardingCubit(_Profiles(null), FakeMe(), FakeNotifications())
            ..setName('N')
            ..setBirthPlace(
              'Bakı',
              latitude: 40.4,
              longitude: 49.9,
              timezone: 'Asia/Baku',
            );
      var p = cubit.state.toProfile();
      expect(p.hasCoordinates, isTrue);
      expect(p.timezone, 'Asia/Baku');

      cubit.setBirthPlace('Kənd');
      p = cubit.state.toProfile();
      expect(p.birthPlace, 'Kənd');
      expect(p.hasCoordinates, isFalse);
    });
  });

  group('ritual', () {
    final newMoon = DateTime.utc(2026, 11, 9, 7, 2);
    final fullMoon = DateTime.utc(2026, 11, 24, 14, 54);
    final nextNew = DateTime.utc(2026, 12, 9, 0, 51);
    final prevFull = DateTime.utc(2026, 10, 26, 4, 11);
    Map<String, List<AstroEventModel>> months() => {
      '2026-10': [_event(AstroEventType.fullMoon, prevFull)],
      '2026-11': [
        _event(AstroEventType.newMoon, newMoon),
        _event(
          AstroEventType.stationDirect,
          DateTime.utc(2026, 11, 13, 15),
          planet: Planet.mercury,
        ),
        _event(
          AstroEventType.stationDirect,
          DateTime.utc(2026, 11, 14, 12),
          planet: Planet.saturn,
        ),
        _event(AstroEventType.fullMoon, fullMoon),
        _event(AstroEventType.lunarEclipse, fullMoon),
        _event(
          AstroEventType.ingress,
          DateTime.utc(2026, 11, 25, 12),
          planet: Planet.mars,
        ),
      ],
      '2026-12': [_event(AstroEventType.newMoon, nextNew)],
    };

    test('ritual home uses exact server lunations', () async {
      final astro = FakeAstro(months: months());
      final cubit = RitualHomeCubit(
        _Manifest(),
        _Vision(),
        _Journal(),
        astro,
        clock: () => DateTime.utc(2026, 11, 22, 12).toLocal(),
      );
      await cubit.load();
      final d = cubit.data!;
      expect(d.exactLunations, isTrue);
      expect(d.previousNewMoon, newMoon);
      expect(d.nextFullMoon, fullMoon);
      expect(d.previousFullMoon, prevFull);
      expect(d.nextNewMoon, nextNew);
      // Cache was tried first, then the network.
      expect(astro.calls.first, endsWith('cached'));
      await cubit.close();
    });

    test('ritual home offline falls back to MoonCycle', () async {
      final at = DateTime.utc(2026, 11, 22, 12);
      final cubit = RitualHomeCubit(
        _Manifest(),
        _Vision(),
        _Journal(),
        FakeAstro(),
        clock: () => at.toLocal(),
      );
      await cubit.load();
      expect(cubit.data!.exactLunations, isFalse);
      expect(cubit.data!.nextFullMoon, MoonCycle.nextFullMoon(at));
      await cubit.close();
    });

    test(
      'moon calendar: exact times, eclipses and personal stations',
      () async {
        final cubit = MoonCalendarCubit(
          FakeAstro(months: months()),
          clock: () => DateTime(2026, 11, 22),
        );
        expect(cubit.state.exact, isFalse);
        expect(cubit.state.events, isNotEmpty);
        await cubit.load();
        final s = cubit.state;
        expect(s.exact, isTrue);
        expect(s.events.map((e) => e.utc), [newMoon, fullMoon]);
        // Saturn and ingresses are not shown; Mercury's station is.
        expect(s.extras.map((e) => e.type), [
          AstroEventType.stationDirect,
          AstroEventType.lunarEclipse,
        ]);
        expect(s.extras.first.planet, Planet.mercury);
        expect(
          s.extrasOn(DateTime.utc(2026, 11, 13, 15).toLocal()),
          hasLength(1),
        );
        await cubit.close();
      },
    );

    test('moon calendar offline keeps on-device events', () async {
      final cubit = MoonCalendarCubit(
        FakeAstro(),
        clock: () => DateTime(2026, 11, 22),
      );
      final before = cubit.state;
      await cubit.load();
      expect(cubit.state, before);
      await cubit.close();
    });
  });

  test('dynamic ritual event l10n keys exist in all languages', () {
    final json = jsonDecode(
      File('l10n/ritual.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final keys = [
      for (final p in const [Planet.mercury, Planet.venus, Planet.mars])
        'ritual_planet_${p.name}',
      for (final k in EclipseKind.values) 'ritual_eclipse_${k.name}',
      'ritual_event_solar_eclipse',
      'ritual_event_lunar_eclipse',
      'ritual_event_station_retrograde',
      'ritual_event_station_direct',
    ];
    for (final k in keys) {
      final v = json[k] as Map<String, dynamic>?;
      expect(v, isNotNull, reason: k);
      for (final lang in ['az', 'en', 'ru', 'tr']) {
        expect((v![lang] as String?)?.isNotEmpty, isTrue, reason: '$k/$lang');
      }
    }
  });
}
