import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../life/life_models.dart';
import '../services/notification_service.dart';

class LifeStore extends ChangeNotifier {
  static const _tasksKey = 'levelup.life.tasks.v1';
  static const _goalsKey = 'levelup.life.goals.v1';
  static const _moneyKey = 'levelup.life.money.v1';

  final _uuid = const Uuid();
  SharedPreferences? _prefs;
  List<LifeTask> _tasks = [];
  List<LifeGoal> _goals = [];
  List<MoneyEntry> _money = [];
  bool isReady = false;

  List<LifeTask> get tasks => List.unmodifiable(_tasks);
  List<LifeGoal> get goals => List.unmodifiable(_goals);
  List<MoneyEntry> get moneyEntries => List.unmodifiable(_money);

  Future<void> init() async {
    if (isReady) return;
    _prefs = await SharedPreferences.getInstance();
    _tasks = _decodeList(_prefs!.getString(_tasksKey), LifeTask.fromJson);
    _goals = _decodeList(_prefs!.getString(_goalsKey), LifeGoal.fromJson);
    _money = _decodeList(_prefs!.getString(_moneyKey), MoneyEntry.fromJson);
    isReady = true;
    notifyListeners();
  }

  Future<void> _ensureReady() async {
    if (!isReady) await init();
  }

  List<T> _decodeList<T>(String? raw, T Function(Map<String, dynamic>) factory) {
    if (raw == null || raw.isEmpty) return <T>[];
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(factory)
          .toList();
    } catch (_) {
      return <T>[];
    }
  }

  Future<void> _saveTasks() async {
    await _prefs?.setString(_tasksKey, jsonEncode(_tasks.map((e) => e.toJson()).toList()));
    notifyListeners();
  }

  Future<void> _saveGoals() async {
    await _prefs?.setString(_goalsKey, jsonEncode(_goals.map((e) => e.toJson()).toList()));
    notifyListeners();
  }

  List<LifeTask> tasksFor(DateTime date) {
    return _tasks.where((task) =>
      task.scheduledAt.year == date.year &&
      task.scheduledAt.month == date.month &&
      task.scheduledAt.day == date.day
    ).toList()..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
  }

  int completedTasksFor(DateTime date) => tasksFor(date).where((e) => e.isDone).length;

  Future<void> addTask({
    required String title,
    String notes = '',
    required DateTime scheduledAt,
    DateTime? reminderAt,
    int priority = 1,
  }) async {
    await _ensureReady();
    final task = LifeTask(
      id: _uuid.v4(),
      title: title.trim(),
      notes: notes.trim(),
      scheduledAt: scheduledAt,
      reminderAt: reminderAt,
      priority: priority,
    );
    _tasks.add(task);
    await _saveTasks();
    if (reminderAt != null) {
      try {
        await NotificationService.schedule(
          id: task.id.hashCode & 0x7fffffff,
          title: 'LevelUp · Напоминание',
          body: task.title,
          at: reminderAt,
        );
      } catch (_) {
        // A reminder failure must never prevent the task from being saved.
      }
    }
  }

  Future<void> toggleTask(String id) async {
    await _ensureReady();
    final index = _tasks.indexWhere((e) => e.id == id);
    if (index < 0) return;
    final task = _tasks[index];
    final updated = task.copyWith(isDone: !task.isDone);
    _tasks[index] = updated;
    await _saveTasks();
    try {
      if (updated.isDone) {
        await NotificationService.cancel(id.hashCode & 0x7fffffff);
      } else if (updated.reminderAt != null) {
        await NotificationService.schedule(
          id: id.hashCode & 0x7fffffff,
          title: 'LevelUp · Напоминание',
          body: updated.title,
          at: updated.reminderAt!,
        );
      }
    } catch (_) {
      // Keep task state even when the platform notification plugin is unavailable.
    }
  }

  Future<void> deleteTask(String id) async {
    await _ensureReady();
    _tasks.removeWhere((e) => e.id == id);
    await _saveTasks();
    try {
      await NotificationService.cancel(id.hashCode & 0x7fffffff);
    } catch (_) {
      // Deletion is already persisted; notification cleanup is best effort.
    }
  }

  Future<void> addGoal({
    required String title,
    required double target,
    String unit = '',
    DateTime? deadline,
  }) async {
    await _ensureReady();
    _goals.add(LifeGoal(
      id: _uuid.v4(),
      title: title.trim(),
      target: target,
      unit: unit.trim(),
      deadline: deadline,
    ));
    await _saveGoals();
  }

  Future<void> updateGoalProgress(String id, double value) async {
    await _ensureReady();
    final index = _goals.indexWhere((e) => e.id == id);
    if (index < 0) return;
    _goals[index] = _goals[index].copyWith(current: value.clamp(0, _goals[index].target).toDouble());
    await _saveGoals();
  }

  Future<void> deleteGoal(String id) async {
    await _ensureReady();
    _goals.removeWhere((e) => e.id == id);
    await _saveGoals();
  }

}
