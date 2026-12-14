# Тесты, инструменты, CI, версии

Английская версия: [testing.md](testing.md) (она основная, эта — копия).

Статус: ACTIVE. Команды проверок перед каждым пушем — в `CLAUDE.md`. Как проверять по уровням и что
запускать для какой системы — [../testing/TESTING_GUIDE.md](../testing/TESTING_GUIDE_RU.md); покрытие и
нестабильные проверки — [../testing/TEST_COVERAGE.md](../testing/TEST_COVERAGE_RU.md); задания CI —
[../testing/CI_PIPELINE.md](../testing/CI_PIPELINE_RU.md).

## Что где

| Область | Страница | Что в ней |
|---|---|---|
| Какую проверку запускать, как её читать, как добавить тест | [TESTING_GUIDE.md](../testing/TESTING_GUIDE_RU.md) | уровни, таблица по системам, файлы тестов (`tests/`) и их пределы, подводные камни тестов, `tools/` |
| Что покрыто, что только руками, нестабильные проверки | [TEST_COVERAGE.md](../testing/TEST_COVERAGE_RU.md) | слои, системы и цели, таблица нестабильных |
| Конвейер, релизы, безопасность CI | [CI_PIPELINE.md](../testing/CI_PIPELINE_RU.md) | задания, прогоны `main` и PR, версия `<этап>.<PR>` и строки «Что нового» |

## Коротко

- Перед каждым пушем: пять быстрых команд из `CLAUDE.md`; затем только то, до чего доходит изменение (таблица в руководстве).
- Тесты живут в `tests/` (`run_tests.gd` + `unit/<тема>_test.gd`, сценовые тесты `save_test`, `progress_test`,
  `frame_test`, `server_test`, `browser_smoke.mjs`); `tests/run_all.sh` запускает их бок о бок.
- Инструменты (линт, валидатор, отчёты, скриншоты, генераторы картинок) — в `tools/`; список — в руководстве.
- CI — `.github/workflows/build.yml`; каждое зелёное слияние в `main` делает релиз `v<этап>.<PR>`.
- В каждом PR есть строки `Что нового [вид]: …` и `What's new [kind]: …`.

**Подробнее.** `plan/architecture/testing-tools.md` (замысел; раздел «Сейчас есть» — текущее).
