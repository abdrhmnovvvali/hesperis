import 'package:flutter/widgets.dart';

import '../astro/zodiac.dart';
import 'context_extensions.dart';

extension ZodiacL10n on ZodiacSign {
  String label(BuildContext context) => context.tr('sign_$name');
  String trait(BuildContext context) => context.tr('trait_$name');
}

extension ElementL10n on ZodiacElement {
  String label(BuildContext context) => context.tr('element_$name');
}
