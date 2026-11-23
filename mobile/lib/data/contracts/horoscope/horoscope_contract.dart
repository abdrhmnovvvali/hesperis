import '../../../core/astro/zodiac.dart';
import '../../models/content/horoscope_model.dart';

abstract interface class HoroscopeContract {
  Future<HoroscopeModel> horoscope(
    ZodiacSign sign,
    HoroscopePeriod period,
    DateTime date,
    String languageCode,
  );
}

/// No server session (offline / server down): nothing to show.
class HoroscopeUnavailable implements Exception {
  const HoroscopeUnavailable();
}
