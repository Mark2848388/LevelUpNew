# LevelUp

**Планировщик жизни, привычек и личных целей с ИИ-помощником.**

LevelUp помогает организовать повседневные дела, формировать полезные привычки и двигаться к личным целям.

## Возможности

- Планировщик задач по дням и времени.
- Приоритеты, заметки и локальные напоминания.
- Привычки, ежедневные отметки и серии выполнения.
- Личные цели с отслеживанием прогресса.
- XP, уровни и ранги за регулярность.
- Итоги дня и помощь в планировании через LevelUp AI.
- Локальное сохранение данных и опциональная авторизация через Supabase.

## Запуск

```bash
flutter pub get
flutter run
```

## Cloudflare Worker

ИИ использует OpenAI-совместимый endpoint:

`https://throbbing-grass-315c.claudebote8.workers.dev/v1/chat/completions`

Ключи Groq/OpenRouter хранятся только в Secrets Cloudflare Worker, не в приложении.
Endpoint и модель можно переопределить через `LEVELUP_WORKER_URL` и `LEVELUP_AI_MODEL`.

## Supabase

Для авторизации задайте Secrets `SUPABASE_URL` и `SUPABASE_PUBLISHABLE_KEY` (или `SUPABASE_ANON_KEY`).
Без Supabase доступен локальный демо-режим.
