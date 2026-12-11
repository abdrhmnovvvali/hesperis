import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hesperis/core/astro/zodiac.dart';
import 'package:hesperis/data/contracts/insight/insight_contract.dart';
import 'package:hesperis/data/contracts/session/session_contract.dart';
import 'package:hesperis/data/data_sources/local/ai_cache/ai_cache_data_source.dart';
import 'package:hesperis/data/data_sources/remote/ads/rewarded_ad_data_source.dart';
import 'package:hesperis/data/data_sources/remote/horoscope/horoscope_remote_data_source.dart';
import 'package:hesperis/data/data_sources/remote/insight/insight_remote_data_source.dart';
import 'package:hesperis/data/models/content/horoscope_model.dart';
import 'package:hesperis/data/models/insight/insight_model.dart';
import 'package:hesperis/data/repositories/horoscope/horoscope_repository.dart';
import 'package:hesperis/data/repositories/insight/insight_repository.dart';
import 'package:hive_ce/hive.dart';

class _Session implements SessionContract {
  @override
  bool get hasSession => true;

  @override
  Future<bool> ensureSession() async => true;
}

class _Ads implements RewardedAdDataSource {
  @override
  Future<RewardedAdResult> show({
    required String userId,
    required String customData,
  }) async => RewardedAdResult.dismissed;
}

/// Counts downloads; answers with a fixed horoscope / analysis.
class _HoroscopeRemote extends HoroscopeRemoteDataSource {
  _HoroscopeRemote() : super(Dio());

  int calls = 0;

  @override
  Future<Map<String, dynamic>> fetchJson(
    ZodiacSign sign,
    HoroscopePeriod period,
    DateTime date,
    String language,
  ) async {
    calls++;
    return {
      'sign': sign.name,
      'period': period.name,
      'periodStart': '2026-12-11',
      'language': language,
      'summary': 'Reading #$calls',
      'ratings': {'love': 4, 'career': 3, 'health': 5, 'energy': 2},
      'lucky': {
        'colorName': 'Gold',
        'color': '#E8C77A',
        'number': 7,
        'time': '18:00',
      },
      'sections': <String, Object>{},
      'dos': <Object>[],
      'donts': <Object>[],
      'transit': {'title': 't', 'body': 'b'},
    };
  }
}

class _InsightRemote extends InsightRemoteDataSource {
  _InsightRemote() : super(Dio());

  int calls = 0;

  @override
  Future<InsightResultModel> result(String id, {String? dreamText}) async {
    calls++;
    return InsightResultModel(
      title: 'Text #$calls',
      summary: 's',
      sections: const [],
      advice: 'a',
    );
  }
}

void main() {
  late Directory dir;
  var now = DateTime(2026, 12, 11, 9);

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('ai_cache');
    Hive.init(dir.path);
    now = DateTime(2026, 12, 11, 9);
  });

  tearDown(() async {
    await Hive.close();
    await dir.delete(recursive: true);
  });

  AiCacheDataSource cache() =>
      AiCacheDataSource(boxName: 'ai_cache_test', clock: () => now);

  group('AiCacheDataSource', () {
    test('returns a value until it expires, then drops it', () async {
      final c = cache();
      await c.write('k', {'a': 1}, DateTime(2026, 12, 12));
      expect(await c.read('k'), {'a': 1});

      now = DateTime(2026, 12, 12);
      expect(await c.read('k'), isNull);
    });

    test('a new launch purges expired entries', () async {
      await cache().write('old', 1, DateTime(2026, 12, 10));
      await cache().write('fresh', 2, DateTime(2026, 12, 20));
      await Hive.close();

      final c = cache();
      expect(await c.read('fresh'), 2);
      final box = await Hive.openBox<String>('ai_cache_test');
      expect(box.keys, ['fresh']);
    });
  });

  group('HoroscopeRepository with the device cache', () {
    late _Session session;

    setUp(() {
      session = _Session();
    });

    Future<HoroscopeModel> today(HoroscopeRepository repo, DateTime day) =>
        repo.horoscope(ZodiacSign.leo, HoroscopePeriod.day, day, 'az');

    test('opening the app again does not download the day again', () async {
      final remote = _HoroscopeRemote();
      final first = await today(
        HoroscopeRepository(remote, session, cache: cache()),
        DateTime(2026, 12, 11),
      );
      await Hive.close();

      // A new launch: new repository, empty memory, same device.
      final again = await today(
        HoroscopeRepository(remote, session, cache: cache()),
        DateTime(2026, 12, 11),
      );

      expect(remote.calls, 1);
      expect(again.summary, first.summary);
    });

    test('the next day downloads the next reading', () async {
      final remote = _HoroscopeRemote();
      await today(
        HoroscopeRepository(remote, session, cache: cache()),
        DateTime(2026, 12, 11),
      );

      now = DateTime(2026, 12, 12, 8);
      final next = await today(
        HoroscopeRepository(remote, session, cache: cache()),
        DateTime(2026, 12, 12),
      );

      expect(remote.calls, 2);
      expect(next.summary, 'Reading #2');
    });
  });

  group('InsightRepository with the device cache', () {
    late _Session session;
    late _InsightRemote remote;

    setUp(() {
      session = _Session();
      remote = _InsightRemote();
    });

    InsightRepository repo() => InsightRepository(
      remote,
      _Ads(),
      session,
      cache: cache(),
      clock: () => now,
    );

    String title(InsightResultOutcome o) => (o as InsightReady).result.title;

    test('an unlocked analysis is kept for a month', () async {
      expect(title(await repo().result('natal-1')), 'Text #1');
      expect(title(await repo().result('natal-1')), 'Text #1');
      expect(remote.calls, 1);

      now = now.add(const Duration(days: 31));
      expect(title(await repo().result('natal-1')), 'Text #2');
    });

    test('dream interpretations are never stored', () async {
      await repo().result('dream-1', dreamText: 'I flew');
      await repo().result('dream-1', dreamText: 'I flew');
      expect(remote.calls, 2);
    });
  });
}
