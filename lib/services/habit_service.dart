import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/habit_model.dart';
import '../utils/streak_utils.dart';
import 'user_service.dart';

class HabitService {
  final SupabaseClient _db = Supabase.instance.client;
  final UserService _users = UserService();

  Stream<List<HabitModel>> habitsStream(String uid) => _db
      .from('habits')
      .stream(primaryKey: ['id'])
      .eq('user_id', uid)
      .map((rows) => rows
          .where((r) => r['is_active'] == true)
          .map(HabitModel.fromMap)
          .toList());

  Future<void> createHabit(HabitModel h) async {
    await _db.from('habits').insert(h.toMap());
  }

  Future<void> completeHabit(HabitModel h) async {
    final today = DateTime.now();
    if (h.isCompletedToday()) return;

    final completion = await _db
        .from('habit_completions')
        .insert({
          'habit_id': h.id,
          'user_id': h.userId,
          'completed_at': today.toUtc().toIso8601String(),
          'xp_earned': h.xpReward,
        })
        .select('id')
        .single();

    final streakResult = StreakUtils.afterCompletion(
      existing: h.completedDates,
      newDate: today,
      previousBest: h.bestStreak,
    );

    final dates = [
      ...h.completedDates.map((d) => d.toUtc().toIso8601String()),
      today.toUtc().toIso8601String(),
    ];

    await _db.from('habits').update({
      'completed_dates': dates,
      'current_streak': streakResult.current,
      'best_streak': streakResult.best,
    }).eq('id', h.id).eq('user_id', h.userId);

    await _users.addXp(
      h.userId,
      h.xpReward,
      reason: 'habit',
      referenceId: completion['id'].toString(),
    );
    await _users.updateStats(h.userId, {
      'discipline': 0.3,
      'consistency': 0.4,
    });
    await _users.touchActivityStreak(h.userId);
    await _users.checkAchievements(h.userId);
  }

  Future<void> deleteHabit(String uid, String id) async {
    await _db
        .from('habits')
        .update({'is_active': false})
        .eq('id', id)
        .eq('user_id', uid);
  }
}
