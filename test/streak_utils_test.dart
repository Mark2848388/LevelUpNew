import 'package:flutter_test/flutter_test.dart';
import 'package:levelup/utils/streak_utils.dart';

void main() {
  group('StreakUtils', () {
    test('empty list is zero', () {
      expect(StreakUtils.computeCurrentStreak([]), 0);
      expect(StreakUtils.computeBestStreak([]), 0);
    });

    test('today only = 1', () {
      final today = DateTime(2026, 11, 30, 15);
      expect(StreakUtils.computeCurrentStreak([today], now: today), 1);
    });

    test('consecutive days', () {
      final now = DateTime(2026, 11, 30, 12);
      final dates = [
        DateTime(2026, 11, 28, 10),
        DateTime(2026, 11, 29, 11),
        DateTime(2026, 11, 30, 9),
      ];
      expect(StreakUtils.computeCurrentStreak(dates, now: now), 3);
      expect(StreakUtils.computeBestStreak(dates), 3);
    });

    test('gap breaks current streak', () {
      final now = DateTime(2026, 11, 30, 12);
      final dates = [
        DateTime(2026, 11, 25, 10),
        DateTime(2026, 11, 26, 10),
        // gap
        DateTime(2026, 11, 30, 9),
      ];
      expect(StreakUtils.computeCurrentStreak(dates, now: now), 1);
      expect(StreakUtils.computeBestStreak(dates), 2);
    });

    test('multiple same day count once', () {
      final now = DateTime(2026, 11, 30, 20);
      final dates = [
        DateTime(2026, 11, 29, 8),
        DateTime(2026, 11, 29, 18),
        DateTime(2026, 11, 30, 9),
        DateTime(2026, 11, 30, 15),
      ];
      expect(StreakUtils.computeCurrentStreak(dates, now: now), 2);
    });
  });
}
