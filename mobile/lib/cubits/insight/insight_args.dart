import 'package:equatable/equatable.dart';

import '../../data/models/insight/insight_model.dart';
import '../../data/models/insight/insight_request.dart';

/// What the `/insight` route needs (passed via `extra`).
class InsightArgs extends Equatable {
  const InsightArgs({required this.request, this.cached, this.onResult});

  final InsightRequest request;

  /// An interpretation saved earlier (dream journal): shown as is, offline,
  /// without asking the server again.
  final InsightResultModel? cached;

  /// Called once the text has arrived (the journal keeps dream readings).
  final void Function(InsightResultModel result)? onResult;

  /// The dream text to resend with every result request (dreams only).
  String? get dreamText => switch (request) {
    final DreamInsightRequest dream => dream.cleanText,
    _ => null,
  };

  @override
  List<Object?> get props => [request, cached];
}
