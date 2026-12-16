# План развития Personal AI Library

Обновлено: 2026-12-16. Рабочая ветка: `optimization`. Не изменять main напрямую. Без платных сервисов.

| ID | Задача | Приоритет | Статус |
|---|---|---|---|
| L01 | Проверить PR [#79](https://github.com/HOADF-Team/Personal-AI-Library/pull/79): восстановление установщика | Высокий | Закрыто — CI PASS, merged |
| L02 | Проверить PR [#78](https://github.com/HOADF-Team/Personal-AI-Library/pull/78): валидация защитных тестов | Высокий | Закрыто — CI PASS, merged |
| L03 | Аудит 32 навыков: дубли, выборочная загрузка, повторные проверки, краткие отчёты | Высокий | В работе |
| L04 | Сравнить базовый режим без навыков, v0.2.0 и оптимизированную версию на одинаковых задачах; качество, безопасность, токены, вызовы инструментов, время | Высокий | Ожидает |
| L05 | Рассмотреть AI Product Visuals, Product Infographics, AI Video Production, Creative Portfolio Workflow из [#80](https://github.com/HOADF-Team/Personal-AI-Library/issues/80); проверить пересечения, реализовать самостоятельные навыки или расширения | Средний | Ожидает |
| L06 | Полная регрессия, CI, проверка документации, совместимости и безопасности | Высокий | Ожидает |
| L07 | Ответить автору #80 после проверки; подготовить релиз при подтверждённой готовности | Средний | Ожидает |

## Критерии завершения
Для каждой задачи: анализ, исправление при необходимости, фактические тесты, повторная проверка, коммит, обновление статуса и ссылки на доказательства. Не считать статический анализ runtime-тестом. Не заявлять экономию без измерений. Если метрики недоступны, явно отметить ограничение. Не ослаблять защиту отдельно загружаемых навыков. Перед объединением проверить актуальность базы и CI. Версию релиза определить по фактическому объёму изменений. Публикация и действия с высоким воздействием — по правилам AGENTS.md.

## Проверки 2026-12-16
- L01: head `8e0d426c776f2de73316664b8dcdfe7b8c930ef9`, [CI](https://github.com/HOADF-Team/Personal-AI-Library/actions/runs/46680700016): 6/6 success. PR draft; проверить передачу путей с пробелами через Start-Process -ArgumentList.
- L02: head `af8a03b3977e34c883f3730208a29744484963aa`, [CI](https://github.com/HOADF-Team/Personal-AI-Library/actions/runs/46670013582): 6/6 success. case.get вызывается до проверки типа case; malformed fixture вызывает ошибку вместо явной проверки. CI проверяет структуру фикстур, не устойчивость модели.
- Объединение не выполнялось.

## Исправления
- L01: `aeec5a2a531250cdab3276004ef74d310aae0b73` — кавычки вокруг путей дочернего процесса. Повторный CI требуется.
- L02: `816598a7756fb3097e1bea7fdef4f049a7f0a8e2` — проверка типа до доступа к идентификатору, уникальность после валидации. Повторный CI требуется.

- Повторный CI L01: [6/6 PASS](https://github.com/HOADF-Team/Personal-AI-Library/actions/runs/49729882939).
- Повторный CI L02: [6/6 PASS](https://github.com/HOADF-Team/Personal-AI-Library/actions/runs/49729863430).
- L03 начата.
- L02 объединена с main: `b2ac771841bc5ac79b8cc653636991cad224df92`.
- L01 синхронизирована с main: `9a0f2162ac6ec27f14c4093f65f764ac64371520`; [CI 6/6 PASS](https://github.com/HOADF-Team/Personal-AI-Library/actions/runs/49733182325); объединена с main: `a9d94648008f67a0c631cd8885dd97c0ef286e16`. Защита ветки сохранена.

## L03 — оптимизация
- code-audit: 3928 → 3901 символов, `7379d422`.
- python-development: 3057 → 2978 символов, `10b24cd5`.
- devops-vps: 3098 → 3092 символов, `e913dbf5`.
- Общие блоки безопасности сохранены. Повторные проверки только при обоснованной необходимости. Тесты и измерения токенов ожидают; L03 не закрыта.

- connector-management: 3718 → 3240, `013b2c612`; устранены дубли подтверждений.
- github-connector: 2617 → 2773, `737645cd`; актуальная база и CI.
- huggingface-connector: 2519 → 2544, `f1bf2fac`; выборочное чтение.
- supabase-connector: 2838 → 2921, `c09439b`; исключён лишний SELECT 1.
- server-security: 10931 → 11028, `7e1895b`; повторное использование диагностики.
- Итого 8 навыков изменены, чистое сокращение 229 символов. Токены не измерены, CI не подтверждён.

- Ветка синхронизирована с main (`6c263597`); черновой [PR #81](https://github.com/HOADF-Team/Personal-AI-Library/pull/81).
- Проверены ещё 8 навыков: web-development (-64, `9c18bd6`), automation-vps (-72, `7337584`), telegram-bots (-42, `b769c40`), max-bots (-173, `cce552f`), github-portfolio (-48, `7b7f47c`), social-media (-40, `916eb21`); content-planning и crypto-research без изменений.
- Всего проверено 16/32, изменено 14, сокращение 668 символов. Финальный CI и оценка токенов ожидают.

- CI выявил отсутствие docs/ROADMAP.md в области лицензии; исправлены LICENSE-CONTENT и tests/test_license_scope.py (`bbaa7f5`, `2ccf4a0`). [Повторный CI](https://github.com/HOADF-Team/Personal-AI-Library/actions/runs/49735466579) успешен.
- Проверены ещё 8 навыков: crypto-market-analysis, trading-bot-audit, product-marketing, seo-audit, business-kwork изменены; crypto-futures-risk, marketing-copywriting, crypto-security оставлены без изменений. Всего проверено 24/32, изменено 19. Финальный CI и оценка токенов ожидают.

- Последние 8 навыков проверены: research-fact-checking, marketplace-listings, google-sheets, documents-office, product-images изменены; google-calendar-connector, canva-connector, chatgpt-space-connector без изменений. Всего 32/32 проверены, 24 изменены. L03: финальная регрессия ожидает; L04: измерения не выполнены.

- Итоговый CI для `ee8c7a4123c41df335158f029ba7043ace65330e`: [run 49736284377](https://github.com/HOADF-Team/Personal-AI-Library/actions/runs/49736284377), 6/6 success (Python 3.9/3.12/3.14, Windows validation, оба PowerShell). Структурная регрессия пройдена; поведенческая оценка ИИ и расход токенов не измерены. PR остаётся черновиком.
