import 'package:equatable/equatable.dart';

import '../../../core/astro/cosmos/compatibility.dart';
import '../../../core/astro/numerology.dart';
import '../../../core/astro/zodiac.dart';
import 'insight_model.dart';

/// What to ask the AI about: the kind-specific fields of `POST /insights`.
sealed class InsightRequest extends Equatable {
  const InsightRequest();

  InsightKind get kind;

  /// Kind-specific body fields (without `kind` and `language`).
  Map<String, Object> get fields;

  @override
  List<Object?> get props => [kind, fields];
}

/// Dream interpretation. The server never stores the dream, so its text is
/// sent again with every result request.
final class DreamInsightRequest extends InsightRequest {
  const DreamInsightRequest(this.text);

  static const minLength = 10;
  static const maxLength = 3000;

  final String text;

  /// Trimmed and cut to what the server accepts.
  String get cleanText {
    final t = text.trim();
    return t.length > maxLength ? t.substring(0, maxLength) : t;
  }

  /// Long enough to interpret.
  static bool accepts(String text) => text.trim().length >= minLength;

  @override
  InsightKind get kind => InsightKind.dream;

  @override
  Map<String, Object> get fields => {'text': cleanText};
}

/// Reading of the natal chart stored on the server (birth profile).
final class NatalInsightRequest extends InsightRequest {
  const NatalInsightRequest();

  @override
  InsightKind get kind => InsightKind.natal;

  @override
  Map<String, Object> get fields => const {};
}

final class CompatibilityInsightRequest extends InsightRequest {
  const CompatibilityInsightRequest({
    required this.sign,
    required this.partnerSign,
    required this.mode,
  });

  final ZodiacSign sign;
  final ZodiacSign partnerSign;
  final CompatibilityMode mode;

  @override
  InsightKind get kind => InsightKind.compatibility;

  @override
  Map<String, Object> get fields => {
    'sign': sign.name,
    'partnerSign': partnerSign.name,
    'mode': mode.name,
  };
}

final class NumerologyInsightRequest extends InsightRequest {
  const NumerologyInsightRequest({
    required this.lifePath,
    required this.birthday,
    required this.personalYear,
  });

  /// The user's numbers on [now]'s year. Life path keeps its master number
  /// (11 / 22 / 33) when there is one.
  factory NumerologyInsightRequest.fromBirth(DateTime birth, DateTime now) {
    final lp = Numerology.lifePath(birth);
    return NumerologyInsightRequest(
      lifePath: lp.master ?? lp.number,
      birthday: Numerology.birthdayNumber(birth),
      personalYear: Numerology.personalYear(birth, now.year),
    );
  }

  final int lifePath;
  final int birthday;
  final int personalYear;

  @override
  InsightKind get kind => InsightKind.numerology;

  @override
  Map<String, Object> get fields => {
    'lifePath': lifePath,
    'birthday': birthday,
    'personalYear': personalYear,
  };
}
