import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/controllers/settings_controller.dart';
import '../../core/helpers/logger.dart';
import '../../data/contracts/me/me_contract.dart';
import '../../data/contracts/notifications/notifications_contract.dart';
import '../../data/contracts/profile/profile_contract.dart';
import '../../data/models/local/me/me_prefs_model.dart';
import '../../data/models/local/user_profile_local_model.dart';

part 'onboarding_state.dart';

enum NotificationPref { morning, evening, moon, retrograde }

/// Holds the whole onboarding form across its screens.
class OnboardingCubit extends Cubit<OnboardingState> {
  OnboardingCubit(this._profile, this._me, this._notifications)
    : super(OnboardingState(birthDate: DateTime(1997, 11, 14)));

  final ProfileContract _profile;
  final MeContract _me;
  final NotificationsContract _notifications;

  void setName(String value) => emit(state.copyWith(name: value));

  void setBirthDate(DateTime value) => emit(state.copyWith(birthDate: value));

  void setBirthTime(int hour, int minute) =>
      emit(state.copyWith(birthHour: hour, birthMinute: minute));

  void setTimeUnknown(bool value) => emit(state.copyWith(timeUnknown: value));

  /// Free text keeps no coordinates; a place picked from the search
  /// passes its coordinates and IANA zone.
  void setBirthPlace(
    String value, {
    double? latitude,
    double? longitude,
    String? timezone,
  }) {
    final exact = latitude != null && longitude != null && timezone != null;
    emit(
      state.copyWith(
        birthPlace: value,
        clearCoordinates: !exact,
        latitude: latitude,
        longitude: longitude,
        timezone: timezone,
      ),
    );
  }

  void toggleInterest(Interest interest) {
    final next = {...state.interests};
    next.contains(interest) ? next.remove(interest) : next.add(interest);
    emit(state.copyWith(interests: next));
  }

  void setRelationship(RelationshipStatus status) =>
      state.relationship == status
      ? emit(state.copyWith(clearRelationship: true))
      : emit(state.copyWith(relationship: status));

  void selectPlan({required bool yearly}) =>
      emit(state.copyWith(yearlyPlan: yearly));

  void toggleNotification(NotificationPref pref) {
    final next = {...state.notifications};
    next.contains(pref) ? next.remove(pref) : next.add(pref);
    emit(state.copyWith(notifications: next));
  }

  /// Last step. Saves the profile and the chosen reminders, marks
  /// onboarding as done, then (only with [allowNotifications]) shows the OS
  /// permission prompt and registers this install for pushes. A refusal
  /// still finishes onboarding.
  Future<void> complete({bool allowNotifications = false}) async {
    emit(state.copyWith(saving: true));
    await _profile.save(state.toProfile());
    await SettingsController.save(
      SettingsController.settings.copyWith(onboardCompleted: true),
    );
    try {
      final prefs = state.applyNotifications(await _me.prefs());
      await _me.savePrefs(prefs);
      if (allowNotifications) {
        await _notifications.requestPermissionAndRegister();
      } else {
        _notifications.deferPrompt();
      }
      unawaited(_notifications.syncSettings(prefs));
    } catch (e) {
      log.warning('Saving notification prefs failed: $e');
    }
    if (!isClosed) emit(state.copyWith(saving: false));
  }
}
