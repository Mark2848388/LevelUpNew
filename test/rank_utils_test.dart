import 'package:flutter_test/flutter_test.dart';
import 'package:levelup/life/life_models.dart';

void main() {
  test('goal progress is bounded between zero and one', () {
    const goal = LifeGoal(id: 'g1', title: 'Накопить', target: 100, current: 25);
    expect(goal.progress, 0.25);
    const complete = LifeGoal(id: 'g2', title: 'Готово', target: 10, current: 20);
    expect(complete.progress, 1);
  });

  test('task survives JSON round trip', () {
    final task = LifeTask(
      id: 't1',
      title: 'Тренировка',
      scheduledAt: DateTime(2026, 12, 24, 18, 30),
      priority: 2,
      isDone: true,
    );
    final restored = LifeTask.fromJson(task.toJson());
    expect(restored.id, task.id);
    expect(restored.title, task.title);
    expect(restored.scheduledAt, task.scheduledAt);
    expect(restored.priority, 2);
    expect(restored.isDone, isTrue);
  });
}
