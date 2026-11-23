import '../../../../core/base/model/base_model.dart';

/// Manifestation writing methods.
enum ManifestMethod {
  /// Morning 3, day 6, evening 9 — every day for [days] days.
  m369('369', [3, 6, 9], 21),

  /// 55 times a day for 5 days.
  m555('555', [55], 5);

  const ManifestMethod(this.id, this.sessions, this.days);

  final String id;

  /// Writings required per session, in order.
  final List<int> sessions;

  /// Length of a run in days.
  final int days;

  int get perDay => sessions.fold(0, (a, b) => a + b);

  static ManifestMethod fromId(String? id) =>
      id == m555.id ? m555 : ManifestMethod.m369;
}

/// Result of recording one writing.
class ManifestWriteResult {
  const ManifestWriteResult(this.state, {this.completedSession});

  final ManifestStateModel state;

  /// Index of the session this writing completed, if any.
  final int? completedSession;
}

/// One manifestation run (369 or 555). Stored in `manifestBox` under the
/// method id.
class ManifestStateModel extends BaseModel {
  const ManifestStateModel({
    required this.method,
    required this.intention,
    required this.startedOn,
    this.counts = const {},
    this.recentDay,
    this.recentLines = const [],
  });

  factory ManifestStateModel.start(
    ManifestMethod method,
    String intention,
    DateTime today,
  ) => ManifestStateModel(
    method: method,
    intention: intention.trim(),
    startedOn: dayKey(today),
  );

  factory ManifestStateModel.fromJson(dynamic json) => ManifestStateModel(
    method: ManifestMethod.fromId(json['method'] as String?),
    intention: json['intention'] as String,
    startedOn: json['started_on'] as String,
    counts: ((json['counts'] as Map?) ?? {}).map(
      (k, v) => MapEntry(k as String, (v as List).cast<int>()),
    ),
    recentDay: json['recent_day'] as String?,
    recentLines: ((json['recent_lines'] as List?) ?? []).cast<String>(),
  );

  static const maxRecent = 5;

  static String dayKey(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  static DateTime _parse(String key) {
    final p = key.split('-').map(int.parse).toList();
    return DateTime.utc(p[0], p[1], p[2]);
  }

  final ManifestMethod method;
  final String intention;

  /// `yyyy-MM-dd` of day 1.
  final String startedOn;

  /// `yyyy-MM-dd` → writings per session.
  final Map<String, List<int>> counts;

  /// Day the [recentLines] belong to.
  final String? recentDay;

  /// Last few lines written on [recentDay], oldest first.
  final List<String> recentLines;

  /// 1-based day of the run for [today] (can exceed [ManifestMethod.days]).
  int dayNumber(DateTime today) =>
      _parse(dayKey(today)).difference(_parse(startedOn)).inDays + 1;

  List<int> countsFor(DateTime day) {
    final saved = counts[dayKey(day)] ?? const [];
    return [
      for (var i = 0; i < method.sessions.length; i++)
        i < saved.length ? saved[i].clamp(0, method.sessions[i]) : 0,
    ];
  }

  int writtenOn(DateTime day) => countsFor(day).fold(0, (a, b) => a + b);

  /// First session of [day] that isn't full; null when the day is done.
  int? currentSession(DateTime day) {
    final c = countsFor(day);
    for (var i = 0; i < c.length; i++) {
      if (c[i] < method.sessions[i]) return i;
    }
    return null;
  }

  bool dayComplete(DateTime day) => currentSession(day) == null;

  /// The run is over: last day done, or its time has passed.
  bool runComplete(DateTime today) {
    final n = dayNumber(today);
    return n > method.days || (n == method.days && dayComplete(today));
  }

  List<String> linesFor(DateTime day) =>
      recentDay == dayKey(day) ? recentLines : const [];

  /// Adds one writing of [text] to the current session of [day].
  /// Lenient: any non-empty text counts. No-op when the day is complete.
  ManifestWriteResult record(DateTime day, String text) {
    final line = text.trim();
    final session = currentSession(day);
    if (line.isEmpty || session == null || runComplete(day)) {
      return ManifestWriteResult(this);
    }
    final c = countsFor(day);
    c[session]++;
    final key = dayKey(day);
    final lines = [...linesFor(day), line];
    final next = ManifestStateModel(
      method: method,
      intention: intention,
      startedOn: startedOn,
      counts: {...counts, key: c},
      recentDay: key,
      recentLines: lines.length > maxRecent
          ? lines.sublist(lines.length - maxRecent)
          : lines,
    );
    return ManifestWriteResult(
      next,
      completedSession: c[session] == method.sessions[session] ? session : null,
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'method': method.id,
    'intention': intention,
    'started_on': startedOn,
    'counts': counts,
    'recent_day': recentDay,
    'recent_lines': recentLines,
  };

  @override
  List<Object?> get props => [
    method,
    intention,
    startedOn,
    counts,
    recentDay,
    recentLines,
  ];
}
