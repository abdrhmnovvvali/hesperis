import 'package:hesperis/data/contracts/notifications/notifications_contract.dart';
import 'package:hesperis/data/models/local/me/me_prefs_model.dart';

/// Contract-level fake for cubit tests.
class FakeNotifications implements NotificationsContract {
  FakeNotifications({this.permitted = false, this.grantOnRequest = true});

  bool permitted;
  bool grantOnRequest;
  int permissionRequests = 0;
  final synced = <MePrefsModel?>[];
  bool unregistered = false;

  @override
  Future<bool> isPermitted() async => permitted;

  int undecidedPrompts = 0;

  @override
  Future<void> promptIfUndecided() async {
    if (!deferred) undecidedPrompts++;
  }

  bool deferred = false;

  @override
  void deferPrompt() => deferred = true;

  @override
  Future<bool> requestPermissionAndRegister() async {
    permissionRequests++;
    return permitted = grantOnRequest;
  }

  @override
  Future<void> registerIfPermitted() async {}

  @override
  Future<void> syncSettings([MePrefsModel? prefs]) async => synced.add(prefs);

  @override
  Future<void> unregister() async => unregistered = true;

  @override
  Future<String?> takeLaunchRoute() async => null;

  @override
  Stream<String> get openedRoutes => const Stream.empty();
}
