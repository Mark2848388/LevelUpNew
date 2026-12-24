class WorkoutType {
  final String id;
  final String name;
  final String icon;
  final int baseXp;
  final String category;

  const WorkoutType({
    required this.id,
    required this.name,
    required this.icon,
    required this.baseXp,
    required this.category,
  });
}

class WorkoutSet {
  final int reps;
  final double weight;
  final int? rpe;

  const WorkoutSet({required this.reps, this.weight = 0, this.rpe});

  Map<String, dynamic> toJson() => {'reps': reps, 'weight': weight, 'rpe': rpe};

  factory WorkoutSet.fromJson(Map<String, dynamic> json) => WorkoutSet(
    reps: (json['reps'] as num?)?.toInt() ?? 0,
    weight: (json['weight'] as num?)?.toDouble() ?? 0,
    rpe: (json['rpe'] as num?)?.toInt(),
  );
}

class WorkoutExercise {
  final String name;
  final String muscleGroup;
  final List<WorkoutSet> sets;
  final String? notes;

  const WorkoutExercise({
    required this.name,
    this.muscleGroup = 'Общее',
    this.sets = const [],
    this.notes,
  });

  Map<String, dynamic> toJson() => {
    'name': name,
    'muscle_group': muscleGroup,
    'sets': sets.map((set) => set.toJson()).toList(),
    'notes': notes,
  };

  factory WorkoutExercise.fromJson(Map<String, dynamic> json) => WorkoutExercise(
    name: json['name'] as String? ?? 'Упражнение',
    muscleGroup: json['muscle_group'] as String? ?? 'Общее',
    sets: (json['sets'] as List<dynamic>?)
        ?.whereType<Map<String, dynamic>>()
        .map(WorkoutSet.fromJson)
        .toList() ?? const [],
    notes: json['notes'] as String?,
  );
}

class WorkoutProgram {
  final String id;
  final String title;
  final String description;
  final String level;
  final String frequency;
  final String typeId;
  final List<String> exercises;

  const WorkoutProgram({
    required this.id,
    required this.title,
    required this.description,
    required this.level,
    required this.frequency,
    required this.typeId,
    required this.exercises,
  });
}

class WorkoutModel {
  final String id;
  final String userId;
  final String typeId;
  final String typeName;
  final String icon;
  final int durationMinutes;
  final int? calories;
  final double? distanceKm;
  final String difficulty;
  final int xpEarned;
  final DateTime createdAt;
  final String? notes;
  final List<WorkoutExercise> exercises;

  const WorkoutModel({
    required this.id,
    required this.userId,
    required this.typeId,
    required this.typeName,
    required this.icon,
    required this.durationMinutes,
    this.calories,
    this.distanceKm,
    this.difficulty = 'Средне',
    required this.xpEarned,
    required this.createdAt,
    this.notes,
    this.exercises = const [],
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'user_id': userId,
    'type_id': typeId,
    'type_name': typeName,
    'icon': icon,
    'duration_minutes': durationMinutes,
    'calories': calories,
    'distance_km': distanceKm,
    'difficulty': difficulty,
    'xp_earned': xpEarned,
    'created_at': createdAt.toIso8601String(),
    'notes': notes,
    'exercises': exercises.map((exercise) => exercise.toJson()).toList(),
  };

  factory WorkoutModel.fromJson(Map<String, dynamic> json) {
    return WorkoutModel(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      typeId: json['type_id'] as String? ?? '',
      typeName: json['type_name'] as String? ?? 'Тренировка',
      icon: json['icon'] as String? ?? 'fitness_center',
      durationMinutes: (json['duration_minutes'] as num?)?.toInt() ?? 0,
      calories: (json['calories'] as num?)?.toInt(),
      distanceKm: (json['distance_km'] as num?)?.toDouble(),
      difficulty: json['difficulty'] as String? ?? 'Средне',
      xpEarned: (json['xp_earned'] as num?)?.toInt() ?? 0,
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? '') ?? DateTime.now(),
      notes: json['notes'] as String?,
      exercises: (json['exercises'] as List<dynamic>?)
          ?.whereType<Map<String, dynamic>>()
          .map(WorkoutExercise.fromJson)
          .toList() ?? const [],
    );
  }
}

class WorkoutCatalog {
  static const List<WorkoutType> types = [
    WorkoutType(id: 'strength', name: 'Силовые', icon: 'fitness_center', baseXp: 150, category: 'Силовые'),
    WorkoutType(id: 'calisthenics', name: 'Калистеника', icon: 'accessibility_new', baseXp: 145, category: 'Силовые'),
    WorkoutType(id: 'crossfit', name: 'Кроссфит', icon: 'sports_gymnastics', baseXp: 170, category: 'Силовые'),
    WorkoutType(id: 'hiit', name: 'HIIT', icon: 'whatshot', baseXp: 160, category: 'Кардио'),
    WorkoutType(id: 'running', name: 'Бег', icon: 'directions_run', baseXp: 120, category: 'Кардио'),
    WorkoutType(id: 'walking', name: 'Ходьба', icon: 'directions_walk', baseXp: 80, category: 'Кардио'),
    WorkoutType(id: 'cycling', name: 'Велоспорт', icon: 'directions_bike', baseXp: 120, category: 'Кардио'),
    WorkoutType(id: 'swimming', name: 'Плавание', icon: 'pool', baseXp: 130, category: 'Кардио'),
    WorkoutType(id: 'rowing', name: 'Гребля', icon: 'rowing', baseXp: 125, category: 'Кардио'),
    WorkoutType(id: 'hiking', name: 'Походы', icon: 'hiking', baseXp: 110, category: 'Кардио'),
    WorkoutType(id: 'yoga', name: 'Йога', icon: 'self_improvement', baseXp: 100, category: 'Гибкость'),
    WorkoutType(id: 'pilates', name: 'Пилатес', icon: 'accessibility_new', baseXp: 100, category: 'Гибкость'),
    WorkoutType(id: 'stretching', name: 'Растяжка', icon: 'accessibility', baseXp: 75, category: 'Гибкость'),
    WorkoutType(id: 'boxing', name: 'Бокс', icon: 'sports_mma', baseXp: 140, category: 'Единоборства'),
    WorkoutType(id: 'martial_arts', name: 'Единоборства', icon: 'sports_kabaddi', baseXp: 145, category: 'Единоборства'),
    WorkoutType(id: 'football', name: 'Футбол', icon: 'sports_soccer', baseXp: 110, category: 'Командные'),
    WorkoutType(id: 'basketball', name: 'Баскетбол', icon: 'sports_basketball', baseXp: 110, category: 'Командные'),
    WorkoutType(id: 'volleyball', name: 'Волейбол', icon: 'sports_volleyball', baseXp: 105, category: 'Командные'),
    WorkoutType(id: 'tennis', name: 'Теннис', icon: 'sports_tennis', baseXp: 115, category: 'Игровые'),
    WorkoutType(id: 'badminton', name: 'Бадминтон', icon: 'sports_tennis', baseXp: 95, category: 'Игровые'),
    WorkoutType(id: 'climbing', name: 'Скалолазание', icon: 'terrain', baseXp: 140, category: 'Силовые'),
    WorkoutType(id: 'dance', name: 'Танцы', icon: 'music_note', baseXp: 100, category: 'Кардио'),
  ];

  static const List<WorkoutProgram> programs = [
    WorkoutProgram(
      id: 'full_body',
      title: 'Full Body · Начальный',
      description: 'Три спокойные тренировки на всё тело в неделю.',
      level: 'Начальный',
      frequency: '3 раза в неделю',
      typeId: 'strength',
      exercises: ['Приседания', 'Отжимания от опоры', 'Тяга резинки', 'Ягодичный мост', 'Планка'],
    ),
    WorkoutProgram(
      id: 'upper_lower',
      title: 'Верх / Низ',
      description: 'Чередование тренировок верхней и нижней части тела.',
      level: 'Средний',
      frequency: '4 раза в неделю',
      typeId: 'strength',
      exercises: ['Жим гантелей', 'Тяга гантели', 'Приседания', 'Выпады', 'Планка'],
    ),
    WorkoutProgram(
      id: 'bodyweight',
      title: 'Тренировки с весом тела',
      description: 'Домашняя программа без обязательного оборудования.',
      level: 'Начальный',
      frequency: '3 раза в неделю',
      typeId: 'calisthenics',
      exercises: ['Приседания', 'Отжимания от опоры', 'Обратные выпады', 'Планка', 'Подъёмы на носки'],
    ),
    WorkoutProgram(
      id: 'run_5k',
      title: 'Подготовка к 5 км',
      description: 'Постепенное развитие выносливости с днями восстановления.',
      level: 'Начальный',
      frequency: '3 раза в неделю',
      typeId: 'running',
      exercises: ['Лёгкая разминка', 'Интервалы ходьба / бег', 'Спокойный бег', 'Заминка'],
    ),
  ];

  static WorkoutType? byId(String id) {
    try {
      return types.firstWhere((type) => type.id == id);
    } catch (_) {
      return null;
    }
  }
}
