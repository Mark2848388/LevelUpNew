import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';
import '../models/workout_model.dart';
import '../models/habit_model.dart';
import '../models/challenge_model.dart';
import '../models/achievement_model.dart';
import '../services/supabase_service.dart';

class AppProvider extends ChangeNotifier {
  final _uuid = const Uuid();

  UserModel? _user;
  bool _isLoading = true;
  bool _isAuthenticated = false;
  List<WorkoutModel> _workouts = [];
  List<HabitModel> _habits = [];
  List<ChallengeModel> _challenges = [];
  List<UserModel> _friends = [];
  List<UserModel> _leaderboard = [];
  List<AchievementModel> _achievements = [];
  int _todayCalories = 1240;
  int _calorieGoal = 2000;
  int _protein = 82;
  int _fat = 48;
  int _carbs = 120;

  UserModel? get user => _user;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _isAuthenticated;
  List<WorkoutModel> get workouts => _workouts;
  List<HabitModel> get habits => _habits;
  List<ChallengeModel> get challenges => _challenges;
  List<UserModel> get friends => _friends;
  List<UserModel> get leaderboard => _leaderboard;
  List<AchievementModel> get achievements => _achievements;
  int get todayCalories => _todayCalories;
  int get calorieGoal => _calorieGoal;
  int get protein => _protein;
  int get fat => _fat;
  int get carbs => _carbs;

  int get completedHabitsToday =>
      _habits.where((h) => h.isCompletedToday).length;

  Future<void> init() async {
    _isLoading = true;
    notifyListeners();
    await SupabaseService.init();
    if (SupabaseService.isReady) {
      final currentUser = SupabaseService.client!.auth.currentUser;
      if (currentUser != null) {
        try {
          await _loadUserFromSupabase(currentUser.id);
          await _restoreLocalProgress();
          _isAuthenticated = true;
        } catch (error) {
          debugPrint('Session restore error: $error');
          _isAuthenticated = false;
        }
      }
    }
    _isLoading = false;
    notifyListeners();
  }

  Future<void> loginAsDemo() async {
    _isLoading = true;
    notifyListeners();
    await Future.delayed(const Duration(milliseconds: 600));
    _loadDemoData();
    await _restoreLocalProgress(restoreUser: true);
    _isAuthenticated = true;
    _isLoading = false;
    notifyListeners();
  }

  Future<void> loginWithEmail(String email, String password) async {
    _isLoading = true;
    notifyListeners();
    try {
      if (SupabaseService.isReady) {
        final res = await SupabaseService.client!.auth
            .signInWithPassword(email: email, password: password);
        if (res.user != null) {
          await _loadUserFromSupabase(res.user!.id);
          await _restoreLocalProgress();
          _isAuthenticated = true;
        }
      } else {
        // Demo mode
        await loginAsDemo();
        return;
      }
    } catch (e) {
      debugPrint('Login error: $e');
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> register(String username, String email, String password) async {
    _isLoading = true;
    notifyListeners();
    try {
      if (SupabaseService.isReady) {
        final res = await SupabaseService.client!.auth.signUp(
          email: email,
          password: password,
          data: {'display_name': username, 'username': username},
        );
        if (res.user != null) {
          if (res.session == null) {
            throw StateError('Аккаунт создан. Подтверди email, затем войди в LevelUp.');
          }
          await SupabaseService.client!.from('profiles').upsert({
            'id': res.user!.id,
            'username': username,
            'email': email,
            'level': 1,
            'xp': 0,
            'xp_to_next': 140,
            'rank': 'bronze',
            'streak_days': 0,
            'total_xp': 0,
            'is_online': true,
          });
          await _loadUserFromSupabase(res.user!.id);
          await _restoreLocalProgress();
          _isAuthenticated = true;
        }
      } else {
        await loginAsDemo();
        return;
      }
    } catch (e) {
      debugPrint('Register error: $e');
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> updateUsername(String value) async {
    final name = value.trim();
    if (name.isEmpty) throw StateError('Имя не может быть пустым.');
    if (name.length > 24) throw StateError('Имя должно быть не длиннее 24 символов.');
    if (_user == null) throw StateError('Профиль не загружен.');

    final previous = _user!;
    _user = previous.copyWith(username: name);
    notifyListeners();
    try {
      final client = SupabaseService.client;
      if (SupabaseService.isReady &&
          client?.auth.currentUser?.id == previous.id) {
        await client!.from('profiles').update({'username': name}).eq('id', previous.id);
        try {
          await client.auth.updateUser(UserAttributes(data: {
            'display_name': name,
            'username': name,
          }));
        } catch (error) {
          debugPrint('Auth metadata update skipped: $error');
        }
      }
      await _saveLocalProgress();
    } catch (error) {
      _user = previous;
      notifyListeners();
      rethrow;
    }
  }

  Future<void> logout() async {
    if (SupabaseService.isReady) {
      await SupabaseService.client!.auth.signOut();
    }
    _user = null;
    _isAuthenticated = false;
    _workouts = [];
    _habits = [];
    notifyListeners();
  }

  Future<void> _loadUserFromSupabase(String userId) async {
    final db = SupabaseService.client!;
    var profile = await db.from('profiles').select().eq('id', userId).maybeSingle();

    // Older accounts may have been created before the profile row was inserted.
    if (profile == null) {
      final authUser = db.auth.currentUser;
      final metadata = authUser?.userMetadata ?? const <String, dynamic>{};
      final username = (metadata['display_name'] ??
              metadata['username'] ??
              authUser?.email?.split('@').first ??
              'Player')
          .toString();
      await db.from('profiles').insert({
        'id': userId,
        'username': username,
        'email': authUser?.email,
        'level': 1,
        'xp': 0,
        'xp_to_next': 140,
        'rank': 'bronze',
        'streak_days': 0,
        'total_xp': 0,
        'is_online': true,
      });
      profile = await db.from('profiles').select().eq('id', userId).single();
    }
    _user = UserModel.fromJson(Map<String, dynamic>.from(profile));

    try {
      await db.from('profiles').update({
        'last_active': DateTime.now().toIso8601String(),
        'is_online': true,
      }).eq('id', userId);
    } catch (error) {
      debugPrint('Presence update skipped: $error');
    }

    // Use only columns present in the supplied supabase/schema.sql.
    final habitRows = await db.from('habits').select().eq('user_id', userId);
    final today = DateTime.now();
    _habits = habitRows.map((raw) {
      final row = Map<String, dynamic>.from(raw as Map);
      final dates = ((row['completed_dates'] as List<dynamic>?) ?? const [])
          .map((item) => DateTime.tryParse(item.toString()) ?? DateTime.now())
          .toList();
      final completedToday = dates.any((date) =>
              date.year == today.year && date.month == today.month && date.day == today.day);
      return HabitModel(
        id: row['id'] as String,
        userId: userId,
        title: row['title'] as String? ?? 'Привычка',
        icon: row['icon'] as String?,
        isCompletedToday: completedToday,
        streak: (row['streak'] as num?)?.toInt() ?? 0,
        createdAt: DateTime.tryParse(row['created_at']?.toString() ?? '') ?? DateTime.now(),
        completedDates: dates,
      );
    }).toList();

    final habitStreak = _habits.fold<int>(
      0,
      (best, item) => item.streak > best ? item.streak : best,
    );
    _user = _user!.copyWith(
      streakDays: habitStreak > _user!.streakDays ? habitStreak : _user!.streakDays,
    );
  }

  void _loadDemoData() {
    _user = const UserModel(
      id: 'demo-user',
      username: 'Player',
      level: 1,
      xp: 0,
      xpToNext: 140,
      rank: 'Бронза',
      streakDays: 0,
      totalWorkouts: 0,
      totalXp: 0,
      isOnline: true,
    );

    _workouts = [];
    _habits = [];

    _friends = [];

    _leaderboard = [];

    _challenges = [];

    _achievements = [];
  }

  Future<void> addWorkout({
    required WorkoutType type,
    required int durationMinutes,
    int? calories,
    double? distanceKm,
    required String difficulty,
    List<WorkoutExercise> exercises = const [],
    String? notes,
  }) async {
    if (_user == null) return;
    if (durationMinutes <= 0 || durationMinutes > 360) {
      throw StateError('Длительность должна быть от 1 до 360 минут.');
    }
    final setCount = exercises.fold<int>(0, (sum, exercise) => sum + exercise.sets.length);
    if (setCount > 100 || exercises.any((exercise) => exercise.sets.length > 30)) {
      throw StateError('В одной тренировке можно сохранить не более 100 подходов и 30 на упражнение.');
    }
    for (final exercise in exercises) {
      for (final set in exercise.sets) {
        if (set.reps < 1 || set.reps > 100 || set.weight < 0 || set.weight > 500 ||
            (set.rpe != null && (set.rpe! < 1 || set.rpe! > 10))) {
          throw StateError('Проверь повторения, вес и RPE в подходах.');
        }
      }
    }
    final volume = exercises.fold<double>(
      0,
      (sum, exercise) => sum + exercise.sets.fold<double>(
        0,
        (sub, set) => sub + set.weight * set.reps,
      ),
    );
    final xp = durationMinutes * 2 + setCount * 5 + (volume / 100).round();
    if (xp <= 0 || xp > 10000) {
      throw StateError('Нагрузка слишком велика для одной тренировки. Проверь введённые подходы.');
    }

    final workout = WorkoutModel(
      id: _uuid.v4(),
      userId: _user!.id,
      typeId: type.id,
      typeName: type.name,
      icon: type.icon,
      durationMinutes: durationMinutes,
      calories: calories,
      distanceKm: distanceKm,
      difficulty: difficulty,
      xpEarned: xp,
      createdAt: DateTime.now(),
      notes: notes,
      exercises: exercises,
    );
    _workouts.insert(0, workout);

    var newLevel = _user!.level;
    var remaining = _user!.xp + xp;
    var xpToNext = _xpNeededForLevel(newLevel);
    while (remaining >= xpToNext) {
      remaining -= xpToNext;
      newLevel++;
      xpToNext = _xpNeededForLevel(newLevel);
    }
    _user = _user!.copyWith(
      xp: remaining,
      xpToNext: xpToNext,
      level: newLevel,
      totalXp: _user!.totalXp + xp,
      totalWorkouts: _user!.totalWorkouts + 1,
      rank: _rankName(newLevel),
    );
    if (calories != null) _todayCalories += calories;
    notifyListeners();
    await _saveLocalProgress();
    await _syncWorkoutToSupabase(workout);
  }

  int _xpNeededForLevel(int level) => (100 * level * 1.4).round();

  Future<void> _syncWorkoutToSupabase(WorkoutModel workout) async {
    final client = SupabaseService.client;
    if (!SupabaseService.isReady ||
        client == null ||
        client.auth.currentUser?.id != workout.userId) {
      return;
    }
    try {
      await client.from('workouts').insert({
        'id': workout.id,
        'user_id': workout.userId,
        'title': workout.typeName,
        'performed_at': workout.createdAt.toIso8601String(),
        'duration_minutes': workout.durationMinutes,
        'xp_earned': 0,
        'notes': workout.notes,
      });

      for (final exercise in workout.exercises) {
        final row = await client.from('workout_exercises').insert({
          'workout_id': workout.id,
          'name': exercise.name,
          'muscle_group': exercise.muscleGroup,
          'notes': exercise.notes,
        }).select('id').single();
        final exerciseId = row['id'] as String;
        if (exercise.sets.isNotEmpty) {
          await client.from('workout_sets').insert([
            for (var index = 0; index < exercise.sets.length; index++)
              {
                'exercise_id': exerciseId,
                'set_number': index + 1,
                'reps': exercise.sets[index].reps,
                'weight': exercise.sets[index].weight,
                'rpe': exercise.sets[index].rpe,
              },
          ]);
        }
      }

      await client.rpc('award_xp', params: {
        'p_user_id': workout.userId,
        'p_amount': workout.xpEarned,
        'p_reason': 'workout',
        'p_reference_id': workout.id,
      });
      final profile = await client.from('profiles').select().eq('id', workout.userId).single();
      _user = UserModel.fromJson(profile).copyWith(totalWorkouts: _workouts.length);
      await _saveLocalProgress();
    } catch (error) {
      debugPrint('Workout cloud sync unavailable: $error');
    }
  }

  String _rankName(int level) {
    if (level >= 80) return 'Грандмастер';
    if (level >= 60) return 'Мастер';
    if (level >= 45) return 'Алмаз';
    if (level >= 30) return 'Платина';
    if (level >= 18) return 'Золото';
    if (level >= 8) return 'Серебро';
    return 'Бронза';
  }

  Future<void> toggleHabit(String habitId) async {
    final idx = _habits.indexWhere((h) => h.id == habitId);
    if (idx < 0) return;
    final habit = _habits[idx];
    if (habit.isCompletedToday) return;

    final now = DateTime.now();
    final completedAt = DateTime(now.year, now.month, now.day);
    final dates = [...habit.completedDates, completedAt];
    DateTime? lastDate;
    for (final date in habit.completedDates) {
      if (lastDate == null || date.isAfter(lastDate)) lastDate = date;
    }
    final gap = lastDate == null
        ? null
        : completedAt.difference(DateTime(lastDate.year, lastDate.month, lastDate.day)).inDays;
    final nextStreak = gap == 1 ? habit.streak + 1 : 1;
    final updated = habit.copyWith(
      isCompletedToday: true,
      streak: nextStreak,
      completedDates: dates,
    );
    _habits[idx] = updated;

    if (_user != null) {
      var level = _user!.level;
      var remaining = _user!.xp + 15;
      var xpToNext = _xpNeededForLevel(level);
      while (remaining >= xpToNext) {
        remaining -= xpToNext;
        level++;
        xpToNext = _xpNeededForLevel(level);
      }
      _user = _user!.copyWith(
        xp: remaining,
        xpToNext: xpToNext,
        level: level,
        totalXp: _user!.totalXp + 15,
        rank: _rankName(level),
        streakDays: _habits.fold<int>(0, (best, item) => item.streak > best ? item.streak : best),
      );
    }
    notifyListeners();
    await _saveLocalProgress();
    await _syncHabitCompletion(updated);
  }

  Future<void> addHabit(String title) async {
    if (_user == null || title.trim().isEmpty) return;
    final habit = HabitModel(
      id: _uuid.v4(),
      userId: _user!.id,
      title: title.trim(),
      createdAt: DateTime.now(),
    );
    _habits.add(habit);
    notifyListeners();
    await _saveLocalProgress();
    final client = SupabaseService.client;
    if (SupabaseService.isReady && client?.auth.currentUser?.id == habit.userId) {
      try {
        await client!.from('habits').insert({
          'id': habit.id,
          'user_id': habit.userId,
          'title': habit.title,
          'icon': habit.icon ?? 'check_circle',
        });
      } catch (error) {
        debugPrint('Habit cloud sync unavailable: $error');
      }
    }
  }

  Future<void> _syncHabitCompletion(HabitModel habit) async {
    final client = SupabaseService.client;
    final user = _user;
    if (!SupabaseService.isReady ||
        client?.auth.currentUser?.id != habit.userId ||
        user == null) {
      return;
    }
    try {
      await client!.from('habits').update({
        'is_completed_today': true,
        'streak': habit.streak,
        'completed_dates': habit.completedDates
            .map((date) => date.toIso8601String())
            .toList(),
      }).eq('id', habit.id).eq('user_id', habit.userId);

      // Persist XP directly to the existing profiles columns; no RPC or
      // habit_completions table is required.
      await client.from('profiles').update({
        'level': user.level,
        'xp': user.xp,
        'xp_to_next': user.xpToNext,
        'rank': user.rank,
        'streak_days': user.streakDays,
        'total_xp': user.totalXp,
      }).eq('id', habit.userId);
    } catch (error) {
      debugPrint('Habit completion cloud sync unavailable: $error');
    }
  }

  Future<void> _restoreLocalProgress({bool restoreUser = false}) async {
    if (_user == null) return;
    final prefs = await SharedPreferences.getInstance();
    final userId = _user!.id;
    if (restoreUser) {
      final savedUser = prefs.getString('levelup.user.' + userId);
      if (savedUser != null) {
        try {
          _user = UserModel.fromJson(jsonDecode(savedUser) as Map<String, dynamic>);
        } catch (_) {}
      }
    }
    final savedWorkouts = prefs.getString('levelup.workouts.' + userId);
    if (savedWorkouts != null) {
      try {
        final decoded = jsonDecode(savedWorkouts) as List<dynamic>;
        final merged = <String, WorkoutModel>{
          for (final workout in _workouts) workout.id: workout,
        };
        for (final rawWorkout in decoded.whereType<Map<String, dynamic>>()) {
          final workout = WorkoutModel.fromJson(rawWorkout);
          merged[workout.id] = workout;
        }
        _workouts = merged.values.toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      } catch (_) {}
    }
    final savedHabits = prefs.getString('levelup.habits.' + userId);
    if (savedHabits != null) {
      try {
        final decoded = jsonDecode(savedHabits) as List<dynamic>;
        final merged = <String, HabitModel>{
          for (final habit in _habits) habit.id: habit,
        };
        for (final rawHabit in decoded.whereType<Map<String, dynamic>>()) {
          final habit = HabitModel.fromJson(rawHabit);
          merged[habit.id] = habit;
        }
        _habits = merged.values.toList();
      } catch (_) {}
    }
    final today = DateTime.now();
    _todayCalories = _workouts.where((w) =>
      w.createdAt.year == today.year &&
      w.createdAt.month == today.month &&
      w.createdAt.day == today.day
    ).fold<int>(0, (sum, w) => sum + (w.calories ?? 0));
    if (_user != null && _user!.totalWorkouts < _workouts.length) {
      _user = _user!.copyWith(totalWorkouts: _workouts.length);
    }
    notifyListeners();
  }

  Future<void> _saveLocalProgress() async {
    if (_user == null) return;
    final prefs = await SharedPreferences.getInstance();
    final userId = _user!.id;
    await prefs.setString('levelup.user.' + userId, jsonEncode(_user!.toJson()));
    await prefs.setString('levelup.workouts.' + userId, jsonEncode(_workouts.map((e) => e.toJson()).toList()));
    await prefs.setString('levelup.habits.' + userId, jsonEncode(_habits.map((e) => e.toJson()).toList()));
  }
}
