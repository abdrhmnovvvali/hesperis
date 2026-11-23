import 'package:dio/dio.dart';

import '../../../core/base/cubit/base_cubit.dart';
import '../../../core/network/global_failure.dart';
import '../../../data/contracts/tarot_reading/tarot_reading_contract.dart';
import '../../../data/models/tarot_reading/tarot_reading_model.dart';
import '../spread/spread_models.dart';
import '../tarot_access.dart';

/// The server copy of the spread on the result screen: created when the
/// screen opens, it carries the deep reading's unlock state.
class TarotReadingCubit extends BaseCubit<TarotReadingModel> {
  TarotReadingCubit(
    this._readings,
    this.reading, {
    this._language = settingsLanguage,
  });

  final TarotReadingContract _readings;
  final SpreadReading reading;
  final LanguageReader _language;

  /// Kept across failures so a retry never creates a second reading.
  TarotReadingModel? _created;

  static GlobalFailure? _failureOf(Object error) => switch (error) {
    TarotReadingUnavailable() ||
    DioException(type: DioExceptionType.connectionError) ||
    DioException(
      type: DioExceptionType.connectionTimeout,
    ) => const GlobalFailure.network(),
    _ => null,
  };

  /// Creates the reading on the server (or re-reads it once created).
  Future<void> load() {
    final created = _created;
    return run(
      created == null
          ? () => _readings.create(reading, _language())
          : () => _readings.get(created.id),
      onSuccess: (r) async => _created = r,
      failureOf: _failureOf,
    );
  }

  /// A newer copy, e.g. after the unlock sheet counted videos.
  void replace(TarotReadingModel updated) {
    _created = updated;
    if (!isClosed) emit(Success(updated));
  }
}
