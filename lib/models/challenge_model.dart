class ChallengeModel {
  final String id;
  final String title;
  final String description;
  final String challengerId;
  final String challengerName;
  final String? challengerAvatar;
  final String opponentId;
  final String opponentName;
  final String? opponentAvatar;
  final int challengerXp;
  final int opponentXp;
  final int rewardXp;
  final DateTime endsAt;
  final String status; // active, finished, pending
  final bool isJoined;

  const ChallengeModel({
    required this.id,
    required this.title,
    required this.description,
    required this.challengerId,
    required this.challengerName,
    this.challengerAvatar,
    required this.opponentId,
    required this.opponentName,
    this.opponentAvatar,
    this.challengerXp = 0,
    this.opponentXp = 0,
    this.rewardXp = 1000,
    required this.endsAt,
    this.status = 'active',
    this.isJoined = false,
  });

  Duration get timeLeft => endsAt.difference(DateTime.now());

  String get timeLeftText {
    final d = timeLeft;
    if (d.isNegative) return 'Завершён';
    if (d.inDays > 0) return '${d.inDays}д ${d.inHours % 24}ч';
    if (d.inHours > 0) return '${d.inHours}ч ${d.inMinutes % 60}м';
    return '${d.inMinutes}м';
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'description': description,
        'challenger_id': challengerId,
        'challenger_name': challengerName,
        'challenger_avatar': challengerAvatar,
        'opponent_id': opponentId,
        'opponent_name': opponentName,
        'opponent_avatar': opponentAvatar,
        'challenger_xp': challengerXp,
        'opponent_xp': opponentXp,
        'reward_xp': rewardXp,
        'ends_at': endsAt.toIso8601String(),
        'status': status,
        'is_joined': isJoined,
      };

  factory ChallengeModel.fromJson(Map<String, dynamic> json) {
    return ChallengeModel(
      id: json['id'] as String,
      title: json['title'] as String,
      description: json['description'] as String? ?? '',
      challengerId: json['challenger_id'] as String,
      challengerName: json['challenger_name'] as String,
      challengerAvatar: json['challenger_avatar'] as String?,
      opponentId: json['opponent_id'] as String,
      opponentName: json['opponent_name'] as String,
      opponentAvatar: json['opponent_avatar'] as String?,
      challengerXp: json['challenger_xp'] as int? ?? 0,
      opponentXp: json['opponent_xp'] as int? ?? 0,
      rewardXp: json['reward_xp'] as int? ?? 1000,
      endsAt: DateTime.tryParse(json['ends_at'] as String? ?? '') ??
          DateTime.now().add(const Duration(days: 7)),
      status: json['status'] as String? ?? 'active',
      isJoined: json['is_joined'] as bool? ?? false,
    );
  }
}
