import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/workout_model.dart';
import '../models/sport_type.dart';
import 'user_service.dart';

class WorkoutService {
  final SupabaseClient _db = Supabase.instance.client;
  final UserService _users = UserService();

  Stream<List<WorkoutModel>> workoutsStream(String uid, {int limit = 30}) {
    return _db
        .from('workouts')
        .stream(primaryKey: ['id'])
        .eq('user_id', uid)
        .order('performed_at', ascending: false)
        .asyncMap((rows) async {
      if (rows.isEmpty) return <WorkoutModel>[];
      final ids = rows.map((r) => r['id']).toList();
      final nested = await _db
          .from('workouts')
          .select('*,workout_exercises(*,workout_sets(*))')
          .inFilter('id', ids)
          .order('performed_at', ascending: false);
      return nested.map((r) => WorkoutModel.fromMap(r)).toList();
    }).map((list) => list.take(limit).toList());
  }

  Future<void> saveWorkout(WorkoutModel w) async {
    await _db.from('workouts').insert({
      'id': w.id,
      'user_id': w.userId,
      'title': w.title,
      'performed_at': w.date.toUtc().toIso8601String(),
      'duration_minutes': w.durationMinutes,
      'xp_earned': w.xpEarned,
      'calories_burned': w.caloriesBurned,
      'sport_type': w.sportType.name,
      'notes': w.notes,
    });

    for (final exercise in w.exercises) {
      final ex = await _db
          .from('workout_exercises')
          .insert({
            'workout_id': w.id,
            'name': exercise.name,
            'muscle_group': exercise.muscleGroup,
            'notes': exercise.notes,
          })
          .select('id')
          .single();

      for (var i = 0; i < exercise.sets.length; i++) {
        final s = exercise.sets[i];
        await _db.from('workout_sets').insert({
          'exercise_id': ex['id'],
          'set_number': i + 1,
          'weight': s.weight,
          'reps': s.reps,
          'rpe': s.rpe,
        });
      }
    }

    await _db.from('workouts').update({'notes': w.notes}).eq('id', w.id);

    await _users.addXp(
      w.userId,
      w.xpEarned,
      reason: 'workout',
      referenceId: w.id,
    );

    final gains = Map<String, double>.from(w.sportType.statGains);
    gains['discipline'] = (gains['discipline'] ?? 0) + 0.3;
    await _users.updateStats(w.userId, gains);
    await _users.touchActivityStreak(w.userId);
    await _users.bumpChallengeProgress(
      w.userId,
      xpDelta: w.xpEarned,
      workoutDelta: 1,
      caloriesDelta: w.caloriesBurned,
    );
    await _users.checkAchievements(w.userId);
  }

  Future<int> caloriesInRange(String uid, DateTime from, DateTime to) async {
    final rows = await _db
        .from('workouts')
        .select('calories_burned')
        .eq('user_id', uid)
        .gte('performed_at', from.toUtc().toIso8601String())
        .lte('performed_at', to.toUtc().toIso8601String());
    return rows.fold<int>(
        0, (s, r) => s + ((r['calories_burned'] as num?)?.toInt() ?? 0));
  }
}
