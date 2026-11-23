import '../../core/base/cubit/base_cubit.dart';
import '../../data/contracts/auth/auth_contract.dart';
import '../../data/models/auth/social_auth_models.dart';

/// "Daxil ol" sheet: Sign in with Apple / Google.
class SocialSignInCubit extends BaseCubit<SignInOutcome> {
  SocialSignInCubit(this._auth);

  final AuthContract _auth;
  SocialProvider? _active;

  Set<SocialProvider> get providers => _auth.availableProviders;

  /// The provider whose button shows a spinner.
  SocialProvider? get activeProvider => state is Loading ? _active : null;

  Future<void> signIn(SocialProvider provider) {
    _active = provider;
    return run(() => _auth.signInWith(provider));
  }
}
