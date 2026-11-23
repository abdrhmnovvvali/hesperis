import 'package:hesperis/core/astro/numerology.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final birth = DateTime(1997, 11, 14);

  test('life path of 14.11.1997 is 33 → 6 (master 33)', () {
    final lp = Numerology.lifePath(birth);
    expect(lp.total, 33);
    expect(lp.number, 6);
    expect(lp.master, 33);
    expect(LifePath.breakdown(birth), '1+4+1+1+1+9+9+7 = 33 → 6');
  });

  test('birthday, personal year and day', () {
    expect(Numerology.birthdayNumber(birth), 5);
    expect(Numerology.personalYear(birth, 2026), 8);
    expect(
      Numerology.personalDay(birth, DateTime(2026, 11, 21)),
      inInclusiveRange(1, 9),
    );
  });

  test('reduce keeps master numbers only when asked', () {
    expect(Numerology.reduce(29), 2);
    expect(Numerology.reduce(29, keepMaster: true), 11);
  });
}
