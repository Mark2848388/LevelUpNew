import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme/app_theme.dart';
import '../providers/app_provider.dart';

class LeaderboardScreen extends StatelessWidget {
  const LeaderboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final board = context.watch<AppProvider>().leaderboard;
    final me = context.watch<AppProvider>().user!;
    return Scaffold(
      appBar: AppBar(title: const Text('Лидерборд (Неделя)')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                _tab('Все', true),
                const SizedBox(width: 8),
                _tab('Друзья', false),
                const SizedBox(width: 8),
                _tab('Страна', false),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: board.length,
              itemBuilder: (context, i) {
                final u = board[i];
                final isMe = u.id == me.id;
                final place = i + 1;
                Color? medal;
                if (place == 1) medal = const Color(0xFFFFD700);
                if (place == 2) medal = const Color(0xFFC0C0C0);
                if (place == 3) medal = const Color(0xFFCD7F32);

                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: isMe ? AppColors.primary.withOpacity(0.12) : AppColors.surfaceLight,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isMe ? AppColors.primary.withOpacity(0.4) : AppColors.border,
                    ),
                  ),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 28,
                        child: medal != null
                            ? Icon(Icons.emoji_events, color: medal, size: 22)
                            : Text(
                                '$place',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textMuted,
                                ),
                                textAlign: TextAlign.center,
                              ),
                      ),
                      const SizedBox(width: 10),
                      CircleAvatar(
                        radius: 20,
                        backgroundColor: AppColors.primary.withOpacity(0.3),
                        child: Text(u.username[0].toUpperCase()),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          isMe ? 'Ты' : u.username,
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: isMe ? AppColors.primaryLight : null,
                          ),
                        ),
                      ),
                      Text(
                        '${u.totalXp} XP',
                        style: const TextStyle(
                          color: AppColors.xp,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          Container(
            padding: const EdgeInsets.all(16),
            color: AppColors.surface,
            child: Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: AppColors.primary.withOpacity(0.3),
                  child: Text(me.username[0]),
                ),
                const SizedBox(width: 12),
                const Text('Твоя позиция', style: TextStyle(color: AppColors.textSecondary)),
                const Spacer(),
                const Text('#2', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.primaryLight)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _tab(String label, bool selected) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: selected ? AppColors.primary : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: selected ? Colors.white : AppColors.textSecondary,
          fontWeight: FontWeight.w500,
          fontSize: 13,
        ),
      ),
    );
  }
}
