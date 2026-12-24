class LifeTask {
  final String id;
  final String title;
  final String notes;
  final DateTime scheduledAt;
  final DateTime? reminderAt;
  final int priority;
  final bool isDone;

  const LifeTask({
    required this.id,
    required this.title,
    this.notes = '',
    required this.scheduledAt,
    this.reminderAt,
    this.priority = 1,
    this.isDone = false,
  });

  LifeTask copyWith({bool? isDone, DateTime? scheduledAt, DateTime? reminderAt, bool clearReminder = false}) {
    return LifeTask(
      id: id,
      title: title,
      notes: notes,
      scheduledAt: scheduledAt ?? this.scheduledAt,
      reminderAt: clearReminder ? null : (reminderAt ?? this.reminderAt),
      priority: priority,
      isDone: isDone ?? this.isDone,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id, 'title': title, 'notes': notes,
    'scheduledAt': scheduledAt.toIso8601String(),
    'reminderAt': reminderAt?.toIso8601String(),
    'priority': priority, 'isDone': isDone,
  };

  factory LifeTask.fromJson(Map<String, dynamic> json) => LifeTask(
    id: json['id'] as String,
    title: json['title'] as String? ?? '',
    notes: json['notes'] as String? ?? '',
    scheduledAt: DateTime.tryParse(json['scheduledAt'] as String? ?? '') ?? DateTime.now(),
    reminderAt: json['reminderAt'] == null ? null : DateTime.tryParse(json['reminderAt'] as String),
    priority: (json['priority'] as num?)?.toInt() ?? 1,
    isDone: json['isDone'] as bool? ?? false,
  );
}

class LifeGoal {
  final String id;
  final String title;
  final String unit;
  final double target;
  final double current;
  final DateTime? deadline;

  const LifeGoal({
    required this.id,
    required this.title,
    this.unit = '',
    required this.target,
    this.current = 0,
    this.deadline,
  });

  LifeGoal copyWith({double? current}) => LifeGoal(
    id: id, title: title, unit: unit, target: target,
    current: current ?? this.current, deadline: deadline,
  );

  double get progress => target <= 0 ? 0 : (current / target).clamp(0.0, 1.0).toDouble();

  Map<String, dynamic> toJson() => {
    'id': id, 'title': title, 'unit': unit, 'target': target,
    'current': current, 'deadline': deadline?.toIso8601String(),
  };

  factory LifeGoal.fromJson(Map<String, dynamic> json) => LifeGoal(
    id: json['id'] as String,
    title: json['title'] as String? ?? '',
    unit: json['unit'] as String? ?? '',
    target: (json['target'] as num?)?.toDouble() ?? 1,
    current: (json['current'] as num?)?.toDouble() ?? 0,
    deadline: json['deadline'] == null ? null : DateTime.tryParse(json['deadline'] as String),
  );
}

