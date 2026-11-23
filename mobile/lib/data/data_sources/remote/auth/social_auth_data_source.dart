import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

import '../../../../core/helpers/configs.dart';
import '../../../../core/helpers/logger.dart';
import '../../../models/auth/social_auth_models.dart';

/// Native Apple / Google sign-in sheets. Kept behind an interface so tests
/// never touch platform channels.
abstract interface class SocialAuthDataSource {
  /// Providers usable on this device with the current build config.
  Set<SocialProvider> get availableProviders;

  /// Shows the provider's sign-in UI. Throws on real errors; a user cancel
  /// resolves to [SocialAuthCancelled].
  Future<SocialAuthResult> authenticate(SocialProvider provider);

  /// Best effort: forgets the Google account on this device.
  Future<void> signOut();
}

class PluginSocialAuthDataSource implements SocialAuthDataSource {
  PluginSocialAuthDataSource({
    this._iosClientId = Configs.googleIosClientId,
    this._serverClientId = Configs.googleServerClientId,
  });

  final String _iosClientId;
  final String _serverClientId;
  Future<void>? _googleInit;

  bool get _isIOS => !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;
  bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  Set<SocialProvider> get availableProviders => {
    // Apple on Android would need a web flow + service id: not supported.
    if (_isIOS) SocialProvider.apple,
    if ((_isIOS && _iosClientId.isNotEmpty) ||
        (_isAndroid && _serverClientId.isNotEmpty))
      SocialProvider.google,
  };

  @override
  Future<SocialAuthResult> authenticate(SocialProvider provider) =>
      switch (provider) {
        SocialProvider.apple => _apple(),
        SocialProvider.google => _google(),
      };

  Future<SocialAuthResult> _apple() async {
    final rawNonce = _randomNonce();
    try {
      final c = await SignInWithApple.getAppleIDCredential(
        scopes: const [AppleIDAuthorizationScopes.email],
        // Apple puts sha256(nonce) into the token; the server gets the raw
        // value and compares.
        nonce: sha256.convert(utf8.encode(rawNonce)).toString(),
      );
      final token = c.identityToken;
      if (token == null) throw StateError('Apple returned no identity token');
      return SocialAuthSuccess(
        SocialCredential(
          provider: SocialProvider.apple,
          idToken: token,
          nonce: rawNonce,
          authorizationCode: c.authorizationCode,
        ),
      );
    } on SignInWithAppleAuthorizationException catch (e) {
      if (e.code == AuthorizationErrorCode.canceled) {
        return const SocialAuthCancelled();
      }
      rethrow;
    }
  }

  Future<void> _ensureGoogle() => _googleInit ??= GoogleSignIn.instance
      .initialize(
        clientId: _isIOS && _iosClientId.isNotEmpty ? _iosClientId : null,
        serverClientId: _serverClientId.isEmpty ? null : _serverClientId,
      )
      .catchError((Object e) {
        _googleInit = null; // allow a retry
        throw e;
      });

  Future<SocialAuthResult> _google() async {
    await _ensureGoogle();
    try {
      final account = await GoogleSignIn.instance.authenticate();
      final token = account.authentication.idToken;
      if (token == null) throw StateError('Google returned no ID token');
      return SocialAuthSuccess(
        SocialCredential(provider: SocialProvider.google, idToken: token),
      );
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled ||
          e.code == GoogleSignInExceptionCode.interrupted) {
        return const SocialAuthCancelled();
      }
      rethrow;
    }
  }

  @override
  Future<void> signOut() async {
    if (!availableProviders.contains(SocialProvider.google)) return;
    try {
      await _ensureGoogle();
      await GoogleSignIn.instance.disconnect();
    } catch (e) {
      log.warning('Google sign-out skipped: $e');
    }
  }

  static String _randomNonce([int length = 32]) {
    const chars =
        '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz-._';
    final rnd = Random.secure();
    return List.generate(
      length,
      (_) => chars[rnd.nextInt(chars.length)],
    ).join();
  }
}
