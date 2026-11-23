import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/contracts/me/me_contract.dart';
import '../../../data/contracts/notifications/notifications_contract.dart';
import '../../../data/contracts/profile/profile_contract.dart';
import '../../../data/models/local/me/me_prefs_model.dart';
import '../../../data/models/local/user_profile_local_model.dart';

class MeSettingsState extends Equatable {
  const MeSettingsState({
    this.prefs = const MePrefsModel(),
    this.profile,
    this.ready = false,
    this.deleting = false,
    this.pushPermitted = true,
  });

  final MePrefsModel prefs;
  final UserProfileLocalModel? profile;
  final bool ready;
  final bool deleting;

  /// OS notification permission. Until known, assume yes so the "turn on"
  /// hint doesn't flash.
  final bool pushPermitted;

  MeSettingsState copyWith({
    MePrefsModel? prefs,
    UserProfileLocalModel? profile,
    bool? ready,
    bool? deleting,
    bool? pushPermitted,
  }) => MeSettingsState(
    prefs: prefs ?? this.prefs,
    profile: profile ?? this.profile,
    ready: ready ?? this.ready,
    deleting: deleting ?? this.deleting,
    pushPermitted: pushPermitted ?? this.pushPermitted,
  );

  @override
  List<Object?> get props => [prefs, profile, ready, deleting, pushPermitted];
}

class MeSettingsCubit extends Cubit<MeSettingsState> {
  MeSettingsCubit(this._me, this._profile, this._notifications)
    : super(const MeSettingsState());

  final MeContract _me;
  final ProfileContract _profile;
  final NotificationsContract _notifications;

  Future<void> load() async {
    final prefs = await _me.prefs();
    final permitted = await _notifications.isPermitted();
    if (isClosed) return;
    emit(
      MeSettingsState(
        prefs: prefs,
        profile: _profile.current,
        ready: true,
        pushPermitted: permitted,
      ),
    );
  }

  Future<void> _savePrefs(MePrefsModel prefs) async {
    emit(state.copyWith(prefs: prefs));
    await _me.savePrefs(prefs);
  }

  /// Saves locally, then mirrors to the server (which sends the pushes).
  Future<void> _saveNotificationPrefs(MePrefsModel prefs) async {
    await _savePrefs(prefs);
    unawaited(_notifications.syncSettings(prefs));
  }

  /// Shows the OS prompt (if still possible). Returns false when pushes
  /// stay off, e.g. iOS after an earlier refusal: Settings app only.
  Future<bool> requestPushPermission() async {
    final granted = await _notifications.requestPermissionAndRegister();
    if (granted) unawaited(_notifications.syncSettings(state.prefs));
    if (!isClosed) emit(state.copyWith(pushPermitted: granted));
    return granted;
  }

  /// Re-reads the OS permission (e.g. back from the Settings app).
  Future<void> refreshPushPermission() async {
    final permitted = await _notifications.isPermitted();
    if (!isClosed) emit(state.copyWith(pushPermitted: permitted));
  }

  /// New / Full Moon alerts (sent at the morning time).
  Future<void> setMoonEvents(bool on) =>
      _saveNotificationPrefs(state.prefs.copyWith(moonEvents: on));

  /// Retrograde station alerts (sent at the morning time).
  Future<void> setRetrograde(bool on) =>
      _saveNotificationPrefs(state.prefs.copyWith(retrograde: on));

  Future<void> setMorningOn(bool on) =>
      _saveNotificationPrefs(state.prefs.copyWith(morningOn: on));

  Future<void> setEveningOn(bool on) =>
      _saveNotificationPrefs(state.prefs.copyWith(eveningOn: on));

  /// TODO(local_auth): enforce the lock when opening the journal.
  Future<void> setJournalLock(bool on) =>
      _savePrefs(state.prefs.copyWith(journalLock: on));

  Future<void> setMorning(int hour, int minute) => _saveNotificationPrefs(
    state.prefs.copyWith(morningHour: hour, morningMinute: minute),
  );

  Future<void> setEvening(int hour, int minute) => _saveNotificationPrefs(
    state.prefs.copyWith(eveningHour: hour, eveningMinute: minute),
  );

  Future<void> saveProfile(UserProfileLocalModel profile) async {
    await _profile.save(profile);
    if (!isClosed) emit(state.copyWith(profile: profile));
  }

  Future<void> setInterests(Set<Interest> interests) async {
    final p = state.profile;
    if (p == null) return;
    await saveProfile(p.copyWith(interests: interests));
  }

  /// Ends the session and wipes the device; the account stays on the server.
  Future<bool> signOut() async {
    emit(state.copyWith(deleting: true));
    try {
      await _me.signOut();
      return true;
    } catch (_) {
      if (!isClosed) emit(state.copyWith(deleting: false));
      return false;
    }
  }

  /// Wipes all local data; the page then routes to onboarding.
  Future<bool> deleteAccount() async {
    emit(state.copyWith(deleting: true));
    try {
      await _me.deleteAccount();
      return true;
    } catch (_) {
      if (!isClosed) emit(state.copyWith(deleting: false));
      return false;
    }
  }
}
