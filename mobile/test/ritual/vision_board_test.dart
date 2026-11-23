import 'dart:io';

import 'package:hesperis/data/data_sources/local/ritual/affirmation_content.dart';
import 'package:hesperis/data/data_sources/local/ritual/affirmation_favorites_data_source.dart';
import 'package:hesperis/data/data_sources/local/ritual/vision_board_local_data_source.dart';
import 'package:hesperis/data/models/local/ritual/vision_board_model.dart';
import 'package:hesperis/data/repositories/ritual/affirmation_repository.dart';
import 'package:hesperis/data/repositories/ritual/vision_board_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';

void main() {
  late Directory dir;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('ritual_vision');
    Hive.init(dir.path);
  });

  tearDown(() async {
    await Hive.close();
    await dir.delete(recursive: true);
  });

  VisionItemModel item(
    String id,
    VisionItemType type, {
    List<String> goals = const [],
  }) => VisionItemModel(
    id: id,
    type: type,
    category: VisionCategory.travel,
    createdAt: DateTime(2026, 11, 21),
    text: 'Kyoto',
    goals: [for (final g in goals) VisionGoal(text: g)],
    palette: 2,
  );

  test('vision board add / toggle / rename / remove persist', () async {
    VisionBoardRepository repo() =>
        VisionBoardRepository(VisionBoardLocalDataSource(boxName: 'vb_test'));

    expect((await repo().load()).items, isEmpty);
    await repo().add(item('a', VisionItemType.mood));
    await repo().add(item('b', VisionItemType.goals, goals: ['C1', 'Books']));
    await repo().add(item('c', VisionItemType.quote));
    await repo().toggleGoal('b', 1);
    await repo().rename('  My 2027  ');

    var board = await repo().load();
    expect(board.title, 'My 2027');
    expect(board.items.map((e) => e.id), ['a', 'b', 'c']);
    expect(board.items[0].palette, 2);
    expect(board.items[1].goals.map((g) => g.done), [false, true]);

    await repo().toggleGoal('b', 1);
    await repo().toggleGoal('b', 9); // out of range: ignored
    await repo().remove('a');
    await repo().rename('');
    board = await repo().load();
    expect(board.title, isNull);
    expect(board.items.map((e) => e.id), ['b', 'c']);
    expect(board.items.first.goals.map((g) => g.done), [false, false]);
  });

  test('affirmation favorites toggle and persist', () async {
    AffirmationRepository repo() => AffirmationRepository(
      AffirmationFavoritesDataSource(boxName: 'fav_test'),
    );
    expect(await repo().toggleFavorite('love_1'), {'love_1'});
    expect(await repo().toggleFavorite('success_0'), {'love_1', 'success_0'});
    expect(await repo().toggleFavorite('love_1'), {'success_0'});
    expect(await repo().favorites(), {'success_0'});
  });

  test('affirmation content: every category, az + en, ru falls back', () {
    for (final c in AffirmationCategory.values) {
      final az = AffirmationContent.forCategory(c, 'az');
      final en = AffirmationContent.forCategory(c, 'en');
      final ru = AffirmationContent.forCategory(c, 'ru');
      expect(az, isNotEmpty);
      expect(az.length, en.length);
      expect(az.map((a) => a.id), en.map((a) => a.id));
      expect(ru.map((a) => a.text), en.map((a) => a.text));
    }
  });
}
