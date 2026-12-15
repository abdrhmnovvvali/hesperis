import '../../../../core/astro/zodiac.dart';

/// Personal details the vision board templates print: the ticket's gate
/// and seat, the natal wheel's houses, the newspaper's byline.
class VisionPosterInfo {
  const VisionPosterInfo({
    required this.nextNewMoon,
    this.name,
    this.sun,
    this.moon,
    this.rising,
  });

  final String? name;
  final ZodiacSign? sun;
  final ZodiacSign? moon;

  /// Known only when birth time and place are, and the server chart was
  /// fetched before.
  final ZodiacSign? rising;

  /// Local date of the next New Moon (the ticket's departure).
  final DateTime nextNewMoon;

  /// First house of the whole-sign wheel: the rising sign, else the Sun.
  ZodiacSign? get firstHouse => rising ?? sun;
}
