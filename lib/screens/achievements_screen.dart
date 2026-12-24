import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme/app_theme.dart';
import '../providers/app_provider.dart';

class AchievementsScreen extends StatelessWidget {
  const AchievementsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final list = context.watch<AppProvider>().achievements;
    final unlocked = list.where((a) => a.isUnlocked).length;
    return Scaffold(
      appBar: AppBar(title: const Text('Достижения')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              'Всего достижений: $unlocked / ${list.length}',
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          ),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 0.85,
              ),
              itemCount: list.length,
              itemBuilder: (context, i) {
                final a = list[i];
                return Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: a.isUnlocked
                        ? AppColors.surfaceLight
                        : AppColors.surface.withOpacity(0.5),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: a.isUnlocked
                          ? AppColors.primary.withOpacity(0.4)
                          : AppColors.border,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        _icon(a.icon),
                        size: 28,
                        color: a.isUnlocked ? AppColors.xp : AppColors.textMuted,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        a.title,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: a.isUnlocked ? AppColors.textPrimary : AppColors.textMuted,
                        ),
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  IconData _icon(String name) {
    const map = {
      'directions_walk': Icons.directions_walk,
      'local_fire_department': Icons.local_fire_department,
      'fitness_center': Icons.fitness_center,
      'emoji_events': Icons.emoji_events,
      'military_tech': Icons.military_tech,
      'workspace_premium': Icons.workspace_premium,
      'directions_run': Icons.directions_run,
      'people': Icons.people,
    };
    return map[name] ?? Icons.star;
  }
}
