import '../../../../core/base/model/base_model.dart';

/// Unsaved shadow work answer kept for "Sonra davam et".
class ShadowDraftModel extends BaseModel {
  const ShadowDraftModel({
    required this.topicId,
    required this.promptIndex,
    required this.text,
  });

  factory ShadowDraftModel.fromJson(dynamic json) => ShadowDraftModel(
    topicId: json['topic_id'] as String,
    promptIndex: json['prompt_index'] as int,
    text: json['text'] as String,
  );

  final String topicId;
  final int promptIndex;
  final String text;

  @override
  Map<String, dynamic> toJson() => {
    'topic_id': topicId,
    'prompt_index': promptIndex,
    'text': text,
  };

  @override
  List<Object?> get props => [topicId, promptIndex, text];
}
