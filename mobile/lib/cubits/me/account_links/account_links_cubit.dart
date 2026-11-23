import 'package:equatable/equatable.dart';

import '../../../core/base/cubit/base_cubit.dart';
import '../../../data/contracts/auth/auth_contract.dart';
import '../../../data/models/auth/social_auth_models.dart';

class AccountLinksData extends Equatable {
  const AccountLinksData({this.identities = const [], this.busy});

  final List<LinkedIdentity> identities;

  /// Provider with a link / unlink request in flight.
  final SocialProvider? busy;

  LinkedIdentity? identity(SocialProvider p) {
    for (final i in identities) {
      if (i.provider == p) return i;
    }
    return null;
  }

  @override
  List<Object?> get props => [identities, busy];
}

/// Settings → "Hesab": linked Apple / Google identities.
class AccountLinksCubit extends BaseCubit<AccountLinksData> {
  AccountLinksCubit(this._auth);

  final AuthContract _auth;

  Set<SocialProvider> get available => _auth.availableProviders;

  Future<void> load() => run(
    () async => AccountLinksData(identities: await _auth.linkedIdentities()),
  );

  Future<LinkOutcome> link(SocialProvider provider) async {
    final current = data ?? const AccountLinksData();
    emit(
      Success(AccountLinksData(identities: current.identities, busy: provider)),
    );
    final result = await _auth.link(provider);
    if (!isClosed) {
      emit(
        Success(
          AccountLinksData(identities: result.identities ?? current.identities),
        ),
      );
    }
    return result.outcome;
  }

  /// "Switch to that account" after [LinkOutcome.identityInUse].
  Future<SignInOutcome> switchTo(SocialProvider provider) async {
    final current = data ?? const AccountLinksData();
    emit(
      Success(AccountLinksData(identities: current.identities, busy: provider)),
    );
    final outcome = await _auth.signInWith(provider);
    if (!isClosed) emit(Success(current));
    return outcome;
  }

  /// Returns false when the server call failed.
  Future<bool> unlink(SocialProvider provider) async {
    final current = data ?? const AccountLinksData();
    emit(
      Success(AccountLinksData(identities: current.identities, busy: provider)),
    );
    try {
      await _auth.unlink(provider);
      if (!isClosed) {
        emit(
          Success(
            AccountLinksData(
              identities: [
                for (final i in current.identities)
                  if (i.provider != provider) i,
              ],
            ),
          ),
        );
      }
      return true;
    } catch (_) {
      if (!isClosed) emit(Success(current));
      return false;
    }
  }
}
