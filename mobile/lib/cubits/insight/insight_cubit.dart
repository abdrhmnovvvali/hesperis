import 'package:dio/dio.dart';

import '../../core/base/cubit/base_cubit.dart';
import '../../core/constants/locale_keys.dart';
import '../../core/network/global_failure.dart';
import '../../data/contracts/insight/insight_contract.dart';
import '../../data/models/insight/insight_model.dart';
import '../tarot/tarot_access.dart';
import 'insight_args.dart';

/// The server copy of one insight: created when the insight screen opens,
/// it carries the unlock state.
class InsightCubit extends BaseCubit<InsightModel> {
  InsightCubit(this._insights, this.args, {this._language = settingsLanguage});

  final InsightContract _insights;
  final InsightArgs args;
  final LanguageReader _language;

  /// Kept across failures so a retry never creates a second insight.
  InsightModel? _created;

  static GlobalFailure? failureOf(Object error) => switch (error) {
    InsightNoBirthProfile() => const GlobalFailure(
      messageKey: LocaleKeys.insightsErrNoProfile,
    ),
    InsightUnavailable() ||
    DioException(type: DioExceptionType.connectionError) ||
    DioException(
      type: DioExceptionType.connectionTimeout,
    ) => const GlobalFailure.network(),
    _ => null,
  };

  /// Creates the insight on the server (or re-reads it once created, e.g.
  /// after the paywall).
  Future<void> load() {
    final created = _created;
    return run(
      created == null
          ? () => _insights.create(args.request, _language())
          : () => _insights.get(created.id),
      onSuccess: (i) async => _created = i,
      failureOf: failureOf,
    );
  }

  /// A newer copy, e.g. after the unlock sheet counted videos.
  void replace(InsightModel updated) {
    _created = updated;
    if (!isClosed) emit(Success(updated));
  }
}
