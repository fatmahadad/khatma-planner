import 'package:flutter_test/flutter_test.dart';
import 'package:khatma_planner/logic/khatma.dart';

Khatma plan({
  int totalPages = 100,
  DateTime? start,
  DateTime? end,
  Map<DateTime, int> read = const <DateTime, int>{},
}) {
  return Khatma(
    totalPages: totalPages,
    startDate: start ?? DateTime(2026, 12, 1),
    endDate: end ?? DateTime(2026, 12, 10),
    pagesRead: read,
  );
}

void main() {
  test('the plan counts both the first and the last day', () {
    expect(plan().daysTotal, 10);
  });

  test('the daily target is the pages spread over the days', () {
    expect(plan().pagesPerDayTarget, closeTo(10, 0.0001));
    expect(plan(totalPages: 604, end: DateTime(2026, 12, 30)).pagesPerDayTarget,
        closeTo(604 / 30, 0.0001));
  });

  test('pages read add up and the log is keyed by day', () {
    final Khatma p = plan(read: <DateTime, int>{
      DateTime(2026, 12, 1, 9, 30): 12,
      DateTime(2026, 12, 2): 8,
    });
    expect(p.pagesReadTotal, 20);
    expect(p.pagesRead.containsKey(DateTime(2026, 12, 1)), isTrue);
  });

  test('pages left never goes below zero', () {
    final Khatma p = plan(read: <DateTime, int>{DateTime(2026, 12, 1): 140});
    expect(p.pagesLeft, 0);
    expect(p.isFinished, isTrue);
  });

  test('days left counts today and stops at zero after the deadline', () {
    expect(plan().daysLeft(DateTime(2026, 12, 10)), 1);
    expect(plan().daysLeft(DateTime(2026, 12, 4)), 7);
    expect(plan().daysLeft(DateTime(2026, 12, 20)), 0);
  });

  test('days elapsed counts today and never runs past the plan', () {
    expect(plan().daysElapsed(DateTime(2026, 12, 3)), 3);
    expect(plan().daysElapsed(DateTime(2026, 11, 20)), 0);
    expect(plan().daysElapsed(DateTime(2027, 1, 5)), 10);
  });

  test('behind when nothing has been read', () {
    expect(plan().status(DateTime(2026, 12, 3)), KhatmaStatus.behind);
  });

  test('on track when the pages match the day', () {
    final Khatma p = plan(read: <DateTime, int>{DateTime(2026, 12, 1): 30});
    expect(p.status(DateTime(2026, 12, 3)), KhatmaStatus.onTrack);
  });

  test('ahead when well past the target', () {
    final Khatma p = plan(read: <DateTime, int>{DateTime(2026, 12, 1): 60});
    expect(p.status(DateTime(2026, 12, 3)), KhatmaStatus.ahead);
  });

  test('missed after the deadline with pages still left', () {
    expect(plan().status(DateTime(2026, 12, 20)), KhatmaStatus.missed);
  });

  test('finished wins over everything once the pages are done', () {
    final Khatma p = plan(read: <DateTime, int>{DateTime(2026, 12, 1): 100});
    expect(p.status(DateTime(2026, 12, 20)), KhatmaStatus.finished);
  });

  test('catch up is the gap to today and is zero when ahead', () {
    expect(plan().catchUpPages(DateTime(2026, 12, 3)), 30);
    final Khatma ahead = plan(read: <DateTime, int>{DateTime(2026, 12, 1): 60});
    expect(ahead.catchUpPages(DateTime(2026, 12, 3)), 0);
  });

  test('pages needed a day rises as the deadline comes closer', () {
    final Khatma p = plan(read: <DateTime, int>{DateTime(2026, 12, 1): 40});
    expect(p.pagesPerDayNeeded(DateTime(2026, 12, 2)), closeTo(60 / 9, 0.0001));
    expect(p.pagesPerDayNeeded(DateTime(2026, 12, 10)), closeTo(60, 0.0001));
    expect(p.pagesPerDayNeeded(DateTime(2026, 12, 20)), closeTo(60, 0.0001));
  });

  test('logging pages adds to the day and leaves the old plan alone', () {
    final Khatma p = plan();
    final Khatma next = p.logPages(DateTime(2026, 12, 1, 21), 7).logPages(DateTime(2026, 12, 1), 5);
    expect(next.pagesRead[DateTime(2026, 12, 1)], 12);
    expect(p.pagesReadTotal, 0);
    expect(next.logPages(DateTime(2026, 12, 2), 0).pagesReadTotal, 12);
  });

  test('a plan survives a round trip through json', () {
    final Khatma p = plan(read: <DateTime, int>{DateTime(2026, 12, 1): 9});
    final Khatma back = Khatma.fromJson(p.toJson());
    expect(back.totalPages, 100);
    expect(back.startDate, DateTime(2026, 12, 1));
    expect(back.endDate, DateTime(2026, 12, 10));
    expect(back.pagesRead[DateTime(2026, 12, 1)], 9);
  });
}
