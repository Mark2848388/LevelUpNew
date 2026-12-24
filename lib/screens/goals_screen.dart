import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../life/life_store.dart';
import '../life/life_models.dart';
import '../theme/app_theme.dart';

class GoalsScreen extends StatelessWidget {
  const GoalsScreen({super.key});

  Future<void> _addGoal(BuildContext context) async {
    final title = TextEditingController();
    final target = TextEditingController();
    final unit = TextEditingController();

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: AppColors.surface,
          title: const Text('Новая цель'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: title,
                onChanged: (_) => setDialogState(() {}),
                decoration: const InputDecoration(labelText: 'Название цели'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: target,
                onChanged: (_) => setDialogState(() {}),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Нужный результат'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: unit,
                decoration: const InputDecoration(labelText: 'Единица измерения'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Отмена'),
            ),
            FilledButton(
              onPressed: title.text.trim().isEmpty ||
                      (double.tryParse(target.text.replaceAll(',', '.')) ?? 0) <= 0
                  ? null
                  : () => Navigator.pop(dialogContext, true),
              child: const Text('Создать'),
            ),
          ],
        ),
      ),
    );

    if (saved == true && context.mounted) {
      await context.read<LifeStore>().addGoal(
        title: title.text,
        target: double.parse(target.text.replaceAll(',', '.')),
        unit: unit.text,
      );
    }
    title.dispose();
    target.dispose();
    unit.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final goals = context.watch<LifeStore>().goals;
    return Scaffold(
      appBar: AppBar(title: const Text('Мои цели')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _addGoal(context),
        icon: const Icon(Icons.add),
        label: const Text('Цель'),
      ),
      body: goals.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.flag_outlined, size: 42, color: AppColors.textMuted),
                    SizedBox(height: 12),
                    Text('Пока нет целей', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                    SizedBox(height: 6),
                    Text(
                      'Создай цель и отслеживай, как приближаешься к результату.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.textMuted),
                    ),
                  ],
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 100),
              children: goals.map((goal) => _goalCard(context, goal)).toList(),
            ),
    );
  }

  Widget _goalCard(BuildContext context, LifeGoal goal) => Dismissible(
        key: ValueKey(goal.id),
        direction: DismissDirection.endToStart,
        background: Container(
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.only(right: 18),
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: AppColors.danger.withOpacity(.18),
            borderRadius: BorderRadius.circular(18),
          ),
          child: const Icon(Icons.delete_outline, color: AppColors.danger),
        ),
        onDismissed: (_) => context.read<LifeStore>().deleteGoal(goal.id),
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: Text(goal.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800))),
                  Text('${(goal.progress * 100).round()}%', style: const TextStyle(color: AppColors.primaryLight, fontWeight: FontWeight.w800)),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: goal.progress,
                  minHeight: 8,
                  backgroundColor: AppColors.surfaceLight,
                  valueColor: const AlwaysStoppedAnimation(AppColors.primaryLight),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '${goal.current.toStringAsFixed(1)} / ${goal.target.toStringAsFixed(1)} ${goal.unit}',
                style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
              ),
              Slider(
                value: goal.current.clamp(0, goal.target).toDouble(),
                min: 0,
                max: goal.target,
                onChanged: (value) => context.read<LifeStore>().updateGoalProgress(goal.id, value),
              ),
            ],
          ),
        ),
      );
}
