import 'dart:async';

import 'package:dio/dio.dart';

import '../../../core/controllers/session_controller.dart';
import '../../../core/controllers/settings_controller.dart';
import '../../../core/helpers/logger.dart';
import '../../contracts/auth/auth_contract.dart';
import '../../contracts/profile/profile_contract.dart';
import '../../contracts/session/session_contract.dart';
import '../../data_sources/local/profile/profile_local_data_source.dart';
import '../../data_sources/remote/account/account_remote_data_source.dart';
import '../../data_sources/remote/account/identities_remote_data_source.dart';
import '../../data_sources/remote/auth/auth_remote_data_source.dart';
import '../../data_sources/remote/auth/social_auth_data_source.dart';
import '../../models/auth/social_auth_models.dart';

class AuthRepository implements AuthContract {
  AuthRepository(
    this._social,
    this._auth,
    this._identities,
    this._account,
    this._localProfile,
    this._profile,
    this._session,
  );

  final SocialAuthDataSource _social;
  final AuthRemoteDataSource _auth;
  final IdentitiesRemoteDataSource _identities;
  final AccountRemoteDataSource _account;
  final ProfileLocalDataSource _localProfile;
  final ProfileContract _profile;
  final SessionContract _session;

  @override
  Set<SocialProvider> get availableProviders => _social.availableProviders;

  @override
  Future<SignInOutcome> signInWith(SocialProvider provider) async {
    try {
      final credential = switch (await _social.authenticate(provider)) {
        SocialAuthSuccess(:final credential) => credential,
        SocialAuthCancelled() => null,
      };
      if (credential == null) return SignInOutcome.cancelled;

      final res = await _auth.signInWithSocial(
        credential,
        deviceId: SettingsController.settings.installationId,
      );
      await SessionController.saveTokens(
        access: res.accessToken,
        refresh: res.refreshToken,
      );
      log.success('Signed in with ${provider.name} (${res.userId})');

      if (res.hasProfile) {
        final profile = (await _account.getMe()).profile;
        if (profile != null) {
          if (!await _localProfile.write(profile)) {
            throw StateError('Profile could not be saved');
          }
          // Came from the server: nothing to push back.
          await SettingsController.save(
            SettingsController.settings.copyWith(
              onboardCompleted: true,
              profileSyncPending: false,
            ),
          );
          return SignInOutcome.restored;
        }
      }

      // Account without a profile. If this device already has one (switching
      // accounts from Settings), hand it to the new account.
      if (_localProfile.read() != null) {
        await SettingsController.save(
          SettingsController.settings.copyWith(profileSyncPending: true),
        );
        unawaited(_profile.syncPending());
      }
      return SignInOutcome.newAccount;
    } catch (e, s) {
      log.warning('Sign in with ${provider.name} failed: $e\n$s');
      return SignInOutcome.failure;
    }
  }

  @override
  Future<List<LinkedIdentity>> linkedIdentities() async {
    if (!await _session.ensureSession()) {
      throw StateError('No server session');
    }
    return _identities.list();
  }

  @override
  Future<LinkResult> link(SocialProvider provider) async {
    try {
      final credential = switch (await _social.authenticate(provider)) {
        SocialAuthSuccess(:final credential) => credential,
        SocialAuthCancelled() => null,
      };
      if (credential == null) return const LinkResult(LinkOutcome.cancelled);
      if (!await _session.ensureSession()) {
        return const LinkResult(LinkOutcome.failure);
      }
      return LinkResult(LinkOutcome.linked, await _identities.link(credential));
    } on DioException catch (e) {
      final data = e.response?.data;
      if (e.response?.statusCode == 409 && data is Map) {
        switch (data['code']) {
          case 'identity_in_use':
            return const LinkResult(LinkOutcome.identityInUse);
          case 'provider_already_linked':
            return const LinkResult(LinkOutcome.alreadyLinked);
        }
      }
      log.warning('Link ${provider.name} failed: $e');
      return const LinkResult(LinkOutcome.failure);
    } catch (e) {
      log.warning('Link ${provider.name} failed: $e');
      return const LinkResult(LinkOutcome.failure);
    }
  }

  @override
  Future<void> unlink(SocialProvider provider) async {
    try {
      await _identities.unlink(provider);
    } on DioException catch (e) {
      if (e.response?.statusCode != 404) rethrow;
    }
    if (provider == SocialProvider.google) await _social.signOut();
  }

  @override
  Future<void> signOutRemote() async {
    final refresh = SessionController.refreshToken;
    if (refresh == null) return;
    try {
      await _auth.logout(refresh);
    } catch (e) {
      log.warning('Server logout failed: $e');
    }
  }

  @override
  Future<void> signOutProviders() async {
    try {
      await _social.signOut();
    } catch (e) {
      log.warning('Provider sign-out failed: $e');
    }
  }
}
