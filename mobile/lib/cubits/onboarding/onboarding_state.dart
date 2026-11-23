part of 'onboarding_cubit.dart';

final class OnboardingState extends Equatable {
  const OnboardingState({
    required this.birthDate,
    this.name = '',
    this.birthHour = 12,
    this.birthMinute = 0,
    this.timeUnknown = false,
    this.birthPlace = '',
    this.latitude,
    this.longitude,
    this.timezone,
    this.interests = const {Interest.love, Interest.growth},
    this.relationship,
    this.yearlyPlan = true,
    this.notifications = const {
      NotificationPref.morning,
      NotificationPref.evening,
      NotificationPref.moon,
    },
    this.saving = false,
  });

  final String name;
  final DateTime birthDate;
  final int birthHour;
  final int birthMinute;
  final bool timeUnknown;
  final String birthPlace;

  /// Set only when [birthPlace] was picked from the place search.
  final double? latitude;
  final double? longitude;
  final String? timezone;
  final Set<Interest> interests;
  final RelationshipStatus? relationship;
  final bool yearlyPlan;
  final Set<NotificationPref> notifications;
  final bool saving;

  bool get canContinueBirth => name.trim().isNotEmpty;
  bool get canContinueInterests => interests.isNotEmpty;

  UserProfileLocalModel toProfile() => UserProfileLocalModel(
    name: name.trim(),
    birthDate: birthDate,
    birthHour: timeUnknown ? null : birthHour,
    birthMinute: timeUnknown ? null : birthMinute,
    birthPlace: birthPlace.trim().isEmpty ? null : birthPlace.trim(),
    latitude: latitude,
    longitude: longitude,
    timezone: timezone,
    interests: interests,
    relationship: relationship,
  );

  /// The toggles of the notify step written into the Me prefs.
  MePrefsModel applyNotifications(MePrefsModel prefs) => prefs.copyWith(
    morningOn: notifications.contains(NotificationPref.morning),
    eveningOn: notifications.contains(NotificationPref.evening),
    moonEvents: notifications.contains(NotificationPref.moon),
    retrograde: notifications.contains(NotificationPref.retrograde),
  );

  OnboardingState copyWith({
    String? name,
    DateTime? birthDate,
    int? birthHour,
    int? birthMinute,
    bool? timeUnknown,
    String? birthPlace,
    double? latitude,
    double? longitude,
    String? timezone,
    bool clearCoordinates = false,
    Set<Interest>? interests,
    RelationshipStatus? relationship,
    bool clearRelationship = false,
    bool? yearlyPlan,
    Set<NotificationPref>? notifications,
    bool? saving,
  }) => OnboardingState(
    name: name ?? this.name,
    birthDate: birthDate ?? this.birthDate,
    birthHour: birthHour ?? this.birthHour,
    birthMinute: birthMinute ?? this.birthMinute,
    timeUnknown: timeUnknown ?? this.timeUnknown,
    birthPlace: birthPlace ?? this.birthPlace,
    latitude: clearCoordinates ? null : latitude ?? this.latitude,
    longitude: clearCoordinates ? null : longitude ?? this.longitude,
    timezone: clearCoordinates ? null : timezone ?? this.timezone,
    interests: interests ?? this.interests,
    relationship: clearRelationship ? null : relationship ?? this.relationship,
    yearlyPlan: yearlyPlan ?? this.yearlyPlan,
    notifications: notifications ?? this.notifications,
    saving: saving ?? this.saving,
  );

  @override
  List<Object?> get props => [
    name,
    birthDate,
    birthHour,
    birthMinute,
    timeUnknown,
    birthPlace,
    latitude,
    longitude,
    timezone,
    interests,
    relationship,
    yearlyPlan,
    notifications,
    saving,
  ];
}
