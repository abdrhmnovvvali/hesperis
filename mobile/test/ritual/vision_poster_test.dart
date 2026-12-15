import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hesperis/core/astro/zodiac.dart';
import 'package:hesperis/core/helpers/app_localizations.dart';
import 'package:hesperis/data/models/local/ritual/vision_board_model.dart';
import 'package:hesperis/data/models/local/ritual/vision_poster_info.dart';
import 'package:hesperis/presentation/pages/ritual/vision_board/vision_collage.dart';
import 'package:hesperis/presentation/pages/ritual/vision_board/vision_poster.dart';
import 'package:hesperis/presentation/pages/ritual/vision_board/vision_poster_parts.dart';
import 'package:hesperis/presentation/pages/ritual/vision_board/vision_templates.dart';

/// Every template must lay out without overflow in both export formats,
/// with a full board and with an empty one.
void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  setUp(rootBundle.clear);

  final now = DateTime(2026, 12, 15);
  VisionItemModel tile(String id, VisionCategory c, String text) =>
      VisionItemModel(
        id: id,
        type: VisionItemType.mood,
        category: c,
        createdAt: now,
        text: text,
      );

  final full = VisionBoardModel(
    title: 'Mənim 2027 lövhəm',
    items: [
      for (final c in VisionCategory.values)
        tile(c.name, c, 'Dəniz evi ${c.name}'),
      for (var i = 0; i < 26; i++)
        tile('extra$i', VisionCategory.values[i % 4], 'Arzu $i'),
      VisionItemModel(
        id: 'q',
        type: VisionItemType.quote,
        category: VisionCategory.love,
        createdAt: now,
        text: 'Sakit həyat, dolu ürək və hər gün bir az daha cəsarət.',
      ),
      VisionItemModel(
        id: 'g',
        type: VisionItemType.goals,
        category: VisionCategory.career,
        createdAt: now,
        goals: const [
          VisionGoal(text: 'İngiliscə C1 səviyyəsinə çatmaq və sertifikat'),
          VisionGoal(text: 'Sürücülük vəsiqəsi'),
          VisionGoal(text: 'Kitab yazmaq'),
          VisionGoal(text: 'Marafon'),
          VisionGoal(text: 'Beşinci'),
        ],
      ),
    ],
  );
  final info = VisionPosterInfo(
    name: 'Leyla',
    sun: ZodiacSign.scorpio,
    moon: ZodiacSign.cancer,
    rising: ZodiacSign.libra,
    nextNewMoon: DateTime(2027, 1, 7),
  );

  for (final board in [full, const VisionBoardModel()]) {
    for (final template in VisionTemplate.values) {
      for (final (format, size) in [
        (VisionPosterFormat.story, const Size(360, 640)),
        (VisionPosterFormat.wallpaper, const Size(430, 932)),
        (VisionPosterFormat.wallpaper, const Size(375, 667)),
      ]) {
        testWidgets('${template.name} ${format.name} ${size.width.toInt()} '
            '${board.items.isEmpty ? 'empty' : 'full'}', (tester) async {
          final original = FlutterError.onError;
          FlutterError.onError = (d) {
            if ('${d.exception}'.contains('GoogleFonts') ||
                '${d.exception}'.contains('font')) {
              return;
            }
            original?.call(d);
          };
          addTearDown(() => FlutterError.onError = original);
          await tester.pumpWidget(
            MaterialApp(
              locale: const Locale('az'),
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              home: Center(
                child: SizedBox.fromSize(
                  size: size,
                  child: VisionPoster(
                    template: template,
                    format: format,
                    data: VisionPosterData(
                      board: board,
                      title: board.title ?? '2027 lövhəm',
                      info: info,
                      photoFile: (n) => File('/nonexistent/$n'),
                      year: 2027,
                    ),
                  ),
                ),
              ),
            ),
          );
          for (var i = 0; i < 20 && find.byType(Text).evaluate().isEmpty; i++) {
            await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 50)),
            );
            await tester.pump(const Duration(milliseconds: 50));
          }
          await tester.pump();
          expect(tester.takeException(), isNull);
          expect(find.text('H E S P E R I S'), findsOneWidget);
        });
      }
    }
  }

  test('collage tiles cover the canvas with no gaps or overlaps', () {
    const canvas = Rect.fromLTWH(0, 0, 360, 760);
    for (final n in [1, 2, 3, 7, 12, 30]) {
      final rects = collageRects(canvas, n);
      expect(rects, hasLength(n));
      final area = rects.fold(0.0, (a, r) => a + r.width * r.height);
      expect(area, closeTo(canvas.width * canvas.height, 0.01));
      for (final r in rects) {
        expect(r.shortestSide / r.longestSide, greaterThan(0.25), reason: '$n');
      }
    }
  });

  test('natal houses follow the categories', () {
    expect(NatalPoster.houseOf[VisionCategory.love], 7);
    expect(NatalPoster.houseOf[VisionCategory.career], 10);
    expect(NatalPoster.angleOf(1), 195);
    expect(romanNumeral(9), 'IX');
    expect(romanNumeral(21), 'XXI');
  });
}
