class HabitModel {
  final String id;
  final String userId;
  final String title;
  final String? icon;
  final bool isCompletedToday;
  final int streak;
  final DateTime createdAt;
  final List<DateTime> completedDates;

  const HabitModel({
    required this.id,
    required this.userId,
    required this.title,
    this.icon,
    this.isCompletedToday = false,
    this.streak = 0,
    required this.createdAt,
    this.completedDates = const [],
  });

  HabitModel copyWith({
    String? id,
    String? userId,
    String? title,
    String? icon,
    bool? isCompletedToday,
    int? streak,
    DateTime? createdAt,
    List<DateTime>? completedDates,
  }) {
    return HabitModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      icon: icon ?? this.icon,
      isCompletedToday: isCompletedToday ?? this.isCompletedToday,
      streak: streak ?? this.streak,
      createdAt: createdAt ?? this.createdAt,
      completedDates: completedDates ?? this.completedDates,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        'title': title,
        'icon': icon,
        'is_completed_today': isCompletedToday,
        'streak': streak,
        'created_at': createdAt.toIso8601String(),
        'completed_dates':
            completedDates.map((d) => d.toIso8601String()).toList(),
      };

  factory HabitModel.fromJson(Map<String, dynamic> json) {
    return HabitModel(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      title: json['title'] as String,
      icon: json['icon'] as String?,
      isCompletedToday: json['is_completed_today'] as bool? ?? false,
      streak: json['streak'] as int? ?? 0,
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? '') ??
          DateTime.now(),
      completedDates: (json['completed_dates'] as List<dynamic>?)
              ?.map((e) => DateTime.tryParse(e as String) ?? DateTime.now())
              .toList() ??
          [],
    );
  }
}
