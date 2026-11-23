import 'package:equatable/equatable.dart';

import '../../../core/base/cubit/base_cubit.dart';
import '../../../data/contracts/progress/progress_contract.dart';
import '../../../data/contracts/tarot/tarot_contract.dart';
import '../../../data/contracts/tarot_feature/tarot_feature_contract.dart';
import '../../../data/models/content/tarot_card_model.dart';
import '../../../data/models/local/tarot_feature/tarot_readings_model.dart';
import '../tarot_access.dart';

class TarotHomeData extends Equatable {
  const TarotHomeData({required this.readings, this.daily});

  /// Today's card once it has been revealed; null while still face down.
  final DrawnCard? daily;
  final TarotReadingsModel readings;

  @override
  List<Object?> get props => [daily, readings];
}

/// Tarot tab root: today's card state + free reading quota.
class TarotHomeCubit extends BaseCubit<TarotHomeData> {
  TarotHomeCubit(
    this._tarot,
    this._progress,
    this._feature, {
    this._language = settingsLanguage,
    this._clock = systemClock,
  });

  final TarotContract _tarot;
  final ProgressContract _progress;
  final TarotFeatureContract _feature;
  final LanguageReader _language;
  final Clock _clock;

  Future<void> load() => run(
    () async {
      final today = _clock();
      final progress = _progress.forDay(today);
      DrawnCard? daily;
      if (progress.cardId case final id?) {
        final card = await _tarot.byId(id, _language());
        if (card != null) {
          daily = DrawnCard(card, reversed: progress.cardReversed);
        }
      }
      return TarotHomeData(
        daily: daily,
        readings: await _feature.readings(today),
      );
    },
    requiresNetwork: false,
    showLoading: data == null,
  );
}
