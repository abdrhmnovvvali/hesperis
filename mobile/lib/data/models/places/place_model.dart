import '../../../core/base/model/base_model.dart';

/// A city from `GET /places/search`.
class PlaceModel extends BaseModel {
  const PlaceModel({
    required this.id,
    required this.name,
    required this.countryCode,
    required this.country,
    required this.latitude,
    required this.longitude,
    required this.timezone,
    this.region,
  });

  factory PlaceModel.fromJson(dynamic json) => PlaceModel(
    id: (json['id'] as num).toInt(),
    name: json['name'] as String,
    region: json['region'] as String?,
    countryCode: json['countryCode'] as String,
    country: json['country'] as String,
    latitude: (json['latitude'] as num).toDouble(),
    longitude: (json['longitude'] as num).toDouble(),
    timezone: json['timezone'] as String,
  );

  final int id;

  /// Spelling closest to what the user typed ("Bakı").
  final String name;
  final String? region;
  final String countryCode;

  /// Localized by the request language.
  final String country;
  final double latitude;
  final double longitude;

  /// IANA zone, e.g. "Asia/Baku".
  final String timezone;

  /// "Bakı, Azərbaycan" style subtitle (region omitted when it repeats the
  /// name or is missing).
  String get subtitle => [
    if (region != null && region!.isNotEmpty && region != name) region!,
    country,
  ].join(', ');

  @override
  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'region': region,
    'countryCode': countryCode,
    'country': country,
    'latitude': latitude,
    'longitude': longitude,
    'timezone': timezone,
  };

  @override
  List<Object?> get props => [id, name, region, country, latitude, longitude];
}
