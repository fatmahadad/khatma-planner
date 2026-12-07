/// The planning rules for a khatma: a fixed number of pages spread over a
/// start and an end date, with a log of what was actually read on each day.
library;

DateTime dateOnly(DateTime day) => DateTime(day.year, day.month, day.day);

enum KhatmaStatus { finished, ahead, onTrack, behind, missed }

class Khatma {
  Khatma({
    required this.totalPages,
    required DateTime startDate,
    required DateTime endDate,
    Map<DateTime, int> pagesRead = const <DateTime, int>{},
  })  : startDate = dateOnly(startDate),
        endDate = dateOnly(endDate),
        pagesRead = Map<DateTime, int>.unmodifiable(<DateTime, int>{
          for (final MapEntry<DateTime, int> entry in pagesRead.entries)
            dateOnly(entry.key): entry.value,
        });

  final int totalPages;
  final DateTime startDate;
  final DateTime endDate;

  /// Pages read, keyed by the day they were read on. Dates are normalised to
  /// midnight so the same day always finds the same entry.
  final Map<DateTime, int> pagesRead;

  int get daysTotal => endDate.difference(startDate).inDays + 1;

  double get pagesPerDayTarget => totalPages / daysTotal;

  int get pagesReadTotal =>
      pagesRead.values.fold<int>(0, (int sum, int pages) => sum + pages);

  int get pagesLeft {
    final int left = totalPages - pagesReadTotal;
    return left < 0 ? 0 : left;
  }

  bool get isFinished => pagesLeft == 0;

  /// How many days are left to read, counting today. Zero once the end date
  /// has passed.
  int daysLeft(DateTime today) {
    final DateTime day = dateOnly(today);
    if (day.isAfter(endDate)) return 0;
    return endDate.difference(day).inDays + 1;
  }

  /// How many days of the plan have gone by, counting today, capped at the
  /// length of the plan.
  int daysElapsed(DateTime today) {
    final DateTime day = dateOnly(today);
    if (day.isBefore(startDate)) return 0;
    final int elapsed = day.difference(startDate).inDays + 1;
    return elapsed > daysTotal ? daysTotal : elapsed;
  }

  /// Pages a day from here on if the plan is to land on the end date. Once the
  /// deadline has passed this is everything that is left.
  double pagesPerDayNeeded(DateTime today) {
    if (isFinished) return 0;
    final int left = daysLeft(today);
    if (left <= 0) return pagesLeft.toDouble();
    return pagesLeft / left;
  }

  /// Pages behind schedule right now. Zero when on time or ahead.
  int catchUpPages(DateTime today) {
    final double expected = pagesPerDayTarget * daysElapsed(today);
    final double gap = expected - pagesReadTotal;
    return gap > 0 ? gap.round() : 0;
  }

  KhatmaStatus status(DateTime today) {
    if (isFinished) return KhatmaStatus.finished;
    final DateTime day = dateOnly(today);
    if (day.isAfter(endDate)) return KhatmaStatus.missed;
    final double expected = pagesPerDayTarget * daysElapsed(day);
    final double gap = pagesReadTotal - expected;
    if (gap >= 0.5) return KhatmaStatus.ahead;
    if (gap <= -0.5) return KhatmaStatus.behind;
    return KhatmaStatus.onTrack;
  }

  /// A new plan with [pages] added to [day]. The plan itself is not changed.
  Khatma logPages(DateTime day, int pages) {
    if (pages <= 0) return this;
    final DateTime key = dateOnly(day);
    final Map<DateTime, int> next = Map<DateTime, int>.from(pagesRead);
    next[key] = (next[key] ?? 0) + pages;
    return Khatma(
      totalPages: totalPages,
      startDate: startDate,
      endDate: endDate,
      pagesRead: next,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'totalPages': totalPages,
        'startDate': startDate.toIso8601String(),
        'endDate': endDate.toIso8601String(),
        'pagesRead': <Map<String, dynamic>>[
          for (final MapEntry<DateTime, int> entry in pagesRead.entries)
            <String, dynamic>{
              'date': entry.key.toIso8601String(),
              'pages': entry.value,
            },
        ],
      };

  static Khatma fromJson(Map<String, dynamic> json) {
    final Map<DateTime, int> read = <DateTime, int>{};
    final List<dynamic> rows = (json['pagesRead'] as List<dynamic>?) ?? <dynamic>[];
    for (final dynamic row in rows) {
      final Map<String, dynamic> item = row as Map<String, dynamic>;
      read[DateTime.parse(item['date'] as String)] = item['pages'] as int;
    }
    return Khatma(
      totalPages: json['totalPages'] as int,
      startDate: DateTime.parse(json['startDate'] as String),
      endDate: DateTime.parse(json['endDate'] as String),
      pagesRead: read,
    );
  }
}
