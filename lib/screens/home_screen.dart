import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../life/life_store.dart';
import '../life/life_models.dart';
import '../providers/app_provider.dart';
import '../services/ai_planner_service.dart';
import '../theme/app_theme.dart';
import '../widgets/xp_bar.dart';
import 'habits_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _reviewLoading = false;

  Future<void> _showEveningReview(
    BuildContext context,
    AppProvider app,
    LifeStore life,
  ) async {
    setState(() => _reviewLoading = true);
    try {
      final now = DateTime.now();
      final tasks = life.tasksFor(now);
      final answer = await AiPlannerService().eveningReview(
        day: now,
        tasks: tasks,
        completedHabits: app.completedHabitsToday,
        totalHabits: app.habits.length,
      );
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          backgroundColor: AppColors.surface,
          title: const Text('Итоги дня'),
          content: SingleChildScrollView(child: SelectableText(answer)),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Закрыть')),
          ],
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.toString().replaceFirst('Exception: ', ''))),
      );
    } finally {
      if (mounted) setState(() => _reviewLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final life = context.watch<LifeStore>();
    final user = app.user;
    if (user == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final today = DateTime.now();
    final tasks = life.tasksFor(today);
    final done = tasks.where((e) => e.isDone).length;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 28),
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 23,
                  backgroundColor: AppColors.primary.withOpacity(.22),
                  child: Text(
                    user.username.isEmpty ? 'L' : user.username[0].toUpperCase(),
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(_greeting(), style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
                    Text(user.username, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                  ]),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF7844FF), Color(0xFF39216F)],
                ),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  const Icon(Icons.military_tech, color: Color(0xFFFFD166), size: 25),
                  const SizedBox(width: 8),
                  Text(user.rank.toUpperCase(), style: const TextStyle(color: Color(0xFFFFD166), fontWeight: FontWeight.w800, letterSpacing: 1.1)),
                  const Spacer(),
                  Text('LEVEL ${user.level}', style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.w700)),
                ]),
                const SizedBox(height: 16),
                Text('${user.totalXp} XP', style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900)),
                const SizedBox(height: 4),
                Text('Ещё ${(user.xpToNext - user.xp).clamp(0, user.xpToNext)} XP до следующего уровня', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                const SizedBox(height: 12),
                XpBar(current: user.xp, max: user.xpToNext),
              ]),
            ),
            const SizedBox(height: 14),
            Row(children: [
              Expanded(child: _statCard(Icons.local_fire_department, '${user.streakDays}', 'дней подряд', AppColors.streak)),
              const SizedBox(width: 9),
              Expanded(child: _statCard(Icons.check_circle_outline, '$done/${tasks.length}', 'задач сегодня', AppColors.success)),
            ]),
            const SizedBox(height: 22),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              const Text('Быстрый доступ', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              Text(DateFormat('dd.MM').format(today), style: const TextStyle(color: AppColors.textMuted)),
            ]),
            const SizedBox(height: 10),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 9,
              crossAxisSpacing: 9,
              childAspectRatio: 2.45,
              children: [
                _action(context, Icons.calendar_month, 'План дня', () => Navigator.pushNamed(context, '/planner'), AppColors.primaryLight),
                _action(context, Icons.flag_outlined, 'Мои цели', () => Navigator.pushNamed(context, '/goals'), AppColors.xp),
              ],
            ),
            const SizedBox(height: 22),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              const Text('Задачи на сегодня', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              TextButton(onPressed: () => Navigator.pushNamed(context, '/planner'), child: const Text('Все задачи')),
            ]),
            if (tasks.isEmpty)
              _emptyCard(Icons.event_note, 'План пока пуст', 'Добавь задачи, чтобы собрать свой день.')
            else
              ...tasks.take(3).map((task) => _taskRow(context, task)),
            const SizedBox(height: 20),
            _summaryCard(
              title: 'Привычки',
              subtitle: '${app.completedHabitsToday} из ${app.habits.length} выполнено сегодня',
              icon: Icons.bolt,
              color: AppColors.success,
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const HabitsScreen())),
            ),
            const SizedBox(height: 10),
            _summaryCard(
              title: 'Личные цели',
              subtitle: life.goals.isEmpty ? 'Добавь первую цель' : 'Активных целей: ${life.goals.length}',
              icon: Icons.flag,
              color: AppColors.xp,
              onTap: () => Navigator.pushNamed(context, '/goals'),
            ),
            const SizedBox(height: 18),
            OutlinedButton.icon(
              onPressed: _reviewLoading ? null : () => _showEveningReview(context, app, life),
              icon: _reviewLoading
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.auto_awesome),
              label: const Text('Подвести итоги дня с ИИ'),
              style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(50)),
            ),
          ],
        ),
      ),
    );
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Доброе утро';
    if (hour < 18) return 'Хорошего дня';
    return 'Добрый вечер';
  }

  Widget _statCard(IconData icon, String value, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 13),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.border)),
      child: Column(children: [
        Icon(icon, color: color, size: 19),
        const SizedBox(height: 7),
        Text(value, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
        Text(label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 10, color: AppColors.textMuted)),
      ]),
    );
  }

  Widget _action(BuildContext context, IconData icon, String title, VoidCallback onTap, Color color) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(15),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(15), border: Border.all(color: AppColors.border)),
        child: Row(children: [
          Icon(icon, color: color, size: 19),
          const SizedBox(width: 8),
          Flexible(child: Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12))),
        ]),
      ),
    );
  }

  Widget _taskRow(BuildContext context, LifeTask task) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.border)),
      child: ListTile(
        dense: true,
        leading: Checkbox(
          value: task.isDone,
          onChanged: (_) => context.read<LifeStore>().toggleTask(task.id),
          activeColor: AppColors.success,
        ),
        title: Text(task.title, style: TextStyle(fontWeight: FontWeight.w600, decoration: task.isDone ? TextDecoration.lineThrough : null, color: task.isDone ? AppColors.textMuted : AppColors.textPrimary)),
        trailing: Text(DateFormat('HH:mm').format(task.scheduledAt), style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
      ),
    );
  }

  Widget _emptyCard(IconData icon, String title, String subtitle) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.border)),
      child: Row(children: [
        Icon(icon, color: AppColors.textMuted, size: 28),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
          Text(subtitle, style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
        ])),
      ]),
    );
  }

  Widget _summaryCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.border)),
        child: Row(children: [
          CircleAvatar(backgroundColor: color.withOpacity(.14), child: Icon(icon, color: color)),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 3),
            Text(subtitle, style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
          ])),
          const Icon(Icons.chevron_right, color: AppColors.textMuted),
        ]),
      ),
    );
  }
}
