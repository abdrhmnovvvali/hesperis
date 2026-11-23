import '../../../core/astro/zodiac.dart';
import '../../../core/base/model/base_model.dart';

enum Interest { love, career, money, growth, spirit, calm }

enum RelationshipStatus { single, dating, partner, complex }

/// The user's personal data collected in onboarding. Stored on device;
/// synced to the backend once auth exists.
class UserProfileLocalModel extends BaseModel {
  const UserProfileLocalModel({
    required this.name,
    required this.birthDate,
    this.birthHour,
    this.birthMinute,
    this.birthPlace,
    this.latitude,
    this.longitude,
    this.timezone,
    this.interests = const {},
    this.relationship,
  });

  factory UserProfileLocalModel.fromJson(dynamic json) => UserProfileLocalModel(
    name: json['name'] as String,
    birthDate: DateTime.parse(json['birth_date'] as String),
    birthHour: json['birth_hour'] as int?,
    birthMinute: json['birth_minute'] as int?,
    birthPlace: json['birth_place'] as String?,
    // Added later: older saved profiles simply have no coordinates.
    latitude: (json['latitude'] as num?)?.toDouble(),
    longitude: (json['longitude'] as num?)?.toDouble(),
    timezone: json['timezone'] as String?,
    interests: ((json['interests'] as List?) ?? [])
        .map((e) => Interest.values.byName(e as String))
        .toSet(),
    relationship: json['relationship'] == null
        ? null
        : RelationshipStatus.values.byName(json['relationship'] as String),
  );

  final String name;

  /// Date only (local calendar day).
  final DateTime birthDate;

  /// Null when the user doesn't know the time.
  final int? birthHour;
  final int? birthMinute;
  final String? birthPlace;

  /// Coordinates and IANA zone of [birthPlace] when it was picked from the
  /// place search. Null for free-text places (offline / not found).
  final double? latitude;
  final double? longitude;
  final String? timezone;
  final Set<Interest> interests;
  final RelationshipStatus? relationship;

  bool get knowsBirthTime => birthHour != null;

  bool get hasCoordinates =>
      latitude != null && longitude != null && timezone != null;

  /// Rising sign and houses need both the exact time and the place.
  bool get canComputeAscendant => knowsBirthTime && hasCoordinates;

  ZodiacSign get sunSign => ZodiacSign.fromDate(birthDate);

  /// Birth moment used for on-device estimates (noon if time unknown).
  DateTime get birthMoment => DateTime(
    birthDate.year,
    birthDate.month,
    birthDate.day,
    birthHour ?? 12,
    birthMinute ?? 0,
  );

  UserProfileLocalModel copyWith({
    String? name,
    DateTime? birthDate,
    Set<Interest>? interests,
    RelationshipStatus? relationship,
  }) => UserProfileLocalModel(
    name: name ?? this.name,
    birthDate: birthDate ?? this.birthDate,
    birthHour: birthHour,
    birthMinute: birthMinute,
    birthPlace: birthPlace,
    latitude: latitude,
    longitude: longitude,
    timezone: timezone,
    interests: interests ?? this.interests,
    relationship: relationship ?? this.relationship,
  );

  @override
  Map<String, dynamic> toJson() => {
    'name': name,
    'birth_date': birthDate.toIso8601String().substring(0, 10),
    'birth_hour': birthHour,
    'birth_minute': birthMinute,
    'birth_place': birthPlace,
    'latitude': latitude,
    'longitude': longitude,
    'timezone': timezone,
    'interests': interests.map((e) => e.name).toList(),
    'relationship': relationship?.name,
  };

  @override
  List<Object?> get props => [
    name,
    birthDate,
    birthHour,
    birthMinute,
    birthPlace,
    latitude,
    longitude,
    timezone,
    interests,
    relationship,
  ];
}
