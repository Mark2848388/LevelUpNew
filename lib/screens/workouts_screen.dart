import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/workout_model.dart';
import '../providers/app_provider.dart';
import '../theme/app_theme.dart';
import 'add_workout_screen.dart';

class WorkoutsScreen extends StatefulWidget {
  const WorkoutsScreen({super.key});

  @override
  State<WorkoutsScreen> createState() => _WorkoutsScreenState();
}

class _WorkoutsScreenState extends State<WorkoutsScreen> {
  String _filter = 'Все';

  static const _filters = [
    'Все', 'Силовые', 'Кардио', 'Гибкость',
    'Единоборства', 'Командные', 'Игровые',
  ];

  IconData _iconFromName(String name) {
    const map = {
      'fitness_center': Icons.fitness_center,
      'directions_run': Icons.directions_run,
      'pool': Icons.pool,
      'terrain': Icons.terrain,
      'directions_bike': Icons.directions_bike,
      'self_improvement': Icons.self_improvement,
      'sports_basketball': Icons.sports_basketball,
      'sports_soccer': Icons.sports_soccer,
      'sports_mma': Icons.sports_mma,
      'whatshot': Icons.whatshot,
      'accessibility_new': Icons.accessibility_new,
      'accessibility': Icons.accessibility,
      'rowing': Icons.rowing,
      'sports_tennis': Icons.sports_tennis,
      'sports_gymnastics': Icons.sports_gymnastics,
      'directions_walk': Icons.directions_walk,
      'sports_kabaddi': Icons.sports_kabaddi,
      'sports_volleyball': Icons.sports_volleyball,
      'hiking': Icons.hiking,
      'music_note': Icons.music_note,
    };
    return map[name] ?? Icons.fitness_center;
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('LevelUp Sport'),
          bottom: const TabBar(
            isScrollable: true,
            tabs: [
              Tab(text: 'Виды спорта'),
              Tab(text: 'Программы'),
              Tab(text: 'История'),
            ],
          ),
        ),
        body: TabBarView(children: [
          _catalogTab(),
          _programsTab(),
          _historyTab(),
        ]),
      ),
    );
  }

  Widget _catalogTab() {
    final filtered = _filter == 'Все'
        ? WorkoutCatalog.types
        : WorkoutCatalog.types.where((type) => type.category == _filter).toList();

    return Column(children: [
      SizedBox(
        height: 48,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          itemCount: _filters.length,
          separatorBuilder: (_, __) => const SizedBox(width: 7),
          itemBuilder: (context, index) {
            final filter = _filters[index];
            final selected = filter == _filter;
            return ChoiceChip(
              label: Text(filter),
              selected: selected,
              onSelected: (_) => setState(() => _filter = filter),
              selectedColor: AppColors.primary,
              backgroundColor: AppColors.surfaceLight,
              labelStyle: TextStyle(color: selected ? Colors.white : AppColors.textSecondary),
              side: BorderSide(color: selected ? AppColors.primary : AppColors.border),
            );
          },
        ),
      ),
      Expanded(
        child: GridView.builder(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.12,
          ),
          itemCount: filtered.length,
          itemBuilder: (context, index) {
            final type = filtered[index];
            return Material(
              color: AppColors.surfaceLight,
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => AddWorkoutScreen(type: type)),
                ),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(_iconFromName(type.icon), size: 31, color: AppColors.primaryLight),
                      const SizedBox(height: 10),
                      Text(type.name, textAlign: TextAlign.center, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 4),
                      Text(type.category, style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
                      const SizedBox(height: 5),
                      const Text('Запись и прогресс', style: TextStyle(fontSize: 11, color: AppColors.xp, fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    ]);
  }

  Widget _programsTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text('Готовые планы', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
        const SizedBox(height: 5),
        const Text('Выбери программу и используй её как основу. Нагрузку можно менять под себя.', style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
        const SizedBox(height: 14),
        ...WorkoutCatalog.programs.map(_programCard),
      ],
    );
  }

  Widget _programCard(WorkoutProgram program) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(18), border: Border.all(color: AppColors.border)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(program.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800))),
          const Icon(Icons.auto_awesome, color: AppColors.primaryLight),
        ]),
        const SizedBox(height: 7),
        Text(program.description, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
        const SizedBox(height: 12),
        Wrap(spacing: 7, runSpacing: 7, children: [
          _programTag(program.level),
          _programTag(program.frequency),
          _programTag('${program.exercises.length} упражнений'),
        ]),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () => _showProgram(program),
          icon: const Icon(Icons.play_arrow),
          label: const Text('Открыть программу'),
        ),
      ]),
    );
  }

  Widget _programTag(String text) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    decoration: BoxDecoration(color: AppColors.surfaceLight, borderRadius: BorderRadius.circular(20)),
    child: Text(text, style: const TextStyle(color: AppColors.textMuted, fontSize: 10)),
  );

  Future<void> _showProgram(WorkoutProgram program) async {
    final type = WorkoutCatalog.byId(program.typeId);
    if (type == null) return;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(child: Container(width: 42, height: 4, decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(8)))),
              const SizedBox(height: 18),
              Text(program.title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
              const SizedBox(height: 7),
              Text(program.description, style: const TextStyle(color: AppColors.textSecondary)),
              const SizedBox(height: 16),
              const Text('План упражнений', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              ...program.exercises.asMap().entries.map((entry) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(children: [
                  CircleAvatar(radius: 12, backgroundColor: AppColors.primary.withOpacity(.16), child: Text('${entry.key + 1}', style: const TextStyle(fontSize: 11, color: AppColors.primaryLight))),
                  const SizedBox(width: 10),
                  Expanded(child: Text(entry.value)),
                ]),
              )),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () {
                    Navigator.pop(sheetContext);
                    Navigator.of(this.context).push(MaterialPageRoute(
                      builder: (_) => AddWorkoutScreen(type: type, initialExercises: program.exercises),
                    ));
                  },
                  icon: const Icon(Icons.play_arrow),
                  label: const Text('Начать тренировку'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _historyTab() {
    final workouts = context.watch<AppProvider>().workouts;
    if (workouts.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(28),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.history, size: 42, color: AppColors.textMuted),
            SizedBox(height: 10),
            Text('История пока пуста', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
            SizedBox(height: 5),
            Text('После первой тренировки здесь появятся записи и личные рекорды.', textAlign: TextAlign.center, style: TextStyle(color: AppColors.textMuted)),
          ]),
        ),
      );
    }

    final records = <String, double>{};
    for (final workout in workouts) {
      for (final exercise in workout.exercises) {
        for (final set in exercise.sets) {
          if (set.weight > (records[exercise.name] ?? 0)) records[exercise.name] = set.weight;
        }
      }
    }
    final sortedRecords = records.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final ordered = workouts.toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (sortedRecords.isNotEmpty) ...[
          const Text('Личные рекорды по весу', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          SizedBox(
            height: 90,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: sortedRecords.take(8).length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final record = sortedRecords[index];
                return Container(
                  width: 145,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.border)),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(record.key, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.textMuted, fontSize: 11)),
                    const Spacer(),
                    Text('${record.value.toStringAsFixed(1)} кг', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: AppColors.xp)),
                  ]),
                );
              },
            ),
          ),
          const SizedBox(height: 20),
        ],
        const Text('Последние тренировки', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        ...ordered.map(_workoutCard),
      ],
    );
  }

  Widget _workoutCard(WorkoutModel workout) {
    final setCount = workout.exercises.fold<int>(0, (sum, e) => sum + e.sets.length);
    final volume = workout.exercises.fold<double>(
      0,
      (sum, exercise) => sum + exercise.sets.fold<double>(0, (sub, set) => sub + set.weight * set.reps),
    );
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.border)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(workout.typeName, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15))),
          Text('+${workout.xpEarned} XP', style: const TextStyle(color: AppColors.xp, fontWeight: FontWeight.w800)),
        ]),
        const SizedBox(height: 5),
        Text(DateFormat('dd.MM.yyyy · HH:mm').format(workout.createdAt), style: const TextStyle(color: AppColors.textMuted, fontSize: 11)),
        const SizedBox(height: 10),
        Wrap(spacing: 12, runSpacing: 6, children: [
          _metric(Icons.timer_outlined, '${workout.durationMinutes} мин'),
          if (workout.calories != null) _metric(Icons.local_fire_department, '${workout.calories} ккал'),
          if (workout.distanceKm != null) _metric(Icons.route, '${workout.distanceKm!.toStringAsFixed(1)} км'),
          if (setCount > 0) _metric(Icons.fitness_center, '$setCount подходов'),
          if (volume > 0) _metric(Icons.monitor_weight_outlined, '${volume.toStringAsFixed(0)} кг объём'),
        ]),
        if (workout.exercises.isNotEmpty) ...[
          const SizedBox(height: 10),
          Text(workout.exercises.map((e) => e.name).join(' · '), style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
        ],
        if (workout.notes != null && workout.notes!.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(workout.notes!, style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
        ],
      ]),
    );
  }

  Widget _metric(IconData icon, String text) => Row(mainAxisSize: MainAxisSize.min, children: [
    Icon(icon, size: 14, color: AppColors.textMuted),
    const SizedBox(width: 4),
    Text(text, style: const TextStyle(color: AppColors.textSecondary, fontSize: 11)),
  ]);
}
