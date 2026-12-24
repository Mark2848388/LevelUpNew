class FriendProfile {
  final String id;
  final String displayName;
  final String friendCode;
  final int level;
  final String rank;
  final int totalXp;
  final int weeklyXp;
  final int currentStreak;
  final DateTime? lastActiveAt;

  const FriendProfile({
    required this.id,
    required this.displayName,
    required this.friendCode,
    required this.level,
    required this.rank,
    required this.totalXp,
    this.weeklyXp = 0,
    this.currentStreak = 0,
    this.lastActiveAt,
  });

  bool get isOnline =>
      lastActiveAt != null &&
      DateTime.now().difference(lastActiveAt!).inMinutes <= 5;

  FriendProfile withWeeklyXp(int value) => FriendProfile(
    id: id,
    displayName: displayName,
    friendCode: friendCode,
    level: level,
    rank: rank,
    totalXp: totalXp,
    weeklyXp: value,
    currentStreak: currentStreak,
    lastActiveAt: lastActiveAt,
  );

  factory FriendProfile.fromJson(Map<String, dynamic> json) => FriendProfile(
    id: json['id'] as String? ?? json['user_id'] as String? ?? '',
    displayName: json['display_name'] as String? ?? 'Игрок',
    friendCode: json['friend_code'] as String? ?? '',
    level: (json['level'] as num?)?.toInt() ?? 1,
    rank: json['rank'] as String? ?? 'bronze',
    totalXp: (json['total_xp'] as num?)?.toInt() ?? 0,
    weeklyXp: (json['weekly_xp'] as num?)?.toInt() ?? 0,
    currentStreak: (json['current_streak'] as num?)?.toInt() ?? 0,
    lastActiveAt: json['last_active_at'] == null
        ? null
        : DateTime.tryParse(json['last_active_at'].toString()),
  );
}

class FriendRequest {
  final String id;
  final FriendProfile profile;
  final DateTime createdAt;

  const FriendRequest({
    required this.id,
    required this.profile,
    required this.createdAt,
  });
}
