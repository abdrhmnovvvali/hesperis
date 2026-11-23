import '../../models/auth/social_auth_models.dart';

enum SignInOutcome {
  /// Existing account with a saved profile: profile written locally,
  /// onboarding marked done.
  restored,

  /// Signed in, but the account has no profile yet (new or never finished).
  newAccount,

  /// The user closed the Apple / Google sheet.
  cancelled,
  failure,
}

enum LinkOutcome {
  linked,
  cancelled,

  /// The identity already belongs to another account (409 identity_in_use).
  identityInUse,

  /// This account already has a different identity of that provider.
  alreadyLinked,
  failure,
}

class LinkResult {
  const LinkResult(this.outcome, [this.identities]);

  final LinkOutcome outcome;

  /// Fresh list after a successful link.
  final List<LinkedIdentity>? identities;
}

/// Sign in with Apple / Google and manage linked identities.
abstract interface class AuthContract {
  Set<SocialProvider> get availableProviders;

  /// Replaces the current (anonymous) session with the account that owns
  /// the identity. Local-only data (journal etc.) stays on the device.
  Future<SignInOutcome> signInWith(SocialProvider provider);

  /// Throws when the server can't be reached.
  Future<List<LinkedIdentity>> linkedIdentities();

  Future<LinkResult> link(SocialProvider provider);

  /// Throws on failure; "not linked" (404) counts as done.
  Future<void> unlink(SocialProvider provider);

  /// Best effort, never throws (used by account deletion).
  Future<void> signOutProviders();

  /// Sign out: revokes this install's refresh token on the server. Best
  /// effort, never throws (the local session is dropped regardless).
  Future<void> signOutRemote();
}
