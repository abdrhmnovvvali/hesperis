import '../../../core/astro/numerology.dart';
import '../../contracts/cosmos/cosmos_contract.dart';
import '../../data_sources/local/cosmos/numerology_content_data_source.dart';
import '../../models/cosmos/numerology_reading.dart';

/// Numerology and angel numbers (on-device content).
class CosmosRepository implements CosmosContract {
  CosmosRepository(this._content);

  final NumerologyContentDataSource _content;

  @override
  Future<NumerologyReading> numerology(
    DateTime birthDate,
    DateTime today,
    String languageCode,
  ) async {
    final lp = Numerology.lifePath(birthDate);
    NumberMeaning meaning(int n) =>
        NumberMeaning(n, _content.keyword(n, languageCode));
    return NumerologyReading(
      lifePath: lp,
      breakdown: LifePath.breakdown(birthDate),
      title: _content.lifePathTitle(lp.number, languageCode),
      strengths: _content.strengths(lp.number, languageCode),
      year: today.year,
      personalYear: meaning(Numerology.personalYear(birthDate, today.year)),
      birthday: meaning(Numerology.birthdayNumber(birthDate)),
      personalDay: meaning(Numerology.personalDay(birthDate, today)),
    );
  }

  @override
  (String, String) angelNumber(int number, String languageCode) =>
      _content.angel(number, languageCode);
}
