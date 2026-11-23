/// Pythagorean numerology on birth dates. Pure Dart, on device.
class Numerology {
  const Numerology._();

  static const masterNumbers = {11, 22, 33};

  static int _digitSum(int n) =>
      n.abs().toString().split('').fold(0, (a, c) => a + int.parse(c));

  /// Reduces to 1–9 (or a master number when [keepMaster]).
  static int reduce(int n, {bool keepMaster = false}) {
    var v = n.abs();
    while (v > 9 && !(keepMaster && masterNumbers.contains(v))) {
      v = _digitSum(v);
    }
    return v;
  }

  static int _dateDigits(DateTime d) =>
      _digitSum(d.day) + _digitSum(d.month) + _digitSum(d.year);

  /// Life path: all birth-date digits summed, then reduced.
  static LifePath lifePath(DateTime birth) {
    final total = _dateDigits(birth);
    return LifePath(
      total: total,
      number: reduce(total),
      master: masterNumbers.contains(reduce(total, keepMaster: true))
          ? reduce(total, keepMaster: true)
          : null,
    );
  }

  static int birthdayNumber(DateTime birth) => reduce(birth.day);

  static int personalYear(DateTime birth, int year) =>
      reduce(_digitSum(birth.day) + _digitSum(birth.month) + _digitSum(year));

  static int personalMonth(DateTime birth, DateTime date) =>
      reduce(personalYear(birth, date.year) + date.month);

  static int personalDay(DateTime birth, DateTime date) =>
      reduce(personalMonth(birth, date) + date.day);
}

class LifePath {
  const LifePath({required this.total, required this.number, this.master});

  /// Sum of all digits before reduction (e.g. 33).
  final int total;

  /// Reduced 1–9 number (e.g. 6).
  final int number;

  /// 11 / 22 / 33 when the date carries a master number.
  final int? master;

  /// "1+4+1+1+1+9+9+7 = 33 → 6" style breakdown for [birth].
  static String breakdown(DateTime birth) {
    final digits = '${birth.day}${birth.month}${birth.year}'.split('');
    final lp = Numerology.lifePath(birth);
    final steps = <int>[lp.total];
    while (steps.last > 9) {
      steps.add(
        steps.last.toString().split('').fold(0, (a, c) => a + int.parse(c)),
      );
    }
    return '${digits.join('+')} = ${steps.join(' → ')}';
  }
}
