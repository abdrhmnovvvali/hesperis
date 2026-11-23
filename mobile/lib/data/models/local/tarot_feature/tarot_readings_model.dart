import '../../../../core/base/model/base_model.dart';

/// Free extra spreads for one day. Key: `yyyy-MM-dd`.
class TarotReadingsModel extends BaseModel {
  const TarotReadingsModel({required this.date, this.used = 0, this.bonus = 0});

  factory TarotReadingsModel.fromJson(dynamic json) => TarotReadingsModel(
    date: json['date'] as String,
    used: json['used'] as int? ?? 0,
    bonus: json['bonus'] as int? ?? 0,
  );

  /// One free spread per day; rewarded videos may add [bonus].
  static const dailyFree = 1;

  /// Max bonus readings a day (shown as the second dot).
  static const maxBonus = 1;

  final String date;
  final int used;
  final int bonus;

  int get allowance => dailyFree + bonus;
  int get left => (allowance - used).clamp(0, allowance);
  bool get canRead => left > 0;
  bool get canEarnBonus => bonus < maxBonus;

  TarotReadingsModel copyWith({int? used, int? bonus}) => TarotReadingsModel(
    date: date,
    used: used ?? this.used,
    bonus: bonus ?? this.bonus,
  );

  @override
  Map<String, dynamic> toJson() => {'date': date, 'used': used, 'bonus': bonus};

  @override
  List<Object?> get props => [date, used, bonus];
}
