import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/friend_model.dart';
import '../providers/app_provider.dart';
import '../services/friends_service.dart';
import '../services/supabase_service.dart';
import '../theme/app_theme.dart';

class FriendsScreen extends StatefulWidget {
  const FriendsScreen({super.key});

  @override
  State<FriendsScreen> createState() => _FriendsScreenState();
}

class _FriendsScreenState extends State<FriendsScreen> {
  final _service = FriendsService();
  bool _loading = true;
  bool _remote = false;
  String? _friendCode;
  String? _error;
  List<FriendProfile> _friends = [];
  List<FriendRequest> _requests = [];
  List<FriendProfile> _leaderboard = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    final canUseRemote = SupabaseService.isReady &&
        SupabaseService.client?.auth.currentUser != null;
    if (!canUseRemote) {
      setState(() {
        _remote = false;
        _loading = false;
      });
      return;
    }
    try {
      final code = await _service.myFriendCode();
      final friends = await _service.loadFriends();
      final requests = await _service.loadIncomingRequests();
      final leaderboard = await _service.loadLeaderboard();
      if (!mounted) return;
      setState(() {
        _remote = true;
        _friendCode = code;
        _friends = friends;
        _requests = requests;
        _leaderboard = leaderboard;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _remote = true;
        _error = error.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  Future<void> _addFriend() async {
    if (!_remote) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Добавление друзей доступно после подключения аккаунта Supabase.')),
      );
      return;
    }
    final controller = TextEditingController();
    final code = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Добавить друга'),
        content: TextField(
          controller: controller,
          textCapitalization: TextCapitalization.characters,
          decoration: const InputDecoration(labelText: 'Код друга'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Отмена')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, controller.text.trim()), child: const Text('Найти')),
        ],
      ),
    );
    controller.dispose();
    if (code == null || code.isEmpty || !mounted) return;

    try {
      final profile = await _service.findByCode(code);
      if (profile == null) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Пользователь с таким кодом не найден.')));
        return;
      }
      final confirm = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          backgroundColor: AppColors.surface,
          title: const Text('Отправить запрос?'),
          content: Text('Добавить ' + profile.displayName + ' · уровень ' + profile.level.toString() + '?'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Отмена')),
            FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Отправить')),
          ],
        ),
      );
      if (confirm != true) return;
      await _service.sendRequest(profile.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Запрос отправлен.')));
      await _load();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.toString().replaceFirst('Exception: ', ''))),
      );
    }
  }

  Future<void> _accept(FriendRequest request) async {
    try {
      await _service.acceptRequest(request.id);
      await _load();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  String _rankLabel(String rank) {
    const labels = {
      'bronze': 'Бронза',
      'silver': 'Серебро',
      'gold': 'Золото',
      'platinum': 'Платина',
      'diamond': 'Алмаз',
      'master': 'Мастер',
      'grandmaster': 'Грандмастер',
    };
    return labels[rank.toLowerCase()] ?? rank;
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Друзья'),
          actions: [
            IconButton(onPressed: _loading ? null : _load, icon: const Icon(Icons.refresh), tooltip: 'Обновить'),
            IconButton(onPressed: _addFriend, icon: const Icon(Icons.person_add_alt_1), tooltip: 'Добавить друга'),
          ],
          bottom: const TabBar(tabs: [
            Tab(text: 'Друзья'),
            Tab(text: 'Запросы'),
            Tab(text: 'Рейтинг'),
          ]),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : TabBarView(children: [
                _friendsTab(app.friends),
                _requestsTab(),
                _leaderboardTab(app.leaderboard),
              ]),
      ),
    );
  }

  Widget _friendsTab(List<dynamic> demoFriends) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (_remote && _friendCode != null) _friendCodeCard(_friendCode!),
        if (!_remote) _demoBanner(),
        if (_error != null) _errorCard(_error!),
        Row(children: [
          const Expanded(child: Text('Мои друзья', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800))),
          Text(_remote ? _friends.length.toString() : demoFriends.length.toString() + ' примеров',
              style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
        ]),
        const SizedBox(height: 12),
        if (_remote && _friends.isEmpty)
          _emptyState(Icons.people_outline, 'Пока нет друзей', 'Поделись своим кодом или добавь друга по его коду.')
        else if (_remote)
          ..._friends.map(_friendCard)
        else
          ...demoFriends.map(_demoFriendCard),
        const SizedBox(height: 16),
        if (_remote)
          FilledButton.icon(onPressed: _addFriend, icon: const Icon(Icons.person_add_alt_1), label: const Text('Добавить по коду')),
      ],
    );
  }

  Widget _friendCodeCard(String code) {
    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFF713BFF), Color(0xFF342064)]),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(children: [
        const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Твой код LevelUp', style: TextStyle(color: Colors.white70, fontSize: 12)),
          SizedBox(height: 5),
          Text('Поделись им с друзьями', style: TextStyle(fontWeight: FontWeight.w700)),
        ])),
        SelectableText(code, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, letterSpacing: 1.4)),
        IconButton(
          onPressed: () {
            Clipboard.setData(ClipboardData(text: code));
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Код скопирован.')));
          },
          icon: const Icon(Icons.copy, color: Colors.white),
        ),
      ]),
    );
  }

  Widget _demoBanner() => Container(
    margin: const EdgeInsets.only(bottom: 16),
    padding: const EdgeInsets.all(13),
    decoration: BoxDecoration(color: AppColors.primary.withOpacity(.12), borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.primary.withOpacity(.3))),
    child: const Row(children: [
      Icon(Icons.info_outline, color: AppColors.primaryLight),
      SizedBox(width: 10),
      Expanded(child: Text('Демо-режим: ниже показаны примеры профилей. Для настоящих запросов, кодов и синхронизации нужен активный аккаунт.', style: TextStyle(fontSize: 11, color: AppColors.textSecondary))),
    ]),
  );

  Widget _errorCard(String error) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(color: AppColors.danger.withOpacity(.1), borderRadius: BorderRadius.circular(12)),
    child: Text(error, style: const TextStyle(color: AppColors.danger, fontSize: 12)),
  );

  Widget _friendCard(FriendProfile friend) => Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.border)),
    child: Row(children: [
      _avatar(friend.displayName, friend.isOnline),
      const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(friend.displayName, style: const TextStyle(fontWeight: FontWeight.w800)),
        Text('Уровень ' + friend.level.toString() + ' · ' + _rankLabel(friend.rank), style: const TextStyle(color: AppColors.textMuted, fontSize: 11)),
        const SizedBox(height: 4),
        Text(friend.totalXp.toString() + ' XP всего · ' + friend.weeklyXp.toString() + ' XP за неделю', style: const TextStyle(color: AppColors.textSecondary, fontSize: 11)),
      ])),
      if (friend.currentStreak > 0)
        Column(children: [
          const Icon(Icons.local_fire_department, color: AppColors.streak, size: 18),
          Text(friend.currentStreak.toString(), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
        ]),
    ]),
  );

  Widget _demoFriendCard(dynamic friend) => Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.border)),
    child: Row(children: [
      _avatar(friend.username, friend.isOnline),
      const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(friend.username, style: const TextStyle(fontWeight: FontWeight.w800)),
        Text('Уровень ' + friend.level.toString() + ' · ' + friend.rank, style: const TextStyle(color: AppColors.textMuted, fontSize: 11)),
      ])),
      Text(friend.totalXp.toString() + ' XP', style: const TextStyle(color: AppColors.xp, fontWeight: FontWeight.w800)),
    ]),
  );

  Widget _requestsTab() {
    if (!_remote) return _emptyState(Icons.mark_email_unread_outlined, 'Запросов пока нет', 'В демо-режиме запросы не отправляются.');
    if (_error != null) return _errorCard(_error!);
    if (_requests.isEmpty) return _emptyState(Icons.mark_email_unread_outlined, 'Нет новых запросов', 'Когда кто-то добавит тебя, запрос появится здесь.');
    return ListView(
      padding: const EdgeInsets.all(16),
      children: _requests.map((request) => Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.border)),
        child: Row(children: [
          _avatar(request.profile.displayName, request.profile.isOnline),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(request.profile.displayName, style: const TextStyle(fontWeight: FontWeight.w800)),
            Text('Уровень ' + request.profile.level.toString() + ' · ' + _rankLabel(request.profile.rank), style: const TextStyle(color: AppColors.textMuted, fontSize: 11)),
          ])),
          IconButton(onPressed: () => _accept(request), icon: const Icon(Icons.check_circle, color: AppColors.success)),
        ]),
      )).toList(),
    );
  }

  Widget _leaderboardTab(List<dynamic> demoLeaderboard) {
    if (!_remote) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _demoBanner(),
          const Text('Пример рейтинга', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          ...demoLeaderboard.asMap().entries.map((entry) => _demoRankCard(entry.key, entry.value)),
        ],
      );
    }
    if (_error != null) return _errorCard(_error!);
    if (_leaderboard.isEmpty) return _emptyState(Icons.leaderboard_outlined, 'Рейтинг появится позже', 'Добавь друзей, чтобы сравнивать недельный прогресс.');
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text('Недельный рейтинг', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
        const SizedBox(height: 12),
        ..._leaderboard.asMap().entries.map((entry) => _rankCard(entry.key, entry.value)),
      ],
    );
  }

  Widget _rankCard(int index, FriendProfile friend) => Container(
    margin: const EdgeInsets.only(bottom: 9),
    padding: const EdgeInsets.all(13),
    decoration: BoxDecoration(
      color: index == 0 ? AppColors.xp.withOpacity(.09) : AppColors.surface,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: index == 0 ? AppColors.xp.withOpacity(.4) : AppColors.border),
    ),
    child: Row(children: [
      SizedBox(width: 28, child: Text('#' + (index + 1).toString(), style: TextStyle(fontWeight: FontWeight.w900, color: index == 0 ? AppColors.xp : AppColors.textMuted))),
      _avatar(friend.displayName, friend.isOnline, radius: 18),
      const SizedBox(width: 10),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(friend.displayName, style: const TextStyle(fontWeight: FontWeight.w700)),
        Text('Уровень ' + friend.level.toString(), style: const TextStyle(color: AppColors.textMuted, fontSize: 11)),
      ])),
      Text(friend.weeklyXp.toString() + ' XP', style: const TextStyle(color: AppColors.xp, fontWeight: FontWeight.w900)),
    ]),
  );

  Widget _demoRankCard(int index, dynamic friend) => Container(
    margin: const EdgeInsets.only(bottom: 9),
    padding: const EdgeInsets.all(13),
    decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.border)),
    child: Row(children: [
      SizedBox(width: 28, child: Text('#' + (index + 1).toString(), style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.textMuted))),
      _avatar(friend.username, friend.isOnline, radius: 18),
      const SizedBox(width: 10),
      Expanded(child: Text(friend.username, style: const TextStyle(fontWeight: FontWeight.w700))),
      Text(friend.totalXp.toString() + ' XP', style: const TextStyle(color: AppColors.xp, fontWeight: FontWeight.w900)),
    ]),
  );

  Widget _avatar(String name, bool online, {double radius = 22}) => Stack(
    children: [
      CircleAvatar(
        radius: radius,
        backgroundColor: AppColors.primary.withOpacity(.2),
        child: Text(name.isEmpty ? 'L' : name[0].toUpperCase(), style: const TextStyle(fontWeight: FontWeight.w900)),
      ),
      if (online)
        Positioned(
          right: 0,
          bottom: 0,
          child: Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: AppColors.success, shape: BoxShape.circle, border: Border.all(color: AppColors.surface, width: 2)),
          ),
        ),
    ],
  );

  Widget _emptyState(IconData icon, String title, String subtitle) => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 42, color: AppColors.textMuted),
        const SizedBox(height: 12),
        Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
        const SizedBox(height: 5),
        Text(subtitle, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
      ]),
    ),
  );
}
