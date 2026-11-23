import '../../../../data/models/content/horoscope_model.dart';
import '../../../../router/app_router.dart';

/// Locations inside the Cosmos branch that carry query parameters.
class CosmosLinks {
  const CosmosLinks._();

  static const periodParam = 'period';
  static const sectionParam = 'section';
  static const angelsSection = 'angels';

  /// `/cosmos/horoscope?period=week`.
  static String horoscope(HoroscopePeriod period) =>
      '${AppRoutes.cosmosHoroscope}?$periodParam=${period.name}';

  /// Numerology scrolled to the angel-number picker.
  static const angelNumbers =
      '${AppRoutes.cosmosNumerology}?$sectionParam=$angelsSection';

  static HoroscopePeriod parsePeriod(String? value) =>
      HoroscopePeriod.values.asNameMap()[value] ?? HoroscopePeriod.day;
}
