import '../../local/user_profile_local_model.dart';

/// `GET /me` response; [profile] is already mapped to the local model.
class MeResponse {
  const MeResponse({required this.id, required this.premium, this.profile});

  factory MeResponse.fromJson(Map<String, dynamic> json) => MeResponse(
    id: json['id'] as String,
    premium: json['premium'] as bool? ?? false,
    profile: switch (json['profile']) {
      final Map<String, dynamic> p => profileFromServer(p),
      _ => null,
    },
  );

  final String id;
  final bool premium;
  final UserProfileLocalModel? profile;

  /// Server profile → [UserProfileLocalModel]. Tolerant: an unknown interest
  /// or relationship (added on the server later) is skipped, a malformed
  /// birth time is treated as unknown.
  static UserProfileLocalModel profileFromServer(Map<String, dynamic> p) {
    final (hour, minute) = _parseTime(p['birthTime'] as String?);
    final birth = DateTime.parse(p['birthDate'] as String);
    return UserProfileLocalModel(
      name: p['name'] as String,
      birthDate: DateTime(birth.year, birth.month, birth.day),
      birthHour: hour,
      birthMinute: minute,
      birthPlace: p['birthPlace'] as String?,
      latitude: (p['latitude'] as num?)?.toDouble(),
      longitude: (p['longitude'] as num?)?.toDouble(),
      timezone: p['timezone'] as String?,
      interests: {
        for (final name in (p['interests'] as List?) ?? const [])
          ?_byName(Interest.values, name),
      },
      relationship: _byName(RelationshipStatus.values, p['relationship']),
    );
  }

  static (int?, int?) _parseTime(String? value) {
    final parts = value?.split(':');
    if (parts == null || parts.length < 2) return (null, null);
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null || h < 0 || h > 23 || m < 0 || m > 59) {
      return (null, null);
    }
    return (h, m);
  }

  static T? _byName<T extends Enum>(List<T> values, Object? name) {
    for (final v in values) {
      if (v.name == name) return v;
    }
    return null;
  }
}
