import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../life/life_models.dart';

class AiPlannerService {
  static const String _endpoint = String.fromEnvironment(
    'LEVELUP_WORKER_URL',
    defaultValue: 'https://throbbing-grass-315c.claudebote8.workers.dev/v1/chat/completions',
  );
  static const String _model = String.fromEnvironment(
    'LEVELUP_AI_MODEL',
    defaultValue: 'openai/gpt-oss-120b',
  );

  Future<String> createDayPlan(DateTime day, List<LifeTask> tasks) async {
    final taskLines = tasks.isEmpty
        ? 'На этот день задач пока нет.'
        : tasks.map((task) {
            final time = '${task.scheduledAt.hour.toString().padLeft(2, '0')}:${task.scheduledAt.minute.toString().padLeft(2, '0')}';
            return '- $time | ${task.title} | приоритет ${task.priority} | ${task.isDone ? 'выполнено' : 'не выполнено'}';
          }).join('\n');

    return _ask(
      'Ты — практичный ИИ-планировщик LevelUp. Составь реалистичный план дня на русском. '
      'Не добавляй вымышленные обязательства, оставляй перерывы, не перегружай расписание. '
      'Если длительность задач неизвестна, предложи примерные блоки и пометь их как оценку. '
      'Дата: ${day.toIso8601String().substring(0, 10)}. Задачи:\n$taskLines',
    );
  }

  Future<String> eveningReview({
    required DateTime day,
    required List<LifeTask> tasks,
    required int completedHabits,
    required int totalHabits,
  }) async {
    final completed = tasks.where((e) => e.isDone).length;
    final pending = tasks.where((e) => !e.isDone).map((e) => e.title).join(', ');
    return _ask(
      'Подведи короткие и поддерживающие итоги дня пользователя LevelUp на русском. '
      'Не выдумывай достижения и не осуждай. Дата: ${day.toIso8601String().substring(0, 10)}. '
      'Задач выполнено: $completed из ${tasks.length}. Незавершённые: ${pending.isEmpty ? 'нет' : pending}. '
      'Привычки: $completedHabits из $totalHabits. Дай 2-3 конкретных предложения на завтра.',
    );
  }

  Future<String> _ask(String prompt) async {
    try {
      final response = await http.post(
        Uri.parse(_endpoint),
        headers: const {'Content-Type': 'application/json', 'Accept': 'application/json', 'User-Agent': 'LevelUp/1.0 (Android)'},
        body: jsonEncode({
          'model': _model,
          'messages': [
            {'role': 'system', 'content': 'Ты — спокойный и конкретный помощник по планированию. Отвечай кратко, структурированно и без выдуманных фактов.'},
            {'role': 'user', 'content': prompt},
          ],
          'temperature': 0.4,
          'max_tokens': 900,
        }),
      ).timeout(const Duration(seconds: 45));

      Map<String, dynamic> payload;
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is! Map<String, dynamic>) throw const FormatException();
        payload = decoded;
      } catch (_) {
        throw Exception('ИИ вернул некорректный ответ. Попробуй позже.');
      }

      if (response.statusCode < 200 || response.statusCode >= 300) {
        final error = payload['error'];
        final message = error is Map ? error['message']?.toString() : error?.toString();
        throw Exception(message?.isNotEmpty == true
            ? 'Ошибка ИИ: $message'
            : 'ИИ временно недоступен (${response.statusCode}). Попробуй позже.');
      }

      final choices = payload['choices'];
      if (choices is! List || choices.isEmpty || choices.first is! Map) {
        throw Exception('ИИ вернул пустой ответ.');
      }
      final message = (choices.first as Map)['message'];
      if (message is Map) {
        final content = message['content'];
        if (content is String && content.trim().isNotEmpty) return content.trim();
        if (content is List) {
          final parts = content.whereType<Map>()
              .map((part) => part['text']?.toString() ?? '')
              .where((part) => part.trim().isNotEmpty);
          final joined = parts.join('\n').trim();
          if (joined.isNotEmpty) return joined;
        }
      }
      throw Exception('Не удалось прочитать ответ ИИ.');
    } on http.ClientException {\n      throw Exception('Не удаётся найти сервер Cloudflare Worker. Проверь адрес Worker и его домен workers.dev.');\n    } on TimeoutException {
      throw Exception('ИИ не ответил за 45 секунд. Проверь интернет и попробуй снова.');
    } catch (error) {
      if (error is Exception) rethrow;
      throw Exception('Не удалось связаться с ИИ. Проверь подключение к интернету.');
    }
  }
}
