import '../../models/cosmos/numerology_reading.dart';

/// Cosmos-tab data that is not shared with other features. The natal
/// chart lives in `AstroContract` (shared with onboarding and Me).
abstract interface class CosmosContract {
  Future<NumerologyReading> numerology(
    DateTime birthDate,
    DateTime today,
    String languageCode,
  );

  /// (title, meaning) of an angel number such as 444.
  (String, String) angelNumber(int number, String languageCode);
}
