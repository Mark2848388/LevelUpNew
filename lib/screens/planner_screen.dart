import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../life/life_store.dart';
import '../life/life_models.dart';
import '../services/ai_planner_service.dart';
import '../theme/app_theme.dart';

class PlannerScreen extends StatefulWidget {
  const PlannerScreen({super.key});

  @override
  State<PlannerScreen> createState() => _PlannerScreenState();
}

class _PlannerScreenState extends State<PlannerScreen> {
  DateTime _selectedDay = DateTime.now();
  bool _aiLoading = false;

  DateTime get _dayStart => DateTime(_selectedDay.year, _selectedDay.month, _selectedDay.day);

  Future<void> _addTask() async {
    final title = TextEditingController();
    final notes = TextEditingController();
    var date = _dayStart;
    var time = TimeOfDay.now();
    var priority = 1;
    var reminderEnabled = false;

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: AppColors.surface,
          title: const Text('Новая задача'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: title, autofocus: true, onChanged: (_) => setDialogState(() {}), decoration: const InputDecoration(labelText: 'Что нужно сделать?')),
                const SizedBox(height: 12),
                TextField(controller: notes, maxLines: 2, decoration: const InputDecoration(labelText: 'Заметка (необязательно)')),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: OutlinedButton.icon(
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: date,
                          firstDate: DateTime.now().subtract(const Duration(days: 365)),
                          lastDate: DateTime.now().add(const Duration(days: 730)),
                        );
                        if (picked != null) setDialogState(() => date = picked);
                      },
                      icon: const Icon(Icons.calendar_today_outlined, size: 16),
                      label: Text(DateFormat('dd.MM').format(date)),
                    )),
                    const SizedBox(width: 8),
                    Expanded(child: OutlinedButton.icon(
                      onPressed: () async {
                        final picked = await showTimePicker(context: context, initialTime: time);
                        if (picked != null) setDialogState(() => time = picked);
                      },
                      icon: const Icon(Icons.schedule, size: 16),
                      label: Text(time.format(context)),
                    )),
                  ],
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<int>(
                  value: priority,
                  decoration: const InputDecoration(labelText: 'Приоритет'),
                  items: const [
                    DropdownMenuItem(value: 0, child: Text('Низкий')),
                    DropdownMenuItem(value: 1, child: Text('Обычный')),
                    DropdownMenuItem(value: 2, child: Text('Высокий')),
                  ],
                  onChanged: (value) => setDialogState(() => priority = value ?? 1),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Напомнить об этом'),
                  value: reminderEnabled,
                  onChanged: (value) => setDialogState(() => reminderEnabled = value),
                ),
                if (reminderEnabled)
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text('Напоминание придёт в выбранное время задачи.', style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Отмена')),
            FilledButton(
              onPressed: title.text.trim().isEmpty ? null : () => Navigator.pop(dialogContext, true),
              child: const Text('Сохранить'),
            ),
          ],
        ),
      ),
    );

    if (result == true && mounted && title.text.trim().isNotEmpty) {
      final scheduledAt = DateTime(date.year, date.month, date.day, time.hour, time.minute);
      await context.read<LifeStore>().addTask(
        title: title.text,
        notes: notes.text,
        scheduledAt: scheduledAt,
        reminderAt: reminderEnabled ? scheduledAt : null,
        priority: priority,
      );
    }
    title.dispose();
    notes.dispose();
  }

  Future<void> _askAi(List<LifeTask> tasks) async {
    setState(() => _aiLoading = true);
    try {
      final answer = await AiPlannerService().createDayPlan(_selectedDay, tasks);
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          backgroundColor: AppColors.surface,
          title: const Text('План от LevelUp AI'),
          content: SingleChildScrollView(child: SelectableText(answer)),
          actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Закрыть'))],
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString().replaceFirst('Exception: ', ''))));
    } finally {
      if (mounted) setState(() => _aiLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<LifeStore>();
    final tasks = store.tasksFor(_selectedDay);
    final completed = tasks.where((e) => e.isDone).length;
    final weekStart = _selectedDay.subtract(Duration(days: _selectedDay.weekday - 1));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Планировщик'),
        actions: [
          IconButton(tooltip: 'Финансы', onPressed: () => Navigator.pushNamed(context, '/finance'), icon: const Icon(Icons.account_balance_wallet_outlined)),
          IconButton(tooltip: 'Цели', onPressed: () => Navigator.pushNamed(context, '/goals'), icon: const Icon(Icons.flag_outlined)),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addTask,
        icon: const Icon(Icons.add),
        label: const Text('Задача'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 100),
        children: [
          Row(children: [
            IconButton(onPressed: () => setState(() => _selectedDay = _selectedDay.subtract(const Duration(days: 7))), icon: const Icon(Icons.chevron_left)),
            Expanded(child: Text(DateFormat('MMMM yyyy').format(_selectedDay), style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w800))),
            IconButton(onPressed: () => setState(() => _selectedDay = _selectedDay.add(const Duration(days: 7))), icon: const Icon(Icons.chevron_right)),
          ]),
          const SizedBox(height: 14),
          SizedBox(
            height: 78,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: 7,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final day = DateTime(weekStart.year, weekStart.month, weekStart.day).add(Duration(days: index));
                final selected = day.year == _selectedDay.year && day.month == _selectedDay.month && day.day == _selectedDay.day;
                const labels = ['ПН', 'ВТ', 'СР', 'ЧТ', 'ПТ', 'СБ', 'ВС'];
                return InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () => setState(() => _selectedDay = day),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: 48,
                    decoration: BoxDecoration(
                      color: selected ? AppColors.primary : AppColors.surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: selected ? AppColors.primary : AppColors.border),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(labels[index], style: TextStyle(fontSize: 10, color: selected ? Colors.white70 : AppColors.textMuted)),
                        const SizedBox(height: 7),
                        Text('${day.day}', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: selected ? Colors.white : AppColors.textPrimary)),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFF713BFF), Color(0xFF362071)]),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('Прогресс дня', style: TextStyle(color: Colors.white70)),
                    const SizedBox(height: 6),
                    Text('$completed из ${tasks.length} задач', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: tasks.isEmpty ? 0 : completed / tasks.length,
                        minHeight: 7,
                        backgroundColor: Colors.white24,
                        valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFFB7FF6A)),
                      ),
                    ),
                  ]),
                ),
                const SizedBox(width: 14),
                IconButton.filledTonal(
                  onPressed: _aiLoading ? null : () => _askAi(tasks),
                  icon: _aiLoading
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.auto_awesome),
                  tooltip: 'Составить план с ИИ',
                  style: IconButton.styleFrom(backgroundColor: Colors.white.withOpacity(.16), foregroundColor: Colors.white),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Задачи', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
              Text('${tasks.length} всего', style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
            ],
          ),
          const SizedBox(height: 10),
          if (tasks.isEmpty)
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(18), border: Border.all(color: AppColors.border)),
              child: const Column(children: [
                Icon(Icons.event_available, size: 34, color: AppColors.textMuted),
                SizedBox(height: 10),
                Text('Пока нет задач', style: TextStyle(fontWeight: FontWeight.w700)),
                SizedBox(height: 4),
                Text('Добавь первое дело и собери план дня.', textAlign: TextAlign.center, style: TextStyle(color: AppColors.textMuted)),
              ]),
            )
          else
            ...tasks.map((task) => _taskTile(context, task)),
          const SizedBox(height: 22),
          const Text('Быстрый доступ', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: _shortcut(context, Icons.account_balance_wallet_outlined, 'Финансы', '/finance', AppColors.success)),
            const SizedBox(width: 10),
            Expanded(child: _shortcut(context, Icons.flag_outlined, 'Цели', '/goals', AppColors.xp)),
          ]),
        ],
      ),
    );
  }

  Widget _taskTile(BuildContext context, LifeTask task) {
    final color = task.priority == 2 ? AppColors.danger : task.priority == 0 ? AppColors.textMuted : AppColors.primaryLight;
    return Dismissible(
      key: ValueKey(task.id),
      direction: DismissDirection.endToStart,
      background: Container(
        margin: const EdgeInsets.only(bottom: 9),
        padding: const EdgeInsets.only(right: 18),
        alignment: Alignment.centerRight,
        decoration: BoxDecoration(color: AppColors.danger.withOpacity(.2), borderRadius: BorderRadius.circular(16)),
        child: const Icon(Icons.delete_outline, color: AppColors.danger),
      ),
      onDismissed: (_) => context.read<LifeStore>().deleteTask(task.id),
      child: Container(
        margin: const EdgeInsets.only(bottom: 9),
        decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.border)),
        child: ListTile(
          leading: Checkbox(
            value: task.isDone,
            activeColor: AppColors.success,
            onChanged: (_) => context.read<LifeStore>().toggleTask(task.id),
          ),
          title: Text(task.title, style: TextStyle(fontWeight: FontWeight.w600, decoration: task.isDone ? TextDecoration.lineThrough : null, color: task.isDone ? AppColors.textMuted : AppColors.textPrimary)),
          subtitle: Row(children: [
            Text(DateFormat('HH:mm').format(task.scheduledAt), style: const TextStyle(color: AppColors.textMuted)),
            if (task.reminderAt != null) ...[
              const SizedBox(width: 8),
              const Icon(Icons.notifications_active_outlined, size: 13, color: AppColors.primaryLight),
            ],
            const SizedBox(width: 8),
            Container(width: 6, height: 6, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
            const SizedBox(width: 4),
            Text(task.priority == 2 ? 'Высокий' : task.priority == 0 ? 'Низкий' : 'Обычный', style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
          ]),
          trailing: task.notes.isEmpty ? null : const Icon(Icons.notes, color: AppColors.textMuted, size: 18),
        ),
      ),
    );
  }

  Widget _shortcut(BuildContext context, IconData icon, String title, String route, Color color) {
    return InkWell(
      onTap: () => Navigator.pushNamed(context, route),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.border)),
        child: Row(children: [
          Icon(icon, color: color),
          const SizedBox(width: 8),
          Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        ]),
      ),
    );
  }
}
