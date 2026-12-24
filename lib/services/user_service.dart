import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/user_model.dart';
import '../utils/streak_utils.dart';

class UserService {
  final SupabaseClient _db = Supabase.instance.client;

  Future<void> addXp(String uid, int amount,
      {String reason = 'activity', String? referenceId}) async {
    await _db.rpc('award_xp', params: {
      'p_user_id': uid,
      'p_amount': amount,
      'p_reason': reason,
      'p_reference_id': referenceId,
    });
  }

  Future<void> updateStats(String uid, Map<String, double> delta) async {
    final row =
        await _db.from('profiles').select('stats').eq('id', uid).single();
    final stats = Map<String, dynamic>.from(row['stats'] ?? {});
    delta.forEach((k, v) => stats[k] = ((stats[k] as num?)?.toDouble() ?? 0) + v);
    await _db.from('profiles').update({'stats': stats}).eq('id', uid);
  }

  /// Recompute and persist global activity streak from recent XP events + workouts + habits.
  Future<void> touchActivityStreak(String uid) async {
    final since = DateTime.now().subtract(const Duration(days: 60)).toUtc();
    final xpRows = await _db
        .from('xp_history')
        .select('created_at')
        .eq('user_id', uid)
        .gte('created_at', since.toIso8601String());

    final dates = xpRows
        .map((r) => DateTime.parse(r['created_at'].toString()).toLocal())
        .toList();

    // Ensure today is included (this call itself is activity)
    dates.add(DateTime.now());

    final current = StreakUtils.computeCurrentStreak(dates);
    final best = StreakUtils.computeBestStreak(dates);

    final profile =
        await _db.from('profiles').select('best_streak').eq('id', uid).single();
    final prevBest = (profile['best_streak'] as num?)?.toInt() ?? 0;

    await _db.from('profiles').update({
      'current_streak': current,
      'best_streak': best > prevBest ? best : prevBest,
      'last_active_at': DateTime.now().toUtc().toIso8601String(),
    }).eq('id', uid);
  }

  Future<List<UserModel>> friendsLeaderboard(List<String> friendIds) async {
    if (friendIds.isEmpty) return [];
    final rows =
        await _db.from('profiles').select().inFilter('id', friendIds);
    final list = rows.map((r) => UserModel.fromMap(r)).toList();
    list.sort((a, b) => b.totalXp.compareTo(a.totalXp));
    return list;
  }

  Future<Map<String, dynamic>?> findByFriendCode(String code) async {
    return await _db
        .from('profiles')
        .select('id,display_name,friend_code,level,rank')
        .eq('friend_code', code.trim().toUpperCase())
        .maybeSingle();
  }

  Future<void> sendFriendRequest(String friendId) async {
    final me = _db.auth.currentUser!.id;
    if (me == friendId) throw Exception('Нельзя добавить самого себя');
    await _db
        .from('friendships')
        .insert({'user_id': me, 'friend_id': friendId, 'status': 'pending'});
  }

  Future<void> acceptFriendRequest(String fromId) async {
    final me = _db.auth.currentUser!.id;
    await _db
        .from('friendships')
        .update({'status': 'accepted'})
        .eq('user_id', fromId)
        .eq('friend_id', me);
  }

  Future<List<Map<String, dynamic>>> friendships() async {
    final me = _db.auth.currentUser!.id;
    return await _db
        .from('friendships')
        .select()
        .or('user_id.eq.$me,friend_id.eq.$me');
  }

  Future<List<Map<String, dynamic>>> pendingRequests() async {
    final me = _db.auth.currentUser!.id;
    return await _db
        .from('friendships')
        .select('user_id')
        .eq('friend_id', me)
        .eq('status', 'pending');
  }

  Future<List<Map<String, dynamic>>> weeklyLeaderboard(
      {int limit = 50, List<String>? userIds}) async {
    if (userIds != null && userIds.isEmpty) return [];
    if (userIds != null) {
      return await _db
          .from('weekly_leaderboard')
          .select()
          .inFilter('user_id', userIds)
          .order('weekly_xp', ascending: false)
          .limit(limit);
    }
    return await _db
        .from('weekly_leaderboard')
        .select()
        .order('weekly_xp', ascending: false)
        .limit(limit);
  }

  Future<List<Map<String, dynamic>>> xpHistory(String uid,
      {int days = 30}) async {
    final since =
        DateTime.now().subtract(Duration(days: days)).toUtc().toIso8601String();
    return await _db
        .from('xp_history')
        .select('id,amount,reason,created_at')
        .eq('user_id', uid)
        .gte('created_at', since)
        .order('created_at');
  }

  Future<List<Map<String, dynamic>>> achievements(String uid) async {
    final rows =
        await _db.from('achievements').select().order('sort_order');
    final unlockedRows = await _db
        .from('user_achievements')
        .select('achievement_code')
        .eq('user_id', uid);
    final unlocked =
        unlockedRows.map((r) => r['achievement_code'].toString()).toSet();
    return rows
        .map((r) => {
              ...Map<String, dynamic>.from(r),
              'unlocked': unlocked.contains(r['code'])
            })
        .toList();
  }

  Future<void> checkAchievements(String uid) async {
    await _db
        .rpc('check_and_unlock_achievements', params: {'p_user_id': uid});
  }

  // ── Challenges ──────────────────────────────────────────────

  Future<void> createChallenge({
    required String opponentId,
    required String type,
    required int targetValue,
    required int durationDays,
    String? title,
  }) async {
    final me = _db.auth.currentUser!.id;
    final now = DateTime.now().toUtc();
    await _db.from('challenges').insert({
      'creator_id': me,
      'opponent_id': opponentId,
      'type': type,
      'status': 'pending',
      'target_value': targetValue,
      'creator_progress': 0,
      'opponent_progress': 0,
      'starts_at': now.toIso8601String(),
      'ends_at': now.add(Duration(days: durationDays)).toIso8601String(),
      'title': title,
    });
  }

  Future<void> respondChallenge(String challengeId, bool accept) async {
    await _db.from('challenges').update({
      'status': accept ? 'active' : 'declined',
    }).eq('id', challengeId);
  }

  Future<List<Map<String, dynamic>>> myChallenges() async {
    final me = _db.auth.currentUser!.id;
    return await _db
        .from('challenges')
        .select()
        .or('creator_id.eq.$me,opponent_id.eq.$me')
        .order('created_at', ascending: false);
  }

  /// Bump progress on all active challenges for this user.
  Future<void> bumpChallengeProgress(
    String uid, {
    int xpDelta = 0,
    int workoutDelta = 0,
    int caloriesDelta = 0,
  }) async {
    final rows = await _db
        .from('challenges')
        .select()
        .eq('status', 'active')
        .or('creator_id.eq.$uid,opponent_id.eq.$uid');

    for (final row in rows) {
      final type = row['type'] as String;
      int delta = 0;
      if (type == 'xpRace') delta = xpDelta;
      if (type == 'workoutCount') delta = workoutDelta;
      if (type == 'calories') delta = caloriesDelta;
      // streak challenges are updated via touchActivityStreak separately
      if (delta == 0) continue;

      final isCreator = row['creator_id'] == uid;
      final field = isCreator ? 'creator_progress' : 'opponent_progress';
      final current = (row[field] as num?)?.toInt() ?? 0;
      final target = (row['target_value'] as num?)?.toInt() ?? 999999;
      final next = current + delta;

      final updates = <String, dynamic>{field: next};
      if (next >= target) {
        updates['status'] = 'completed';
        updates['winner_id'] = uid;
      }
      await _db.from('challenges').update(updates).eq('id', row['id']);
    }
  }
}
