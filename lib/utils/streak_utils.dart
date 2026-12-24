/// Pure helpers for streak calculation (habit + global activity).
class StreakUtils {
  /// Normalize to local calendar day (year-month-day only).
  static DateTime dayOnly(DateTime d) =>
      DateTime(d.year, d.month, d.day);

  /// Returns true if [a] and [b] fall on consecutive calendar days.
  static bool isConsecutive(DateTime a, DateTime b) {
    final da = dayOnly(a);
    final db = dayOnly(b);
    return db.difference(da).inDays == 1;
  }

  /// Compute current streak from a list of completion timestamps.
  ///
  /// Rules:
  /// - If the most recent completion is today or yesterday → streak continues
  /// - Count consecutive days backward from the most recent day
  /// - Multiple completions on the same day count as one day
  static int computeCurrentStreak(List<DateTime> completions, {DateTime? now}) {
    if (completions.isEmpty) return 0;

    final today = dayOnly(now ?? DateTime.now());
    final uniqueDays = completions.map(dayOnly).toSet().toList()
      ..sort((a, b) => b.compareTo(a)); // newest first

    final mostRecent = uniqueDays.first;

    // Streak is broken if last activity was more than 1 day ago
    final gap = today.difference(mostRecent).inDays;
    if (gap > 1) return 0;

    int streak = 1;
    for (var i = 0; i < uniqueDays.length - 1; i++) {
      final newer = uniqueDays[i];
      final older = uniqueDays[i + 1];
      if (newer.difference(older).inDays == 1) {
        streak++;
      } else {
        break;
      }
    }
    return streak;
  }

  /// Best (longest) consecutive streak ever in the list.
  static int computeBestStreak(List<DateTime> completions) {
    if (completions.isEmpty) return 0;

    final uniqueDays = completions.map(dayOnly).toSet().toList()
      ..sort(); // oldest first

    int best = 1;
    int current = 1;
    for (var i = 1; i < uniqueDays.length; i++) {
      if (uniqueDays[i].difference(uniqueDays[i - 1]).inDays == 1) {
        current++;
        if (current > best) best = current;
      } else {
        current = 1;
      }
    }
    return best;
  }

  /// After adding [newDate], return updated (current, best) streaks.
  static ({int current, int best}) afterCompletion({
    required List<DateTime> existing,
    required DateTime newDate,
    int previousBest = 0,
  }) {
    final all = [...existing, newDate];
    final current = computeCurrentStreak(all, now: newDate);
    final best = computeBestStreak(all);
    return (current: current, best: best > previousBest ? best : previousBest);
  }
}
