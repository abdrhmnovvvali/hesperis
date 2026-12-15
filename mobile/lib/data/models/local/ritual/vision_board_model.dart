import '../../../../core/base/model/base_model.dart';

enum VisionCategory { love, career, money, travel }

enum VisionItemType {
  quote,
  goals,

  /// Photo (or colour tile when no photo was picked) with a caption.
  mood,
}

class VisionGoal extends BaseModel {
  const VisionGoal({required this.text, this.done = false});

  factory VisionGoal.fromJson(dynamic json) => VisionGoal(
    text: json['text'] as String,
    done: json['done'] as bool? ?? false,
  );

  final String text;
  final bool done;

  VisionGoal toggled() => VisionGoal(text: text, done: !done);

  @override
  Map<String, dynamic> toJson() => {'text': text, 'done': done};

  @override
  List<Object?> get props => [text, done];
}

class VisionItemModel extends BaseModel {
  const VisionItemModel({
    required this.id,
    required this.type,
    required this.category,
    required this.createdAt,
    this.text = '',
    this.goals = const [],
    this.palette = 0,
    this.photo,
  });

  factory VisionItemModel.fromJson(dynamic json) => VisionItemModel(
    id: json['id'] as String,
    type: VisionItemType.values.byName(json['type'] as String),
    category: VisionCategory.values.byName(json['category'] as String),
    createdAt: DateTime.parse(json['created_at'] as String),
    text: json['text'] as String? ?? '',
    goals: ((json['goals'] as List?) ?? []).map(VisionGoal.fromJson).toList(),
    palette: json['palette'] as int? ?? 0,
    photo: json['photo'] as String?,
  );

  final String id;
  final VisionItemType type;
  final VisionCategory category;
  final DateTime createdAt;

  /// Quote text or mood-tile caption.
  final String text;
  final List<VisionGoal> goals;

  /// Index into the mood gradients.
  final int palette;

  /// File name of the photo in the app's private vision folder; it never
  /// leaves the device. Null → colour tile.
  final String? photo;

  VisionItemModel copyWith({List<VisionGoal>? goals}) => VisionItemModel(
    id: id,
    type: type,
    category: category,
    createdAt: createdAt,
    text: text,
    goals: goals ?? this.goals,
    palette: palette,
    photo: photo,
  );

  @override
  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type.name,
    'category': category.name,
    'created_at': createdAt.toIso8601String(),
    'text': text,
    'goals': goals.map((g) => g.toJson()).toList(),
    'palette': palette,
    if (photo != null) 'photo': photo,
  };

  @override
  List<Object?> get props => [
    id,
    type,
    category,
    createdAt,
    text,
    goals,
    palette,
    photo,
  ];
}

/// The user's single vision board.
class VisionBoardModel extends BaseModel {
  const VisionBoardModel({this.title, this.items = const []});

  factory VisionBoardModel.fromJson(dynamic json) => VisionBoardModel(
    title: json['title'] as String?,
    items: ((json['items'] as List?) ?? [])
        .map(VisionItemModel.fromJson)
        .toList(),
  );

  /// Null → localized default ("2027 lövhəm").
  final String? title;
  final List<VisionItemModel> items;

  VisionBoardModel copyWith({String? title, List<VisionItemModel>? items}) =>
      VisionBoardModel(title: title ?? this.title, items: items ?? this.items);

  @override
  Map<String, dynamic> toJson() => {
    'title': title,
    'items': items.map((e) => e.toJson()).toList(),
  };

  @override
  List<Object?> get props => [title, items];
}
