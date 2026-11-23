import 'dart:io';

import 'package:hesperis/core/base/hive/base_hive.dart';
import 'package:hesperis/core/controllers/settings_controller.dart';
import 'package:hesperis/core/di/locator.dart';
import 'package:hesperis/cubits/onboarding/onboarding_cubit.dart';
import 'package:hesperis/data/contracts/profile/profile_contract.dart';
import 'package:hesperis/data/models/local/settings_local_model.dart';
import 'package:hesperis/data/models/local/user_profile_local_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';

import '../fakes/fake_notifications.dart';
import '../me/fakes.dart';

class _MemoryProfile implements ProfileContract {
  UserProfileLocalModel? saved;

  @override
  UserProfileLocalModel? get current => saved;

  @override
  Future<void> save(UserProfileLocalModel profile) async => saved = profile;

  @override
  Future<void> syncPending() async {}
}

void main() {
  late Directory dir;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('hesperis_test');
    Hive.init(dir.path);
    await locator.reset();
    locator.registerSingleton(
      BaseHive<SettingsLocalModel>(
        await Hive.openBox<String>('settings_test'),
        SettingsLocalModel.fromJson,
      ),
    );
  });

  tearDown(() async {
    await Hive.close();
    await dir.delete(recursive: true);
  });

  test('cannot continue birth step without a name', () {
    final cubit = OnboardingCubit(
      _MemoryProfile(),
      FakeMe(),
      FakeNotifications(),
    );
    expect(cubit.state.canContinueBirth, isFalse);
    cubit.setName('  Nərmin ');
    expect(cubit.state.canContinueBirth, isTrue);
  });

  test('toggles interests and relationship', () {
    final cubit =
        OnboardingCubit(_MemoryProfile(), FakeMe(), FakeNotifications())
          ..toggleInterest(Interest.love)
          ..toggleInterest(Interest.money)
          ..setRelationship(RelationshipStatus.single)
          ..setRelationship(RelationshipStatus.single);

    expect(cubit.state.interests, {Interest.growth, Interest.money});
    expect(cubit.state.relationship, isNull);
  });

  test('unknown birth time is stored as null', () {
    final cubit =
        OnboardingCubit(_MemoryProfile(), FakeMe(), FakeNotifications())
          ..setName('A')
          ..setBirthTime(6, 40)
          ..setTimeUnknown(true);

    final profile = cubit.state.toProfile();
    expect(profile.knowsBirthTime, isFalse);
    expect(profile.birthMoment.hour, 12);
  });

  test('complete saves profile and marks onboarding done', () async {
    final repo = _MemoryProfile();
    final cubit = OnboardingCubit(repo, FakeMe(), FakeNotifications())
      ..setName('Nərmin')
      ..setBirthDate(DateTime(1997, 11, 14))
      ..setBirthPlace('Bakı');

    await cubit.complete();

    expect(repo.saved?.name, 'Nərmin');
    expect(repo.saved?.birthPlace, 'Bakı');
    expect(SettingsController.onboardCompleted, isTrue);
  });

  test('profile survives JSON round trip', () {
    final profile = UserProfileLocalModel(
      name: 'N',
      birthDate: DateTime(1997, 11, 14),
      birthHour: 6,
      birthMinute: 40,
      interests: const {Interest.spirit},
      relationship: RelationshipStatus.partner,
    );
    expect(UserProfileLocalModel.fromJson(profile.toJson()), profile);
  });
}
