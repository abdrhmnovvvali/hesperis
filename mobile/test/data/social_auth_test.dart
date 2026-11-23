import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hesperis/core/base/hive/base_hive.dart';
import 'package:hesperis/core/controllers/session_controller.dart';
import 'package:hesperis/core/controllers/settings_controller.dart';
import 'package:hesperis/core/di/locator.dart';
import 'package:hesperis/core/services/token_storage_service.dart';
import 'package:hesperis/data/contracts/auth/auth_contract.dart';
import 'package:hesperis/data/contracts/profile/profile_contract.dart';
import 'package:hesperis/data/contracts/session/session_contract.dart';
import 'package:hesperis/data/data_sources/local/profile/profile_local_data_source.dart';
import 'package:hesperis/data/data_sources/remote/account/account_remote_data_source.dart';
import 'package:hesperis/data/data_sources/remote/account/identities_remote_data_source.dart';
import 'package:hesperis/data/data_sources/remote/auth/auth_remote_data_source.dart';
import 'package:hesperis/data/data_sources/remote/auth/social_auth_data_source.dart';
import 'package:hesperis/data/models/auth/social_auth_models.dart';
import 'package:hesperis/data/models/local/settings_local_model.dart';
import 'package:hesperis/data/models/local/user_profile_local_model.dart';
import 'package:hesperis/data/models/remote/response/me_response.dart';
import 'package:hesperis/data/repositories/auth/auth_repository.dart';
import 'package:hive_ce/hive.dart';

/// Scripted HTTP: maps "METHOD path" to a response; records request bodies.
class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.routes);

  final Map<String, ResponseBody Function()> routes;
  final calls = <String>[];
  final bodies = <String, Object?>{};

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final key = '${options.method} ${options.path}';
    calls.add(key);
    bodies[key] = options.data;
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

class _FakeSocial implements SocialAuthDataSource {
  _FakeSocial([this.result]);

  SocialAuthResult? result;
  var signedOut = false;

  @override
  Set<SocialProvider> get availableProviders => SocialProvider.values.toSet();

  @override
  Future<SocialAuthResult> authenticate(SocialProvider provider) async =>
      result ??
      SocialAuthSuccess(
        SocialCredential(
          provider: provider,
          idToken: 'id-token',
          nonce: provider == SocialProvider.apple ? 'raw-nonce' : null,
          authorizationCode: provider == SocialProvider.apple ? 'code' : null,
        ),
      );

  @override
  Future<void> signOut() async => signedOut = true;
}

class _Profile implements ProfileContract {
  var syncCalls = 0;

  @override
  UserProfileLocalModel? get current => null;

  @override
  Future<void> save(UserProfileLocalModel profile) async {}

  @override
  Future<void> syncPending() async => syncCalls++;
}

class _Session implements SessionContract {
  @override
  bool get hasSession => true;

  @override
  Future<bool> ensureSession() async => true;
}

Map<String, Object?> _social({required bool hasProfile, bool isNew = false}) =>
    {
      'accessToken': 'social-access',
      'refreshToken': 'social-refresh',
      'expiresIn': 900,
      'userId': 'u-restored',
      'isNewUser': isNew,
      'hasProfile': hasProfile,
    };

const _serverProfile = {
  'name': 'Nərmin',
  'birthDate': '1995-06-15',
  'birthTime': '07:05',
  'birthPlace': 'Bakı',
  'latitude': 40.4,
  'longitude': 49.87,
  'timezone': 'Asia/Baku',
  'interests': ['love', 'astral_travel', 'career'],
  'relationship': 'partner',
  'language': 'az',
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory dir;
  late BaseHive<UserProfileLocalModel> profileHive;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('social');
    Hive.init(dir.path);
    FlutterSecureStorage.setMockInitialValues({});
    await locator.reset();
    profileHive = BaseHive<UserProfileLocalModel>(
      await Hive.openBox<String>('profile'),
      UserProfileLocalModel.fromJson,
    );
    locator
      ..registerSingleton(
        BaseHive<SettingsLocalModel>(
          await Hive.openBox<String>('settings'),
          SettingsLocalModel.fromJson,
        ),
      )
      ..registerSingleton(TokenStorageService(const FlutterSecureStorage()));
    // The device already had an anonymous session.
    await SessionController.saveTokens(access: 'anon', refresh: 'anon-r');
    await SettingsController.save(
      const SettingsLocalModel(installationId: 'install-1'),
    );
  });

  tearDown(() async {
    await Hive.close();
    await dir.delete(recursive: true);
  });

  ({AuthRepository repo, _FakeAdapter http, _FakeSocial social, _Profile p})
  build(Map<String, ResponseBody Function()> routes, [SocialAuthResult? r]) {
    final http = _FakeAdapter(routes);
    final dio = Dio(BaseOptions(baseUrl: 'http://api.test'))
      ..httpClientAdapter = http;
    final social = _FakeSocial(r);
    final profile = _Profile();
    final repo = AuthRepository(
      social,
      AuthRemoteDataSource(dio),
      IdentitiesRemoteDataSource(dio),
      AccountRemoteDataSource(dio),
      ProfileLocalDataSource(profileHive),
      profile,
      _Session(),
    );
    return (repo: repo, http: http, social: social, p: profile);
  }

  group('signInWith', () {
    test('restores the server profile and finishes onboarding', () async {
      final t = build({
        'POST /auth/social': () => _json(200, _social(hasProfile: true)),
        'GET /me': () => _json(200, {
          'id': 'u-restored',
          'createdAt': '2026-01-01T00:00:00Z',
          'premium': true,
          'profile': _serverProfile,
        }),
      });

      final outcome = await t.repo.signInWith(SocialProvider.apple);

      expect(outcome, SignInOutcome.restored);
      expect(SessionController.accessToken, 'social-access');
      expect(SessionController.refreshToken, 'social-refresh');
      expect(t.http.bodies['POST /auth/social'], {
        'provider': 'apple',
        'idToken': 'id-token',
        'nonce': 'raw-nonce',
        'authorizationCode': 'code',
        'deviceId': 'install-1',
      });
      final p = profileHive.getData()!;
      expect(p.name, 'Nərmin');
      expect(p.birthHour, 7);
      expect(p.birthMinute, 5);
      expect(SettingsController.onboardCompleted, isTrue);
      expect(SettingsController.settings.profileSyncPending, isFalse);
      expect(t.p.syncCalls, 0);
    });

    test('account without profile → newAccount, onboarding not done', () async {
      final t = build({
        'POST /auth/social': () =>
            _json(200, _social(hasProfile: false, isNew: true)),
      });

      final outcome = await t.repo.signInWith(SocialProvider.google);

      expect(outcome, SignInOutcome.newAccount);
      expect(t.http.calls, ['POST /auth/social']);
      expect(t.http.bodies['POST /auth/social'], {
        'provider': 'google',
        'idToken': 'id-token',
        'deviceId': 'install-1',
      });
      expect(SessionController.accessToken, 'social-access');
      expect(profileHive.getData(), isNull);
      expect(SettingsController.onboardCompleted, isFalse);
    });

    test(
      'newAccount keeps an existing local profile and queues a push',
      () async {
        await profileHive.saveData(
          UserProfileLocalModel(name: 'Local', birthDate: DateTime(1990)),
        );
        final t = build({
          'POST /auth/social': () => _json(200, _social(hasProfile: false)),
        });

        expect(
          await t.repo.signInWith(SocialProvider.google),
          SignInOutcome.newAccount,
        );
        expect(profileHive.getData()!.name, 'Local');
        expect(SettingsController.settings.profileSyncPending, isTrue);
        expect(t.p.syncCalls, 1);
      },
    );

    test('user cancel → cancelled, nothing sent, session untouched', () async {
      final t = build({}, const SocialAuthCancelled());

      expect(
        await t.repo.signInWith(SocialProvider.apple),
        SignInOutcome.cancelled,
      );
      expect(t.http.calls, isEmpty);
      expect(SessionController.accessToken, 'anon');
    });

    test('invalid token (401) → failure, anonymous session kept', () async {
      final t = build({
        'POST /auth/social': () => _json(401, {'message': 'Invalid token'}),
      });

      expect(
        await t.repo.signInWith(SocialProvider.apple),
        SignInOutcome.failure,
      );
      expect(SessionController.accessToken, 'anon');
    });
  });

  group('link', () {
    test('success returns the fresh identity list', () async {
      final t = build({
        'POST /me/identities': () => _json(200, [
          {
            'provider': 'apple',
            'email': 'x@privaterelay.appleid.com',
            'linkedAt': '2026-11-22T10:00:00Z',
          },
          {'provider': 'github', 'email': null, 'linkedAt': null},
        ]),
      });

      final r = await t.repo.link(SocialProvider.apple);

      expect(r.outcome, LinkOutcome.linked);
      expect(r.identities, hasLength(1)); // unknown provider dropped
      expect(r.identities!.single.email, 'x@privaterelay.appleid.com');
    });

    test('409 identity_in_use → identityInUse', () async {
      final t = build({
        'POST /me/identities': () => _json(409, {
          'statusCode': 409,
          'code': 'identity_in_use',
          'message': 'in use',
        }),
      });
      expect(
        (await t.repo.link(SocialProvider.google)).outcome,
        LinkOutcome.identityInUse,
      );
    });

    test('409 provider_already_linked → alreadyLinked', () async {
      final t = build({
        'POST /me/identities': () =>
            _json(409, {'code': 'provider_already_linked'}),
      });
      expect(
        (await t.repo.link(SocialProvider.google)).outcome,
        LinkOutcome.alreadyLinked,
      );
    });

    test('cancel → cancelled without a request', () async {
      final t = build({}, const SocialAuthCancelled());
      expect(
        (await t.repo.link(SocialProvider.apple)).outcome,
        LinkOutcome.cancelled,
      );
      expect(t.http.calls, isEmpty);
    });

    test('unlink: 404 counts as done, Google is signed out', () async {
      final t = build({
        'DELETE /me/identities/google': () => _json(404, {'message': 'no'}),
      });
      await t.repo.unlink(SocialProvider.google);
      expect(t.social.signedOut, isTrue);
    });
  });

  group('server profile mapping', () {
    test('maps every field and skips unknown enum names', () {
      final p = MeResponse.profileFromServer(_serverProfile);
      expect(p.birthDate, DateTime(1995, 6, 15));
      expect(p.birthHour, 7);
      expect(p.birthMinute, 5);
      expect(p.birthPlace, 'Bakı');
      expect(p.latitude, 40.4);
      expect(p.longitude, 49.87);
      expect(p.timezone, 'Asia/Baku');
      expect(p.interests, {Interest.love, Interest.career});
      expect(p.relationship, RelationshipStatus.partner);
    });

    test('null / unknown values are tolerated', () {
      final p = MeResponse.profileFromServer({
        'name': 'A',
        'birthDate': '2000-01-02',
        'birthTime': null,
        'birthPlace': null,
        'latitude': null,
        'longitude': null,
        'timezone': null,
        'interests': null,
        'relationship': 'situationship',
      });
      expect(p.knowsBirthTime, isFalse);
      expect(p.birthMinute, isNull);
      expect(p.hasCoordinates, isFalse);
      expect(p.interests, isEmpty);
      expect(p.relationship, isNull);
    });

    test('GET /me with no profile', () {
      final me = MeResponse.fromJson({
        'id': 'u',
        'createdAt': '2026-01-01T00:00:00Z',
        'premium': false,
        'profile': null,
      });
      expect(me.profile, isNull);
    });
  });
}
