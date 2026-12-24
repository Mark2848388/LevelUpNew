import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../theme/app_theme.dart';
import '../models/workout_model.dart';
import '../providers/app_provider.dart';
import '../widgets/gradient_button.dart';

class AddWorkoutScreen extends StatefulWidget {
  final WorkoutType type;
  final List<String> initialExercises;

  const AddWorkoutScreen({
    super.key,
    required this.type,
    this.initialExercises = const [],
  });

  @override
  State<AddWorkoutScreen> createState() => _AddWorkoutScreenState();
}

class _AddWorkoutScreenState extends State<AddWorkoutScreen> {
  int _hours = 0;
  int _minutes = 45;
  final _caloriesCtrl = TextEditingController();
  final _distanceCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  final List<WorkoutExercise> _exercises = [];
  String _difficulty = 'Средне';
  bool _saving = false;

  int get _duration => _hours * 60 + _minutes;
  int get _setCount => _exercises.fold<int>(0, (sum, e) => sum + e.sets.length);
  int get _xpPreview {
    final volume = _exercises.fold<double>(
      0,
      (sum, exercise) => sum + exercise.sets.fold<double>(
        0,
        (sub, set) => sub + set.weight * set.reps,
      ),
    );
    return _duration * 2 + _setCount * 5 + (volume / 100).round();
  }

  @override
  void initState() {
    super.initState();
    _exercises.addAll(widget.initialExercises.map((name) => WorkoutExercise(name: name)));
  }

  @override
  void dispose() {
    _caloriesCtrl.dispose();
    _distanceCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _addExercise() async {
    final name = TextEditingController();
    var group = 'Общее';
    const groups = ['Грудь', 'Спина', 'Ноги', 'Плечи', 'Руки', 'Пресс', 'Общее'];

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: AppColors.surface,
          title: const Text('Добавить упражнение'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: name,
                autofocus: true,
                onChanged: (_) => setDialogState(() {}),
                decoration: const InputDecoration(labelText: 'Название упражнения'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: group,
                decoration: const InputDecoration(labelText: 'Группа мышц'),
                items: groups.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                onChanged: (value) => setDialogState(() => group = value ?? 'Общее'),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Отмена')),
            FilledButton(
              onPressed: name.text.trim().isEmpty ? null : () => Navigator.pop(dialogContext, true),
              child: const Text('Добавить'),
            ),
          ],
        ),
      ),
    );

    if (saved == true && mounted && name.text.trim().isNotEmpty) {
      setState(() => _exercises.add(WorkoutExercise(name: name.text.trim(), muscleGroup: group)));
    }
    name.dispose();
  }

  Future<void> _addSet(int exerciseIndex) async {
    final reps = TextEditingController(text: '10');
    final weight = TextEditingController(text: '0');
    var rpe = 7;

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: AppColors.surface,
          title: const Text('Новый подход'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: reps,
                keyboardType: TextInputType.number,
                onChanged: (_) => setDialogState(() {}),
                decoration: const InputDecoration(labelText: 'Повторения (1–100)'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: weight,
                onChanged: (_) => setDialogState(() {}),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Вес (кг) — 0, если без веса'),
              ),
              const SizedBox(height: 12),
              Row(children: [
                const Expanded(child: Text('Усилие (RPE)', style: TextStyle(color: AppColors.textSecondary))),
                Text('$rpe/10', style: const TextStyle(fontWeight: FontWeight.w700)),
              ]),
              Slider(
                value: rpe.toDouble(),
                min: 1,
                max: 10,
                divisions: 9,
                onChanged: (value) => setDialogState(() => rpe = value.round()),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Отмена')),
            FilledButton(
              onPressed: (int.tryParse(reps.text) ?? 0) <= 0 || (int.tryParse(reps.text) ?? 0) > 100 ||
                      (double.tryParse(weight.text.replaceAll(',', '.')) ?? -1) < 0 ||
                      (double.tryParse(weight.text.replaceAll(',', '.')) ?? 501) > 500
                  ? null
                  : () => Navigator.pop(dialogContext, true),
              child: const Text('Сохранить подход'),
            ),
          ],
        ),
      ),
    );

    if (saved == true && mounted) {
      if (_exercises[exerciseIndex].sets.length >= 30 || _setCount >= 100) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Достигнут лимит подходов.')));
        reps.dispose();
        weight.dispose();
        return;
      }
      final set = WorkoutSet(
        reps: int.parse(reps.text),
        weight: double.parse(weight.text.replaceAll(',', '.')),
        rpe: rpe,
      );
      setState(() {
        final old = _exercises[exerciseIndex];
        _exercises[exerciseIndex] = WorkoutExercise(
          name: old.name,
          muscleGroup: old.muscleGroup,
          notes: old.notes,
          sets: [...old.sets, set],
        );
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Подход сохранён'),
          action: SnackBarAction(label: 'Отдых 90с', onPressed: _startRestTimer),
        ),
      );
    }
    reps.dispose();
    weight.dispose();
  }

  Future<void> _startRestTimer() async {
    var remaining = 90;
    Timer? timer;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          timer ??= Timer.periodic(const Duration(seconds: 1), (value) {
            if (remaining <= 1) {
              value.cancel();
              remaining = 0;
            } else {
              remaining--;
            }
            setDialogState(() {});
          });
          return AlertDialog(
            backgroundColor: AppColors.surface,
            title: const Text('Время отдыха'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '$remaining',
                  style: const TextStyle(fontSize: 56, fontWeight: FontWeight.w900, color: AppColors.primaryLight),
                ),
                const Text('секунд', style: TextStyle(color: AppColors.textMuted)),
                const SizedBox(height: 12),
                LinearProgressIndicator(value: 1 - remaining / 90, minHeight: 6),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: Text(remaining == 0 ? 'Готово' : 'Пропустить'),
              ),
            ],
          );
        },
      ),
    );
    timer?.cancel();
  }

  Future<void> _save() async {
    if (_saving || _duration <= 0) return;
    if (_duration > 360) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Максимальная длительность — 6 часов.')));
      return;
    }
    setState(() => _saving = true);
    try {
      final calories = int.tryParse(_caloriesCtrl.text.trim());
      final distance = double.tryParse(_distanceCtrl.text.replaceAll(',', '.'));
      await context.read<AppProvider>().addWorkout(
        type: widget.type,
        durationMinutes: _duration,
        calories: calories,
        distanceKm: distance,
        difficulty: _difficulty,
        exercises: List.unmodifiable(_exercises),
        notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('+' + _xpPreview.toString() + ' XP за ' + widget.type.name + '!'),
          backgroundColor: AppColors.primary,
        ),
      );
      Navigator.of(context).pop();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.toString().replaceFirst('Bad state: ', ''))),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isStrength = widget.type.category == 'Силовые' || widget.type.category == 'Единоборства';
    return Scaffold(
      appBar: AppBar(title: Text(widget.type.name)),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFF713BFF), Color(0xFF342064)]),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(children: [
              const Icon(Icons.timer_outlined, color: Colors.white, size: 28),
              const SizedBox(width: 12),
              const Expanded(child: Text('Запиши тренировку и отслеживай прогресс', style: TextStyle(fontWeight: FontWeight.w700))),
              Text('+$_xpPreview XP', style: const TextStyle(color: Color(0xFFFFD166), fontWeight: FontWeight.w900)),
            ]),
          ),
          const SizedBox(height: 22),
          const Text('Длительность', style: _labelStyle),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: _numberBox(
              value: _hours.toString().padLeft(2, '0'),
              label: 'ч',
              onMinus: () => setState(() => _hours = (_hours - 1).clamp(0, 9)),
              onPlus: () => setState(() => _hours = (_hours + 1).clamp(0, 6)),
            )),
            const Padding(padding: EdgeInsets.symmetric(horizontal: 8), child: Text(':', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold))),
            Expanded(child: _numberBox(
              value: _minutes.toString().padLeft(2, '0'),
              label: 'мин',
              onMinus: () => setState(() => _minutes = (_minutes - 5).clamp(0, 59)),
              onPlus: () => setState(() => _minutes = (_minutes + 5).clamp(0, 59)),
            )),
          ]),
          const SizedBox(height: 18),
          const Text('Дополнительные показатели', style: _labelStyle),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: TextField(
              controller: _caloriesCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Калории', suffixText: 'ккал'),
            )),
            const SizedBox(width: 10),
            Expanded(child: TextField(
              controller: _distanceCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Дистанция', suffixText: 'км'),
            )),
          ]),
          if (isStrength || _exercises.isNotEmpty) ...[
            const SizedBox(height: 24),
            Row(children: [
              const Expanded(child: Text('Упражнения и подходы', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800))),
              Text('${_exercises.length} упражн.', style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
            ]),
            const SizedBox(height: 10),
            if (_exercises.isEmpty)
              _emptyExercises()
            else
              ..._exercises.asMap().entries.map((entry) => _exerciseCard(entry.key, entry.value)),
            OutlinedButton.icon(
              onPressed: _addExercise,
              icon: const Icon(Icons.add),
              label: const Text('Добавить упражнение'),
            ),
          ],
          const SizedBox(height: 22),
          const Text('Сложность тренировки', style: _labelStyle),
          const SizedBox(height: 10),
          Row(
            children: ['Легко', 'Средне', 'Сложно'].map((value) {
              final selected = value == _difficulty;
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: ChoiceChip(
                    label: Center(child: Text(value)),
                    selected: selected,
                    onSelected: (_) => setState(() => _difficulty = value),
                    selectedColor: AppColors.primary,
                    backgroundColor: AppColors.surfaceLight,
                    labelStyle: TextStyle(color: selected ? Colors.white : AppColors.textSecondary),
                    side: BorderSide(color: selected ? AppColors.primary : AppColors.border),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 18),
          TextField(
            controller: _notesCtrl,
            maxLines: 3,
            decoration: const InputDecoration(labelText: 'Заметки к тренировке', hintText: 'Самочувствие, техника, что улучшить...'),
          ),
          const SizedBox(height: 28),
          GradientButton(text: 'Сохранить тренировку', onPressed: _save, isLoading: _saving),
          const SizedBox(height: 12),
          const Text(
            'Не гонись за весом и количеством повторений. Отмечай только то, что действительно выполнил.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textMuted, fontSize: 11),
          ),
          const SizedBox(height: 30),
        ],
      ),
    );
  }

  Widget _emptyExercises() => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.border)),
    child: const Text('Добавь упражнения, затем записывай каждый подход: вес, повторения и субъективную нагрузку.', style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
  );

  Widget _exerciseCard(int index, WorkoutExercise exercise) => Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.border)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(exercise.name, style: const TextStyle(fontWeight: FontWeight.w800)),
          Text(exercise.muscleGroup, style: const TextStyle(color: AppColors.textMuted, fontSize: 11)),
        ])),
        IconButton(onPressed: () => setState(() => _exercises.removeAt(index)), icon: const Icon(Icons.delete_outline, color: AppColors.textMuted)),
      ]),
      if (exercise.sets.isNotEmpty)
        ...exercise.sets.asMap().entries.map((entry) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(children: [
            Text('Подход ${entry.key + 1}', style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
            const Spacer(),
            Text('${entry.value.reps} повт.', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12)),
            const SizedBox(width: 12),
            Text('${entry.value.weight.toStringAsFixed(1)} кг', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12)),
            const SizedBox(width: 12),
            Text('RPE ${entry.value.rpe ?? '—'}', style: const TextStyle(color: AppColors.textMuted, fontSize: 11)),
            IconButton(
              visualDensity: VisualDensity.compact,
              onPressed: () => setState(() {
                final sets = [...exercise.sets]..removeAt(entry.key);
                _exercises[index] = WorkoutExercise(name: exercise.name, muscleGroup: exercise.muscleGroup, sets: sets, notes: exercise.notes);
              }),
              icon: const Icon(Icons.close, size: 16, color: AppColors.textMuted),
            ),
          ]),
        )),
      Align(
        alignment: Alignment.centerRight,
        child: TextButton.icon(
          onPressed: () => _addSet(index),
          icon: const Icon(Icons.add, size: 16),
          label: const Text('Подход'),
        ),
      ),
    ]),
  );

  static const _labelStyle = TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textSecondary);

  Widget _numberBox({
    required String value,
    required String label,
    required VoidCallback onMinus,
    required VoidCallback onPlus,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 7),
      decoration: BoxDecoration(color: AppColors.surfaceLight, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.border)),
      child: Column(children: [
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          IconButton(onPressed: onMinus, icon: const Icon(Icons.remove_circle_outline, size: 20), color: AppColors.textMuted),
          Text(value, style: const TextStyle(fontSize: 25, fontWeight: FontWeight.bold)),
          IconButton(onPressed: onPlus, icon: const Icon(Icons.add_circle_outline, size: 20), color: AppColors.primaryLight),
        ]),
        Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
      ]),
    );
  }
}
