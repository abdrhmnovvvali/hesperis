import '../../../core/base/model/base_model.dart';
import '../local/me/me_prefs_model.dart';

/// Body of `GET / PATCH /me/notifications`. The server sends the morning /
/// evening pushes at the user's local time ([timezone]) in [language].
class NotificationSettingsModel extends BaseModel {
  const NotificationSettingsModel({
    required this.morning,
    required this.morningTime,
    required this.evening,
    required this.eveningTime,
    required this.moon,
    required this.retrograde,
    this.timezone,
    this.language,
  });

  factory NotificationSettingsModel.fromPrefs(
    MePrefsModel prefs, {
    String? timezone,
    String? language,
  }) => NotificationSettingsModel(
    morning: prefs.morningOn,
    morningTime: prefs.morningLabel,
    evening: prefs.eveningOn,
    eveningTime: prefs.eveningLabel,
    moon: prefs.moonEvents,
    retrograde: prefs.retrograde,
    timezone: timezone,
    language: language,
  );

  factory NotificationSettingsModel.fromJson(dynamic json) =>
      NotificationSettingsModel(
        morning: json['morning'] as bool? ?? true,
        morningTime: json['morningTime'] as String? ?? '08:30',
        evening: json['evening'] as bool? ?? true,
        eveningTime: json['eveningTime'] as String? ?? '21:30',
        moon: json['moon'] as bool? ?? true,
        retrograde: json['retrograde'] as bool? ?? false,
        timezone: json['timezone'] as String?,
        language: json['language'] as String?,
      );

  final bool morning;

  /// `HH:mm`, local to [timezone].
  final String morningTime;
  final bool evening;
  final String eveningTime;
  final bool moon;
  final bool retrograde;

  /// IANA zone of the device (e.g. `Asia/Baku`). Omitted when unknown.
  final String? timezone;

  /// `az` | `en` | `ru` | `tr`.
  final String? language;

  @override
  Map<String, dynamic> toJson() => {
    'morning': morning,
    'morningTime': morningTime,
    'evening': evening,
    'eveningTime': eveningTime,
    'moon': moon,
    'retrograde': retrograde,
    if (timezone != null) 'timezone': timezone,
    if (language != null) 'language': language,
  };

  @override
  List<Object?> get props => [
    morning,
    morningTime,
    evening,
    eveningTime,
    moon,
    retrograde,
    timezone,
    language,
  ];
}
