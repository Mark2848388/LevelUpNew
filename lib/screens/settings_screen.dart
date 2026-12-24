import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../theme/app_theme.dart';
import '../providers/app_provider.dart';
import 'achievements_screen.dart';
import 'notes_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final user = app.user!;
    final initial = user.username.isEmpty ? 'L' : user.username[0].toUpperCase();

    return Scaffold(
      appBar: AppBar(title: const Text('Профиль')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Center(
            child: Column(children: [
              CircleAvatar(
                radius: 40,
                backgroundColor: AppColors.primary.withOpacity(.3),
                child: Text(initial, style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold)),
              ),
              const SizedBox(height: 12),
              Text(user.username, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
              Text('Уровень ' + user.level.toString() + ' · ' + user.rank, style: const TextStyle(color: AppColors.textSecondary)),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.border)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    const Text('Опыт', style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
                    const Spacer(),
                    Text(user.xp.toString() + ' / ' + user.xpToNext.toString() + ' XP', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
                  ]),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: user.progress,
                      minHeight: 8,
                      backgroundColor: AppColors.surfaceLight,
                      valueColor: const AlwaysStoppedAnimation(AppColors.primaryLight),
                    ),
                  ),
                ]),
              ),
            ]),
          ),
          const SizedBox(height: 18),
          Row(children: [
            Expanded(child: _stat('Всего XP', user.totalXp.toString(), Icons.bolt)),
            const SizedBox(width: 8),
            Expanded(child: _stat('Серия', user.streakDays.toString() + ' дн.', Icons.local_fire_department)),
          ]),
          const SizedBox(height: 24),
          _section('Прогресс'),
          _tile(Icons.emoji_events_outlined, 'Достижения', onTap: () {
            Navigator.push(context, MaterialPageRoute(builder: (_) => const AchievementsScreen()));
          }),
          _tile(Icons.notes_outlined, 'Заметки', onTap: () {
            Navigator.push(context, MaterialPageRoute(builder: (_) => const NotesScreen()));
          }),
          const SizedBox(height: 12),
          _section('Приложение'),
          const ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.notifications_outlined, color: AppColors.textSecondary),
            title: Text('Напоминания'),
            subtitle: Text('Настраиваются при создании задач в разделе «Планы».'),
          ),
          const ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.palette_outlined, color: AppColors.textSecondary),
            title: Text('Тема оформления'),
            trailing: Text('Тёмная', style: TextStyle(color: AppColors.textMuted, fontSize: 13)),
          ),
          const ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.language, color: AppColors.textSecondary),
            title: Text('Язык'),
            trailing: Text('Русский', style: TextStyle(color: AppColors.textMuted, fontSize: 13)),
          ),
          _tile(Icons.lock_outline, 'Конфиденциальность', onTap: () {
            _showInfo(context, 'Конфиденциальность',
                'Задачи, цели, привычки и локальная история сохраняются на устройстве. При подключённом аккаунте Supabase синхронизируются профиль и личный прогресс. Не добавляй в заметки пароли и другие секретные данные.');
          }),
          _tile(Icons.info_outline, 'О LevelUp', onTap: () {
            _showInfo(context, 'LevelUp', 'LevelUp — приложение для планирования, привычек и личных целей.');
          }),
          const SizedBox(height: 28),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () => context.read<AppProvider>().logout(),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.danger,
                side: const BorderSide(color: AppColors.danger),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: const Text('Выйти из аккаунта'),
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _infoCard(IconData icon, String text) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.border)),
    child: Row(children: [
      Icon(icon, color: AppColors.textMuted),
      const SizedBox(width: 10),
      Expanded(child: Text(text, style: const TextStyle(color: AppColors.textMuted, fontSize: 12))),
    ]),
  );

  Widget _stat(String label, String value, IconData icon) => Container(
    padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 8),
    decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.border)),
    child: Column(children: [
      Icon(icon, color: AppColors.primaryLight, size: 18),
      const SizedBox(height: 6),
      Text(value, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
      Text(label, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textMuted, fontSize: 10)),
    ]),
  );

  void _showInfo(BuildContext context, String title, String message) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text(title),
        content: Text(message),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Понятно'))],
      ),
    );
  }

  Widget _section(String title) => Padding(
    padding: const EdgeInsets.only(bottom: 8, top: 4),
    child: Text(title, style: const TextStyle(color: AppColors.textMuted, fontSize: 13, fontWeight: FontWeight.w600)),
  );

  Widget _tile(IconData icon, String title, {VoidCallback? onTap}) => ListTile(
    contentPadding: EdgeInsets.zero,
    leading: Icon(icon, color: AppColors.textSecondary),
    title: Text(title),
    trailing: const Icon(Icons.chevron_right, color: AppColors.textMuted),
    onTap: onTap,
  );
}
