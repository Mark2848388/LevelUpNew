import '../models/user_model.dart';

class RankUtils {
  /// XP required to go from current level to next
  static int xpForLevel(int level) {
    return (100 * level * 1.4).round();
  }

  /// Total XP needed to reach a specific level from level 1
  static int totalXpToReachLevel(int level) {
    int total = 0;
    for (int i = 1; i < level; i++) {
      total += xpForLevel(i);
    }
    return total;
  }

  static Rank rankFromLevel(int level) {
    return RankExtension.fromLevel(level);
  }

  /// Apply earned XP and return updated level + remaining xp + new rank
  static ({int level, int xp, Rank rank, bool leveledUp}) applyXp({
    required int currentLevel,
    required int currentXp,
    required int earnedXp,
  }) {
    int level = currentLevel;
    int xp = currentXp + earnedXp;
    bool leveledUp = false;

    while (xp >= xpForLevel(level)) {
      xp -= xpForLevel(level);
      level++;
      leveledUp = true;
    }

    return (
      level: level,
      xp: xp,
      rank: rankFromLevel(level),
      leveledUp: leveledUp,
    );
  }
}
