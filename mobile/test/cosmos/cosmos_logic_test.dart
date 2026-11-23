import 'package:hesperis/core/constants/locale_keys.dart';
import 'package:dio/dio.dart';

import 'dart:convert';
import 'dart:io';

import 'package:hesperis/core/astro/cosmos/compatibility.dart';
import 'package:hesperis/core/astro/cosmos/natal_chart.dart';
import 'package:hesperis/core/astro/cosmos/planets.dart';
import 'package:hesperis/core/astro/numerology.dart';
import 'package:hesperis/core/astro/zodiac.dart';
import 'package:hesperis/core/base/cubit/base_cubit.dart';
import 'package:hesperis/cubits/cosmos/compatibility/compatibility_cubit.dart';
import 'package:hesperis/cubits/cosmos/horoscope/cosmos_horoscope_cubit.dart';
import 'package:hesperis/cubits/cosmos/natal/natal_chart_cubit.dart';
import 'package:hesperis/cubits/cosmos/numerology/numerology_cubit.dart';
import 'package:hesperis/data/contracts/profile/profile_contract.dart';
import 'package:hesperis/data/data_sources/local/cosmos/numerology_content_data_source.dart';
import 'package:hesperis/data/data_sources/local/horoscope/sample_horoscope_data_source.dart';
import 'package:hesperis/data/models/content/horoscope_model.dart';
import 'package:hesperis/data/models/local/user_profile_local_model.dart';
import 'package:hesperis/data/repositories/cosmos/cosmos_repository.dart';
import 'package:hesperis/data/contracts/horoscope/horoscope_contract.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fakes/fake_astro.dart';

class _Profiles implements ProfileContract {
  _Profiles(this.current);

  @override
  UserProfileLocalModel? current;

  @override
  Future<void> save(UserProfileLocalModel profile) async => current = profile;

  @override
  Future<void> syncPending() async {}
}

final _profile = UserProfileLocalModel(
  name: 'Nərmin',
  birthDate: DateTime(1997, 11, 14),
  birthHour: 9,
  birthMinute: 30,
);

class _FailingHoroscopes implements HoroscopeContract {
  _FailingHoroscopes(this.error);

  final Object error;

  @override
  Future<HoroscopeModel> horoscope(
    ZodiacSign sign,
    HoroscopePeriod period,
    DateTime date,
    String languageCode,
  ) => Future.error(error);
}

void main() {
  group('compatibility', () {
    test('scores stay within bounds for every pair and mode', () {
      for (final a in ZodiacSign.values) {
        for (final b in ZodiacSign.values) {
          for (final m in CompatibilityMode.values) {
            final r = CompatibilityCalculator.compute(a, b, m);
            expect(r.score, inInclusiveRange(30, 97));
            expect(r.parts, hasLength(4));
            for (final p in r.parts) {
              expect(p, inInclusiveRange(25, 98));
            }
          }
        }
      }
    });

    test('is symmetric', () {
      for (final a in ZodiacSign.values) {
        for (final b in ZodiacSign.values) {
          expect(
            CompatibilityCalculator.compute(a, b, CompatibilityMode.love).score,
            CompatibilityCalculator.compute(b, a, CompatibilityMode.love).score,
          );
        }
      }
    });

    test('same element (trine) beats a square', () {
      final trine = CompatibilityCalculator.compute(
        ZodiacSign.scorpio,
        ZodiacSign.pisces,
        CompatibilityMode.love,
      );
      final square = CompatibilityCalculator.compute(
        ZodiacSign.scorpio,
        ZodiacSign.leo,
        CompatibilityMode.love,
      );
      expect(trine.score, greaterThan(square.score));
    });

    test('summary keys', () {
      expect(
        compatibilitySummaryKey(ZodiacSign.scorpio, ZodiacSign.cancer),
        'same_water',
      );
      expect(
        compatibilitySummaryKey(ZodiacSign.taurus, ZodiacSign.pisces),
        'earth_water',
      );
      expect(
        compatibilitySummaryKey(ZodiacSign.leo, ZodiacSign.gemini),
        'air_fire',
      );
    });

    test('cubit switches partner and mode', () {
      final cubit = CompatibilityCubit(ZodiacSign.scorpio);
      expect(cubit.state.partner, ZodiacSign.pisces);
      cubit
        ..selectPartner(ZodiacSign.cancer)
        ..selectMode(CompatibilityMode.work);
      expect(cubit.state.partner, ZodiacSign.cancer);
      expect(cubit.state.mode, CompatibilityMode.work);
      cubit.close();
    });
  });

  group('numerology wiring', () {
    final repo = CosmosRepository(NumerologyContentDataSource());

    test('reading for the design sample (14.11.1997)', () async {
      final r = await repo.numerology(
        DateTime(1997, 11, 14),
        DateTime(2026, 11, 21),
        'az',
      );
      expect(r.lifePath.number, 6);
      expect(r.lifePath.master, 33);
      expect(r.breakdown, '1+4+1+1+1+9+9+7 = 33 → 6');
      expect(r.title, 'Qayğıkeş, şəfaverən');
      expect(r.strengths, contains('Empatiya'));
      expect(
        r.birthday.value,
        Numerology.birthdayNumber(DateTime(1997, 11, 14)),
      );
      expect(
        r.personalYear.value,
        Numerology.personalYear(DateTime(1997, 11, 14), 2026),
      );
      expect(r.personalDay.keyword, isNotEmpty);
    });

    test('content covers every number and language, with en fallback', () {
      final c = NumerologyContentDataSource();
      for (final lang in ['az', 'en', 'ru', 'tr', 'de']) {
        for (var n = 1; n <= 9; n++) {
          expect(c.lifePathTitle(n, lang), isNotEmpty);
          expect(c.keyword(n, lang), isNotEmpty);
          expect(c.strengths(n, lang), hasLength(4));
        }
        for (final a in NumerologyContentDataSource.angelNumbers) {
          expect(c.angel(a, lang).$2, isNotEmpty);
        }
      }
      expect(c.angel(444, 'az').$1, 'Sabitlik və qoruma');
    });

    test('numerology cubit loads from the profile', () async {
      final cubit = NumerologyCubit(
        repo,
        _Profiles(_profile),
        now: () => DateTime(2026, 11, 21),
      );
      await cubit.load('en');
      expect(cubit.state, isA<Success<dynamic>>());
      expect(cubit.data!.lifePath.number, 6);
      await cubit.close();
    });

    test('cubits stay idle without a profile', () async {
      final cubit = NumerologyCubit(repo, _Profiles(null));
      await cubit.load('en');
      expect(cubit.state, isA<Initial<dynamic>>());
      await cubit.close();
    });
  });

  group('cubits', () {
    test('horoscope cubit loads the sun-sign reading per period', () async {
      final cubit = CosmosHoroscopeCubit(
        _SampleHoroscopes(),
        _Profiles(_profile),
        now: () => DateTime(2026, 11, 21),
      );
      expect(cubit.sign, ZodiacSign.scorpio);
      await cubit.load(HoroscopePeriod.week, 'az');
      expect(cubit.data!.period, HoroscopePeriod.week);
      expect(cubit.data!.sign, ZodiacSign.scorpio);
      await cubit.close();
    });

    test(
      'horoscope cubit shows "being written" and offline messages',
      () async {
        for (final (error, key) in [
          (
            DioException(
              requestOptions: RequestOptions(),
              response: Response(
                requestOptions: RequestOptions(),
                statusCode: 503,
              ),
            ),
            LocaleKeys.horoscopePreparing,
          ),
          (const HoroscopeUnavailable(), LocaleKeys.horoscopeOffline),
        ]) {
          final cubit = CosmosHoroscopeCubit(
            _FailingHoroscopes(error),
            _Profiles(_profile),
          );
          await cubit.load(HoroscopePeriod.day, 'az');
          expect(cubit.state, isA<Failure<HoroscopeModel>>());
          expect(
            (cubit.state as Failure<HoroscopeModel>).failure.messageKey,
            key,
          );
          await cubit.close();
        }
      },
    );

    test('natal chart cubit computes the chart', () async {
      final cubit = NatalChartCubit(FakeAstro(), _Profiles(_profile));
      await cubit.load();
      expect(cubit.data!.of(Planet.sun).sign, ZodiacSign.scorpio);
      expect(cubit.data!.timeKnown, isTrue);
      await cubit.close();
    });
  });

  test('every dynamic cosmos l10n key exists in all languages', () {
    final json = jsonDecode(
      File('l10n/cosmos.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final keys = <String>[
      for (final p in Planet.values) ...[
        'cosmos_planet_${p.name}',
        'cosmos_planet_theme_${p.name}',
      ],
      for (final a in AspectType.values) ...[
        'cosmos_aspect_${a.name}',
        'cosmos_aspect_theme_${a.name}',
      ],
      for (final p in HoroscopePeriod.values) ...[
        'cosmos_period_${p.name}',
        'cosmos_horoscope_title_${p.name}',
        'cosmos_dos_${p.name}',
        'cosmos_transit_${p.name}',
      ],
      for (final c in HoroscopeCategory.values) 'cosmos_cat_${c.name}',
      for (final m in CompatibilityMode.values) ...[
        'cosmos_compat_mode_${m.name}',
        for (var i = 1; i <= 4; i++) 'cosmos_compat_part_${m.name}_$i',
      ],
      for (final a in ZodiacSign.values)
        for (final b in ZodiacSign.values)
          'cosmos_compat_sum_${compatibilitySummaryKey(a, b)}',
    ];
    for (final k in keys) {
      expect(json.containsKey(k), isTrue, reason: k);
      final v = json[k] as Map<String, dynamic>;
      for (final lang in ['az', 'en', 'ru', 'tr']) {
        expect((v[lang] as String?)?.isNotEmpty, isTrue, reason: '$k/$lang');
      }
    }
    for (final lang in ['az', 'en', 'ru', 'tr']) {
      final m = json['cosmos_months_short'] as Map<String, dynamic>;
      final l = json['cosmos_months_long'] as Map<String, dynamic>;
      expect((m[lang] as String).split(','), hasLength(12));
      expect((l[lang] as String).split(','), hasLength(12));
    }
  });
}

/// Offline horoscopes: the on-device sample only.
class _SampleHoroscopes implements HoroscopeContract {
  final _sample = SampleHoroscopeDataSource();

  @override
  Future<HoroscopeModel> horoscope(
    ZodiacSign sign,
    HoroscopePeriod period,
    DateTime date,
    String languageCode,
  ) async => _sample.generate(sign, period, date, languageCode);
}
