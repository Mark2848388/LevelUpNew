import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../life/life_store.dart';
import '../providers/app_provider.dart';
import '../theme/app_theme.dart';

class StatisticsScreen extends StatelessWidget {
  const StatisticsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final life = context.watch<LifeStore>();
    final now = DateTime.now();
    final tasks = life.tasksFor(now);
    final doneTasks = tasks.where((e) => e.isDone).length;
    final habits = app.habits;
    final doneHabits = habits.where((e) => e.isCompletedToday).length;
    final week = List.generate(7, (i) {
      final day = DateTime(now.year, now.month, now.day).subtract(Duration(days: 6-i));
      return habits.fold<int>(0, (sum, habit) => sum + habit.completedDates.where((date) =>
        date.year == day.year && date.month == day.month && date.day == day.day).length);
    });
    final weekTotal = week.fold<int>(0, (a,b) => a+b);
    final completedTasks = life.tasks.where((e) => e.isDone).length;
    final completedGoals = life.goals.where((e) => e.progress >= 1).length;
    return Scaffold(
      appBar: AppBar(title: const Text('Статистика')),
      body: ListView(padding: const EdgeInsets.all(18), children: [
        Row(children: [
          Expanded(child: _metric('Всего XP', (app.user?.totalXp ?? 0).toString(), Icons.bolt)),
          const SizedBox(width: 10),
          Expanded(child: _metric('Лучшая серия', (app.user?.streakDays ?? 0).toString() + ' дн.', Icons.local_fire_department)),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(child: _metric('Задачи выполнены', completedTasks.toString(), Icons.task_alt)),
          const SizedBox(width: 10),
          Expanded(child: _metric('Цели достигнуты', completedGoals.toString() + ' / ' + life.goals.length.toString(), Icons.flag_outlined)),
        ]),
        const SizedBox(height: 22),
        _panel('Сегодня', Row(children: [
          Expanded(child: _donut('Задачи', doneTasks, tasks.length)),
          Expanded(child: _donut('Привычки', doneHabits, habits.length)),
        ])),
        const SizedBox(height: 14),
        _panel('Привычки за 7 дней', Column(children: [
          SizedBox(height: 150, child: BarChart(BarChartData(
            minY: 0,
            maxY: (week.fold<int>(0, (a,b) => a>b?a:b) + 1).toDouble(),
            borderData: FlBorderData(show: false),
            gridData: const FlGridData(show: false),
            titlesData: FlTitlesData(
              topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, getTitlesWidget: (value, meta) {
                final i = value.toInt();
                if (i < 0 || i > 6) return const SizedBox.shrink();
                final day = now.subtract(Duration(days: 6-i));
                return Padding(padding: const EdgeInsets.only(top: 8), child: Text(
                  ['Пн','Вт','Ср','Чт','Пт','Сб','Вс'][day.weekday-1],
                  style: const TextStyle(color: AppColors.textMuted, fontSize: 10)));
              })),
            ),
            barGroups: List.generate(7, (i) => BarChartGroupData(x: i, barRods: [
              BarChartRodData(toY: week[i].toDouble(), width: 15, borderRadius: BorderRadius.circular(5), color: AppColors.primaryLight),
            ])),
          ))),
          Align(alignment: Alignment.centerLeft, child: Text('Отметок за неделю: ' + weekTotal.toString(), style: const TextStyle(color: AppColors.textSecondary))),
        ])),
      ]),
    );
  }

  Widget _donut(String label, int done, int total) {
    final rest = (total-done).clamp(0,total);
    return Column(children: [
      SizedBox(height: 132, child: Stack(alignment: Alignment.center, children: [
        PieChart(PieChartData(startDegreeOffset: -90, centerSpaceRadius: 34, sectionsSpace: 3, sections: [
          if (done > 0) PieChartSectionData(value: done.toDouble(), color: AppColors.primaryLight, radius: 15, showTitle: false),
          if (rest > 0) PieChartSectionData(value: rest.toDouble(), color: AppColors.surfaceLight, radius: 15, showTitle: false),
          if (total == 0) PieChartSectionData(value: 1, color: AppColors.surfaceLight, radius: 15, showTitle: false),
        ])),
        Text(done.toString() + '/' + total.toString(), style: const TextStyle(fontWeight: FontWeight.w800)),
      ])),
      Text(label, style: const TextStyle(color: AppColors.textSecondary, fontWeight: FontWeight.w600)),
    ]);
  }

  Widget _metric(String label, String value, IconData icon) => Container(
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.border)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(icon, color: AppColors.primaryLight, size: 19), const SizedBox(height: 8),
      Text(value, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w900)),
      Text(label, style: const TextStyle(color: AppColors.textMuted, fontSize: 11)),
    ]),
  );

  Widget _panel(String title, Widget child) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(18), border: Border.all(color: AppColors.border)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
      const SizedBox(height: 12), child,
    ]),
  );
}
