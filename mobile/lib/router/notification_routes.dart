import '../data/models/notifications/push_models.dart';
import 'app_router.dart';

/// Where a tapped push opens. The payload's `route` wins when it is a known
/// in-app screen; otherwise `type` picks the screen. Anything else (unknown
/// paths, onboarding, malformed data) is ignored so a push can't send the
/// user somewhere unexpected.
class NotificationRoutes {
  const NotificationRoutes._();

  static const byType = {
    PushType.morning: AppRoutes.today,
    PushType.evening: AppRoutes.todayEvening,
    PushType.moon: AppRoutes.ritualMoonCalendar,
    PushType.retrograde: AppRoutes.cosmos,
  };

  /// Screens a push may open directly.
  static const allowed = {
    AppRoutes.today,
    AppRoutes.todayEvening,
    AppRoutes.todayMood,
    AppRoutes.cosmos,
    AppRoutes.cosmosHoroscope,
    AppRoutes.cosmosNatal,
    AppRoutes.tarot,
    AppRoutes.tarotDaily,
    AppRoutes.ritual,
    AppRoutes.ritualMoonCalendar,
    AppRoutes.ritualFullMoon,
    AppRoutes.ritualAffirmations,
    AppRoutes.me,
  };

  static String? resolve(Map<String, dynamic>? data) {
    if (data == null) return null;
    final route = data['route'];
    if (route is String) {
      final uri = Uri.tryParse(route.trim());
      if (uri != null &&
          !uri.hasScheme &&
          !uri.hasAuthority &&
          allowed.contains(uri.path)) {
        return uri.toString();
      }
    }
    final type = PushType.values.asNameMap()[data['type']];
    return type == null ? null : byType[type];
  }
}
