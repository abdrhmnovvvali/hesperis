import 'package:hesperis/presentation/pages/tarot/widgets/tarot_card_art.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every card motif and the moon emblem parse as SVG', () async {
    final deck = await tarotRepo.deck('en');
    final docs = {
      for (final c in deck) ...{
        c.id: TarotCardArt.svg(c),
        '${c.id}_muted': TarotCardArt.svg(c, muted: true),
      },
      'moon': TarotCardArt.moonEmblem(),
      'moon_plain': TarotCardArt.moonEmblem(rings: false),
    };
    for (final entry in docs.entries) {
      final info = await vg.loadPicture(SvgStringLoader(entry.value), null);
      expect(info.size.width, greaterThan(0), reason: entry.key);
      info.picture.dispose();
    }
  });
}
