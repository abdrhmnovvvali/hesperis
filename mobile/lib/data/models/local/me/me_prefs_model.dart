import '../../../../core/base/model/base_model.dart';

/// Me-section preferences: reminders, moon events, journal lock.
/// Stored in the `meBox`. The notification fields are mirrored to the
/// server (`PATCH /me/notifications`), which sends the pushes.
class MePrefsModel extends BaseModel {
  const MePrefsModel({
    this.morningOn = true,
    this.morningHour = 8,
    this.morningMinute = 30,
    this.eveningOn = true,
    this.eveningHour = 21,
    this.eveningMinute = 30,
    this.moonEvents = true,
    this.retrograde = false,
    this.journalLock = false,
  });

  /// Keys added later default to the old behaviour, so prefs saved by an
  /// earlier version still load.
  factory MePrefsModel.fromJson(dynamic json) => MePrefsModel(
    morningOn: json['morning_on'] as bool? ?? true,
    morningHour: json['morning_hour'] as int? ?? 8,
    morningMinute: json['morning_minute'] as int? ?? 30,
    eveningOn: json['evening_on'] as bool? ?? true,
    eveningHour: json['evening_hour'] as int? ?? 21,
    eveningMinute: json['evening_minute'] as int? ?? 30,
    moonEvents: json['moon_events'] as bool? ?? true,
    retrograde: json['retrograde'] as bool? ?? false,
    journalLock: json['journal_lock'] as bool? ?? false,
  );

  /// Morning message (horoscope + card of the day).
  final bool morningOn;
  final int morningHour;
  final int morningMinute;

  /// Evening close (gratitude + question).
  final bool eveningOn;
  final int eveningHour;
  final int eveningMinute;

  /// New / Full Moon reminders.
  final bool moonEvents;

  /// Retrograde station alerts (Mercury, Venus, Mars).
  final bool retrograde;

  /// Face ID / biometric lock for the journal (enforcement is a TODO).
  final bool journalLock;

  static String hhmm(int h, int m) =>
      '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';

  String get morningLabel => hhmm(morningHour, morningMinute);
  String get eveningLabel => hhmm(eveningHour, eveningMinute);

  MePrefsModel copyWith({
    bool? morningOn,
    int? morningHour,
    int? morningMinute,
    bool? eveningOn,
    int? eveningHour,
    int? eveningMinute,
    bool? moonEvents,
    bool? retrograde,
    bool? journalLock,
  }) => MePrefsModel(
    morningOn: morningOn ?? this.morningOn,
    morningHour: morningHour ?? this.morningHour,
    morningMinute: morningMinute ?? this.morningMinute,
    eveningOn: eveningOn ?? this.eveningOn,
    eveningHour: eveningHour ?? this.eveningHour,
    eveningMinute: eveningMinute ?? this.eveningMinute,
    moonEvents: moonEvents ?? this.moonEvents,
    retrograde: retrograde ?? this.retrograde,
    journalLock: journalLock ?? this.journalLock,
  );

  @override
  Map<String, dynamic> toJson() => {
    'morning_on': morningOn,
    'morning_hour': morningHour,
    'morning_minute': morningMinute,
    'evening_on': eveningOn,
    'evening_hour': eveningHour,
    'evening_minute': eveningMinute,
    'moon_events': moonEvents,
    'retrograde': retrograde,
    'journal_lock': journalLock,
  };

  @override
  List<Object?> get props => [
    morningOn,
    morningHour,
    morningMinute,
    eveningOn,
    eveningHour,
    eveningMinute,
    moonEvents,
    retrograde,
    journalLock,
  ];
}
