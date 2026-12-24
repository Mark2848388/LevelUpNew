import 'package:flutter/material.dart';

class AchievementModel {
  final String id;
  final String title;
  final String description;
  final String icon;
  final bool isUnlocked;
  final DateTime? unlockedAt;
  final int xpReward;

  const AchievementModel({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    this.isUnlocked = false,
    this.unlockedAt,
    this.xpReward = 50,
  });

  AchievementModel copyWith({
    bool? isUnlocked,
    DateTime? unlockedAt,
  }) {
    return AchievementModel(
      id: id,
      title: title,
      description: description,
      icon: icon,
      isUnlocked: isUnlocked ?? this.isUnlocked,
      unlockedAt: unlockedAt ?? this.unlockedAt,
      xpReward: xpReward,
    );
  }
}

class RankInfo {
  final String name;
  final String displayName;
  final Color color;
  final int minLevel;
  final String icon;

  const RankInfo({
    required this.name,
    required this.displayName,
    required this.color,
    required this.minLevel,
    required this.icon,
  });
}

class Ranks {
  static const List<RankInfo> list = [
    RankInfo(name: 'bronze', displayName: 'Бронза', color: Color(0xFFCD7F32), minLevel: 1, icon: '🥉'),
    RankInfo(name: 'silver', displayName: 'Серебро', color: Color(0xFFC0C0C0), minLevel: 10, icon: '🥈'),
    RankInfo(name: 'gold', displayName: 'Золото', color: Color(0xFFFFD700), minLevel: 20, icon: '🥇'),
    RankInfo(name: 'diamond', displayName: 'Алмаз', color: Color(0xFF00E5FF), minLevel: 30, icon: '💎'),
    RankInfo(name: 'grandmaster', displayName: 'Грандмастер', color: Color(0xFFFF6B00), minLevel: 40, icon: '👑'),
  ];

  static RankInfo fromLevel(int level) {
    RankInfo current = list.first;
    for (final r in list) {
      if (level >= r.minLevel) current = r;
    }
    return current;
  }

  static RankInfo fromName(String name) {
    return list.firstWhere(
      (r) => r.name == name || r.displayName == name,
      orElse: () => list.first,
    );
  }
}
