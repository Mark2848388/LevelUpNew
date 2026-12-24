class UserModel {
  final String id;
  final String username;
  final String? email;
  final String? avatarUrl;
  final String? friendCode;
  final int level;
  final int xp;
  final int xpToNext;
  final String rank;
  final int streakDays;
  final int totalWorkouts;
  final int totalXp;
  final bool isOnline;
  final DateTime? lastActive;
  final String? country;

  const UserModel({
    required this.id,
    required this.username,
    this.email,
    this.avatarUrl,
    this.friendCode,
    this.level = 1,
    this.xp = 0,
    this.xpToNext = 140,
    this.rank = 'Бронза',
    this.streakDays = 0,
    this.totalWorkouts = 0,
    this.totalXp = 0,
    this.isOnline = false,
    this.lastActive,
    this.country,
  });

  double get progress => xpToNext > 0 ? (xp / xpToNext).clamp(0.0, 1.0).toDouble() : 0.0;

  UserModel copyWith({
    String? id,
    String? username,
    String? email,
    String? avatarUrl,
    String? friendCode,
    int? level,
    int? xp,
    int? xpToNext,
    String? rank,
    int? streakDays,
    int? totalWorkouts,
    int? totalXp,
    bool? isOnline,
    DateTime? lastActive,
    String? country,
  }) {
    return UserModel(
      id: id ?? this.id,
      username: username ?? this.username,
      email: email ?? this.email,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      friendCode: friendCode ?? this.friendCode,
      level: level ?? this.level,
      xp: xp ?? this.xp,
      xpToNext: xpToNext ?? this.xpToNext,
      rank: rank ?? this.rank,
      streakDays: streakDays ?? this.streakDays,
      totalWorkouts: totalWorkouts ?? this.totalWorkouts,
      totalXp: totalXp ?? this.totalXp,
      isOnline: isOnline ?? this.isOnline,
      lastActive: lastActive ?? this.lastActive,
      country: country ?? this.country,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'username': username,
    'display_name': username,
    'email': email,
    'avatar_url': avatarUrl,
    'friend_code': friendCode,
    'level': level,
    'xp': xp,
    'xp_to_next': xpToNext,
    'rank': rank,
    'streak_days': streakDays,
    'current_streak': streakDays,
    'total_workouts': totalWorkouts,
    'total_xp': totalXp,
    'is_online': isOnline,
    'last_active': lastActive?.toIso8601String(),
    'country': country,
  };

  factory UserModel.fromJson(Map<String, dynamic> json) {
    final level = (json['level'] as num?)?.toInt() ?? 1;
    final rawRank = (json['rank'] as String? ?? 'bronze').toLowerCase();
    const ranks = {
      'bronze': 'Бронза',
      'silver': 'Серебро',
      'gold': 'Золото',
      'platinum': 'Платина',
      'diamond': 'Алмаз',
      'master': 'Мастер',
      'grandmaster': 'Грандмастер',
    };
    return UserModel(
      id: json['id'] as String,
      username: json['username'] as String? ?? json['display_name'] as String? ?? 'User',
      email: json['email'] as String?,
      avatarUrl: json['avatar_url'] as String? ?? json['photo_url'] as String?,
      friendCode: json['friend_code'] as String?,
      level: level,
      xp: (json['xp'] as num?)?.toInt() ?? 0,
      xpToNext: (json['xp_to_next'] as num?)?.toInt() ?? (100 * level * 1.4).round(),
      rank: ranks[rawRank] ?? (json['rank'] as String? ?? 'Бронза'),
      streakDays: (json['streak_days'] as num?)?.toInt() ?? (json['current_streak'] as num?)?.toInt() ?? 0,
      totalWorkouts: (json['total_workouts'] as num?)?.toInt() ?? 0,
      totalXp: (json['total_xp'] as num?)?.toInt() ?? 0,
      isOnline: json['is_online'] as bool? ?? false,
      lastActive: json['last_active'] != null
          ? DateTime.tryParse(json['last_active'].toString())
          : (json['last_active_at'] != null ? DateTime.tryParse(json['last_active_at'].toString()) : null),
      country: json['country'] as String?,
    );
  }
}
