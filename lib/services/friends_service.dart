import 'package:supabase_flutter/supabase_flutter.dart';

import 'supabase_service.dart';
import '../models/friend_model.dart';

class FriendsService {
  SupabaseClient get _db {
    final client = SupabaseService.client;
    if (!SupabaseService.isReady || client == null || client.auth.currentUser == null) {
      throw StateError('Для друзей нужен активный аккаунт LevelUp.');
    }
    return client;
  }

  String get _userId => _db.auth.currentUser!.id;

  Future<String> myFriendCode() async {
    final row = await _db
        .from('profiles')
        .select('friend_code')
        .eq('id', _userId)
        .single();
    final code = row['friend_code'] as String?;
    if (code == null || code.isEmpty) {
      throw StateError('Код друга ещё не создан для этого аккаунта.');
    }
    return code;
  }

  Future<FriendProfile?> findByCode(String code) async {
    final row = await _db
        .from('profiles')
        .select('id,display_name,friend_code,level,rank,total_xp,current_streak,last_active_at')
        .eq('friend_code', code.trim().toUpperCase())
        .maybeSingle();
    if (row == null || row['id'] == _userId) return null;
    return FriendProfile.fromJson(row);
  }

  Future<void> sendRequest(String friendId) async {
    if (friendId == _userId) {
      throw StateError('Нельзя добавить самого себя.');
    }
    final existing = await _db
        .from('friendships')
        .select('id,user_id,friend_id,status')
        .or('user_id.eq.$_userId,friend_id.eq.$_userId');
    for (final item in existing) {
      final samePair =
          (item['user_id'] == _userId && item['friend_id'] == friendId) ||
          (item['user_id'] == friendId && item['friend_id'] == _userId);
      if (samePair) {
        if (item['status'] == 'accepted') {
          throw StateError('Вы уже друзья.');
        }
        throw StateError('Запрос между вами уже существует.');
      }
    }
    await _db.from('friendships').insert({
      'user_id': _userId,
      'friend_id': friendId,
      'status': 'pending',
    });
  }

  Future<List<FriendProfile>> loadFriends() async {
    final relations = await _db
        .from('friendships')
        .select('user_id,friend_id')
        .or('user_id.eq.$_userId,friend_id.eq.$_userId')
        .eq('status', 'accepted');
    final ids = <String>{};
    for (final relation in relations) {
      final otherId = relation['user_id'] == _userId
          ? relation['friend_id'] as String
          : relation['user_id'] as String;
      ids.add(otherId);
    }
    if (ids.isEmpty) return [];
    return _profilesWithScores(ids.toList());
  }

  Future<List<FriendRequest>> loadIncomingRequests() async {
    final rows = await _db
        .from('friendships')
        .select('id,user_id,created_at')
        .eq('friend_id', _userId)
        .eq('status', 'pending')
        .order('created_at', ascending: false);
    if (rows.isEmpty) return [];
    final ids = rows.map((row) => row['user_id'] as String).toSet().toList();
    final profiles = await _profilesWithScores(ids);
    final byId = {for (final profile in profiles) profile.id: profile};
    return rows.where((row) => byId.containsKey(row['user_id'])).map((row) {
      return FriendRequest(
        id: row['id'] as String,
        profile: byId[row['user_id'] as String]!,
        createdAt: DateTime.tryParse(row['created_at'].toString()) ?? DateTime.now(),
      );
    }).toList();
  }

  Future<void> acceptRequest(String requestId) async {
    await _db
        .from('friendships')
        .update({'status': 'accepted'})
        .eq('id', requestId)
        .eq('friend_id', _userId);
  }

  Future<List<FriendProfile>> loadLeaderboard() async {
    final friends = await loadFriends();
    final ids = <String>{_userId, ...friends.map((e) => e.id)};
    return _profilesWithScores(ids.toList());
  }

  Future<List<FriendProfile>> _profilesWithScores(List<String> ids) async {
    if (ids.isEmpty) return [];
    final profiles = await _db
        .from('profiles')
        .select('id,display_name,friend_code,level,rank,total_xp,current_streak,last_active_at')
        .inFilter('id', ids);
    Map<String, int> scores = {};
    try {
      final rows = await _db
          .from('weekly_leaderboard')
          .select('user_id,weekly_xp')
          .inFilter('user_id', ids);
      scores = {
        for (final row in rows)
          row['user_id'] as String: (row['weekly_xp'] as num?)?.toInt() ?? 0,
      };
    } catch (_) {
      // Weekly scores are optional; total XP and level still remain available.
    }
    return profiles
        .map((row) => FriendProfile.fromJson(row).withWeeklyXp(scores[row['id'] as String] ?? 0))
        .toList()
      ..sort((a, b) => b.weeklyXp.compareTo(a.weeklyXp));
  }
}
