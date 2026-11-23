/// Hands the route of a push that launched the app from the startup code to
/// the splash screen, which opens it instead of Today.
class PushNavigation {
  const PushNavigation._();

  static String? _launchRoute;

  static set launchRoute(String? route) => _launchRoute = route;

  /// Returns the pending route once.
  static String? takeLaunchRoute() {
    final route = _launchRoute;
    _launchRoute = null;
    return route;
  }
}
