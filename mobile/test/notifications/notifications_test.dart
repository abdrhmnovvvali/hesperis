import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hesperis/core/base/hive/base_hive.dart';
import 'package:hesperis/core/controllers/settings_controller.dart';
import 'package:hesperis/core/di/locator.dart';
import 'package:hesperis/cubits/me/settings/me_settings_cubit.dart';
import 'package:hesperis/cubits/onboarding/onboarding_cubit.dart';
import 'package:hesperis/data/contracts/session/session_contract.dart';
import 'package:hesperis/data/data_sources/local/me/me_local_data_source.dart';
import 'package:hesperis/data/data_sources/local/notifications/device_timezone_data_source.dart';
import 'package:hesperis/data/data_sources/remote/notifications/notifications_remote_data_source.dart';
import 'package:hesperis/data/data_sources/remote/notifications/push_data_source.dart';
import 'package:hesperis/data/models/local/me/me_prefs_model.dart';
import 'package:hesperis/data/models/local/settings_local_model.dart';
import 'package:hesperis/data/models/notifications/notification_settings_model.dart';
import 'package:hesperis/data/models/notifications/push_models.dart';
import 'package:hesperis/data/repositories/me/me_repository.dart';
import 'package:hesperis/data/repositories/notifications/notifications_repository.dart';
import 'package:hesperis/router/app_router.dart';
import 'package:hesperis/router/notification_routes.dart';
import 'package:hive_ce/hive.dart';

import '../me/fakes.dart';

/// FCM stand-in: no platform channels.
class _FakePush implements PushDataSource {
  _FakePush({this.status = PushPermission.notDetermined, this.answer});

  PushPermission status;

  /// What the user picks in the OS prompt.
  final PushPermission? answer;
  int prompts = 0;
  String? token = 'fcm-1';
  bool tokenDeleted = false;
  Map<String, dynamic>? initial;
  // ignore: close_sinks
  final refresh = StreamController<String>.broadcast();
  // ignore: close_sinks
  final opened = StreamController<Map<String, dynamic>>.broadcast();

  @override
  PushPlatform? get platform => PushPlatform.ios;

  @override
  Future<PushPermission> permission() async => status;

  @override
  Future<PushPermission> requestPermission() async {
    prompts++;
    if (status == PushPermission.notDetermined && answer != null) {
      status = answer!;
    }
    return status;
  }

  @override
  Future<String?> getToken() async => token;

  @override
  Stream<String> get onTokenRefresh => refresh.stream;

  @override
  Future<void> deleteToken() async => tokenDeleted = true;

  @override
  Future<Map<String, dynamic>?> initialMessageData() async => initial;

  @override
  Stream<Map<String, dynamic>> get openedMessageData => opened.stream;
}

class _Session implements SessionContract {
  bool online = true;

  @override
  bool get hasSession => true;

  @override
  Future<bool> ensureSession() async => online;
}

/// Records every request; `offline` makes them fail like a dead network.
class _Http implements HttpClientAdapter {
  bool offline = false;
  final calls = <(String, Object?)>[];

  Iterable<String> get keys => calls.map((c) => c.$1);

  Object? body(String key) => calls.lastWhere((c) => c.$1 == key).$2;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (offline) {
      throw DioException.connectionError(
        requestOptions: options,
        reason: 'offline',
      );
    }
    final key = '${options.method} ${options.path}';
    calls.add((key, options.data));
    if (key == 'PATCH /me/notifications') {
      return ResponseBody.fromString(
        jsonEncode(options.data),
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    }
    return ResponseBody.fromString('', 204);
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late Directory dir;
  late _Http http;
  late _Session session;
  late MeLocalDataSource prefs;

  NotificationsRepository repo(_FakePush push) => NotificationsRepository(
    push,
    NotificationsRemoteDataSource(
      Dio(BaseOptions(baseUrl: 'http://api.test'))..httpClientAdapter = http,
    ),
    session,
    prefs,
    DeviceTimezoneDataSource(() async => 'Asia/Baku'),
  );

  Future<void> setOnboarded() => SettingsController.save(
    SettingsController.settings.copyWith(onboardCompleted: true),
  );

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('notifications');
    Hive.init(dir.path);
    await locator.reset();
    locator.registerSingleton(
      BaseHive<SettingsLocalModel>(
        await Hive.openBox<String>('settings_notif'),
        SettingsLocalModel.fromJson,
      ),
    );
    http = _Http();
    session = _Session();
    prefs = MeLocalDataSource();
  });

  tearDown(() async {
    await Hive.close();
    await dir.delete(recursive: true);
  });

  group('Onboarding notify step', () {
    OnboardingCubit cubit(NotificationsRepository notifications) =>
        OnboardingCubit(FakeProfile(), MeRepository(prefs), notifications)
          ..setName('Nərmin');

    test('allow + granted: token registered and settings patched', () async {
      final push = _FakePush(answer: PushPermission.granted);
      final c = cubit(repo(push))
        ..toggleNotification(NotificationPref.evening)
        ..toggleNotification(NotificationPref.retrograde);

      await c.complete(allowNotifications: true);
      await pumpEventQueue();

      expect(push.prompts, 1);
      expect(SettingsController.onboardCompleted, isTrue);
      expect(http.body('PUT /me/devices'), {
        'token': 'fcm-1',
        'platform': 'ios',
      });
      expect(http.body('PATCH /me/notifications'), {
        'morning': true,
        'morningTime': '08:30',
        'evening': false,
        'eveningTime': '21:30',
        'moon': true,
        'retrograde': true,
        'timezone': 'Asia/Baku',
        'language': 'az',
      });
      final saved = await prefs.prefs();
      expect(saved.eveningOn, isFalse);
      expect(saved.retrograde, isTrue);
      expect(SettingsController.settings.notificationsSyncPending, isFalse);
    });

    test(
      'allow + denied: no token registered, onboarding still ends',
      () async {
        final push = _FakePush(answer: PushPermission.denied);
        await cubit(repo(push)).complete(allowNotifications: true);
        await pumpEventQueue();

        expect(push.prompts, 1);
        expect(SettingsController.onboardCompleted, isTrue);
        expect(http.keys, isNot(contains('PUT /me/devices')));
        expect((await prefs.prefs()).morningOn, isTrue);
      },
    );

    test('later: prefs saved, no OS prompt, no token', () async {
      final push = _FakePush(answer: PushPermission.granted);
      final c = cubit(repo(push))..toggleNotification(NotificationPref.moon);
      await c.complete();
      await pumpEventQueue();

      expect(push.prompts, 0);
      expect(http.keys, isNot(contains('PUT /me/devices')));
      expect((await prefs.prefs()).moonEvents, isFalse);
    });
  });

  group('Settings sync', () {
    test('offline change stays pending and is retried on start', () async {
      await setOnboarded();
      final notifications = repo(_FakePush(status: PushPermission.denied));
      http.offline = true;

      await notifications.syncSettings(
        const MePrefsModel(morningHour: 7, morningMinute: 5),
      );
      expect(SettingsController.settings.notificationsSyncPending, isTrue);

      // Next launch, back online. Not permitted: only the pending sync runs.
      await prefs.savePrefs(
        const MePrefsModel(morningHour: 7, morningMinute: 5),
      );
      http.offline = false;
      await notifications.registerIfPermitted();

      expect(http.keys, ['PATCH /me/notifications']);
      expect(
        (http.body('PATCH /me/notifications')! as Map)['morningTime'],
        '07:05',
      );
      expect(SettingsController.settings.notificationsSyncPending, isFalse);
    });

    test('no server session: stays pending', () async {
      await setOnboarded();
      session.online = false;
      await repo(_FakePush()).syncSettings();
      expect(http.calls, isEmpty);
      expect(SettingsController.settings.notificationsSyncPending, isTrue);
    });

    test('before onboarding ends nothing is sent', () async {
      await repo(_FakePush()).syncSettings();
      expect(http.calls, isEmpty);
      expect(SettingsController.settings.notificationsSyncPending, isTrue);
    });

    test('launch with permission: token + settings + token refresh', () async {
      await setOnboarded();
      final push = _FakePush(status: PushPermission.granted);
      await repo(push).registerIfPermitted();
      expect(http.keys, ['PUT /me/devices', 'PATCH /me/notifications']);

      push.refresh.add('fcm-2');
      await pumpEventQueue();
      expect(http.body('PUT /me/devices'), {
        'token': 'fcm-2',
        'platform': 'ios',
      });
    });

    test('entering the app asks only when never decided', () async {
      await setOnboarded();
      final undecided = _FakePush(answer: PushPermission.granted);
      await repo(undecided).promptIfUndecided();
      await pumpEventQueue();
      expect(undecided.prompts, 1);
      expect(
        http.keys,
        containsAll(['PUT /me/devices', 'PATCH /me/notifications']),
      );

      for (final status in [PushPermission.granted, PushPermission.denied]) {
        final decided = _FakePush(status: status);
        await repo(decided).promptIfUndecided();
        expect(decided.prompts, 0);
      }
    });

    test('"Later" in onboarding: no prompt until the next launch', () async {
      await setOnboarded();
      final push = _FakePush(answer: PushPermission.granted);
      final r = repo(push)..deferPrompt();
      await r.promptIfUndecided();
      expect(push.prompts, 0);
      // A new launch builds a new repository, which asks again.
      await repo(push).promptIfUndecided();
      expect(push.prompts, 1);
    });

    test('settings cubit syncs toggles and times', () async {
      await setOnboarded();
      final me = FakeMe();
      final cubit = MeSettingsCubit(
        me,
        FakeProfile(),
        repo(_FakePush(status: PushPermission.denied)),
      );
      await cubit.load();
      expect(cubit.state.pushPermitted, isFalse);

      await cubit.setEveningOn(false);
      await cubit.setRetrograde(true);
      await cubit.setMorning(6, 45);
      await pumpEventQueue();

      expect(me.savedPrefs.eveningOn, isFalse);
      expect(me.savedPrefs.retrograde, isTrue);
      final body = http.body('PATCH /me/notifications')! as Map;
      expect(body['evening'], isFalse);
      expect(body['retrograde'], isTrue);
      expect(body['morningTime'], '06:45');
      await cubit.close();
    });

    test('unregister deletes the device and the FCM token', () async {
      final push = _FakePush(status: PushPermission.granted);
      await repo(push).unregister();
      expect(http.body('DELETE /me/devices'), {'token': 'fcm-1'});
      expect(push.tokenDeleted, isTrue);
    });
  });

  group('MePrefsModel', () {
    test('old JSON without notification switches loads with defaults', () {
      final old = MePrefsModel.fromJson(
        jsonDecode(
          '{"morning_hour":7,"morning_minute":0,"evening_hour":22,'
          '"evening_minute":15,"moon_events":false,"journal_lock":true}',
        ),
      );
      expect(old.morningOn, isTrue);
      expect(old.eveningOn, isTrue);
      expect(old.retrograde, isFalse);
      expect(old.morningLabel, '07:00');
      expect(old.eveningLabel, '22:15');
      expect(old.moonEvents, isFalse);
      expect(old.journalLock, isTrue);
    });

    test('round trip keeps every field', () {
      const prefs = MePrefsModel(
        morningOn: false,
        eveningOn: false,
        retrograde: true,
        moonEvents: false,
      );
      expect(
        MePrefsModel.fromJson(jsonDecode(jsonEncode(prefs.toJson()))),
        prefs,
      );
    });

    test('server body mirrors the prefs', () {
      final body = NotificationSettingsModel.fromPrefs(
        const MePrefsModel(eveningHour: 20, eveningMinute: 0),
        timezone: 'Europe/Istanbul',
        language: 'tr',
      ).toJson();
      expect(body['eveningTime'], '20:00');
      expect(body['timezone'], 'Europe/Istanbul');
      expect(body['language'], 'tr');
    });
  });

  group('Push tap routing', () {
    test('known route wins', () {
      expect(
        NotificationRoutes.resolve({
          'type': 'moon',
          'route': AppRoutes.ritualFullMoon,
        }),
        AppRoutes.ritualFullMoon,
      );
    });

    test('type picks the screen when the route is missing or unknown', () {
      expect(NotificationRoutes.resolve({'type': 'morning'}), AppRoutes.today);
      expect(
        NotificationRoutes.resolve({'type': 'evening', 'route': '/nope'}),
        AppRoutes.todayEvening,
      );
      expect(
        NotificationRoutes.resolve({'type': 'moon'}),
        AppRoutes.ritualMoonCalendar,
      );
      expect(
        NotificationRoutes.resolve({'type': 'retrograde'}),
        AppRoutes.cosmos,
      );
    });

    test('junk is ignored', () {
      expect(NotificationRoutes.resolve(null), isNull);
      expect(NotificationRoutes.resolve({}), isNull);
      expect(NotificationRoutes.resolve({'type': 'spam'}), isNull);
      expect(
        NotificationRoutes.resolve({'route': AppRoutes.onboarding}),
        isNull,
      );
      expect(
        NotificationRoutes.resolve({'route': 'https://evil.test/today'}),
        isNull,
      );
      expect(
        NotificationRoutes.resolve({'route': '//evil.test/today'}),
        isNull,
      );
    });

    test('repository maps launch and background taps', () async {
      final push = _FakePush()..initial = {'type': 'moon'};
      final notifications = repo(push);
      expect(
        await notifications.takeLaunchRoute(),
        AppRoutes.ritualMoonCalendar,
      );

      final routes = <String>[];
      final sub = notifications.openedRoutes.listen(routes.add);
      push.opened
        ..add({'type': 'spam'})
        ..add({'type': 'evening', 'route': AppRoutes.todayEvening});
      await pumpEventQueue();
      expect(routes, [AppRoutes.todayEvening]);
      await sub.cancel();
    });
  });
}
