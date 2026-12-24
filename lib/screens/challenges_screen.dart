import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme/app_theme.dart';
import '../providers/app_provider.dart';
import '../widgets/gradient_button.dart';

class ChallengesScreen extends StatelessWidget {
  const ChallengesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final challenges = context.watch<AppProvider>().challenges;
    return Scaffold(
      appBar: AppBar(title: const Text('Челленджи')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              _tab('Активные (1)', true),
              const SizedBox(width: 8),
              _tab('Архив', false),
            ],
          ),
          const SizedBox(height: 20),
          ...challenges.map((c) {
            return Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.surfaceLight,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.emoji_events, color: AppColors.xp, size: 28),
                      const SizedBox(width: 12),
                      const Text('VS', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
                      const SizedBox(width: 12),
                      const Icon(Icons.emoji_events, color: AppColors.xp, size: 28),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    c.title,
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    c.description,
                    style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _player(c.challengerName, c.challengerXp),
                      const Text('VS', style: TextStyle(color: AppColors.textMuted)),
                      _player(c.opponentName, c.opponentXp),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Награда: ${c.rewardXp} XP',
                    style: const TextStyle(color: AppColors.xp, fontWeight: FontWeight.w600),
                  ),
                  Text(
                    'До конца: ${c.timeLeftText}',
                    style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
                  ),
                  const SizedBox(height: 14),
                  GradientButton(
                    text: c.isJoined ? 'Смотреть детали' : 'Присоединиться',
                    height: 46,
                    onPressed: () {},
                  ),
                ],
              ),
            );
          }),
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
      child: Text(label, style: TextStyle(color: selected ? Colors.white : AppColors.textSecondary, fontSize: 13)),
    );
  }

  Widget _player(String name, int xp) {
    return Column(
      children: [
        CircleAvatar(
          radius: 22,
          backgroundColor: AppColors.primary.withOpacity(0.3),
          child: Text(name[0]),
        ),
        const SizedBox(height: 6),
        Text(name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
        Text('$xp XP', style: const TextStyle(color: AppColors.xp, fontSize: 12)),
      ],
    );
  }
}
