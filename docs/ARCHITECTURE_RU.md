# Архитектура

Английская версия: [ARCHITECTURE.md](ARCHITECTURE.md) (она основная, эта — копия).

Статус: ACTIVE, сверено с кодом `main` 2026-11-14 (PR #581). Здесь только то, что есть; замыслы
(редактор, скрипты модов) — в библиотеке, `plan/architecture/`.

## Слои

```mermaid
graph TD
  client["src/client/ — картинка, ввод, звук, UI, сохранение на устройстве"]
  server["src/server/ — сторона сервера: персонаж игрока, его запросы и события"]
  net["src/shared/net/ — протокол: виды запросов, сообщения в байты"]
  game["src/shared/game/ — правила игры"]
  world["src/shared/world/ — мир, генератор, файлы мира"]
  content["src/shared/content/ — загрузчик модов и реестры"]
  data["content/ — данные и ассеты модов"]
  client -. только net/local_host.gd .-> server
  client --> net
  client --> game
  client --> world
  client --> content
  server --> net
  server --> game
  net --> content
  game --> world
  game -. protocol.gd .-> net
  game --> content
  world --> content
  content -. читает .-> data
```

- `src/shared/` — то, что крутит сервер. Он не загружает ничего из `src/client/` и `src/server/`: это
  проверяет `_test_layers` в `tests/unit/content_test.gd`, нарушение валит CI.
- Внутри `src/shared/`: `content/` не грузит других папок `src/`, `world/` грузит только `content/`,
  `net/` — только `content/`, `game/` — `content/`, `world/` и `net/protocol.gd` (табличка чистит текст
  `Protocol.clean_text`, PR #452). Это проверяет тот же `_test_layers` (запрета для `game/` в нём нет).
- `src/server/` грузит только `src/shared/`; клиент грузит `src/server/` только из
  `src/client/net/local_host.gd` — сервера внутри игры для одиночной (решение 153). Что клиент просит
  у правил, идёт запросами протокола через `game.net`; персонаж и мастерская игрока живут на сервере,
  клиент держит их копии по событиям сервера ([systems/network.md](systems/network_RU.md)).
- Папки `src/client/` грузятся в одном порядке: `common` ← `world` ← `view` ← `net` ← `game` ← `input` ←
  `audio` ← `ui` ← корень (`main.gd`, `settings.gd`); папка грузит только себя и папки перед собой. В `common/`
  лежат помощники, которые берёт каждая папка: стиль UI и рисунки значков (`ui_style.gd`, `ui_icons.gd`),
  вибрация телефона (`vibration.gd`, `thunder_shape.gd`), метки направлений звуков (`sound_marks.gd`); ничего
  другого из клиента она не грузит. Обратные рёбра, оставшиеся с установки порядка (`world/` берёт
  `view/pixel_view.gd`, `pixel_textures.gd`, `cave_layers.gd` и ещё несколько), перечислены в
  `CLIENT_BACK_EDGES` в `tests/unit/content_test.gd`: новое роняет тест, убранное уходит из списка.
- Скрипты подключаются константой `preload("res://…")` с полным путём, без `class_name`; базовый
  скрипт расширяется `extends "res://…"`. При переносе файла меняются только пути.
- Всё, что `main.gd` грузит через `preload`, компилируется при каждом старте до меню (это большая часть
  запуска, `start_times.gd`). Поэтому экраны, которые открывают не сразу, грузятся по пути при первом
  открытии: `load(CONST_PATH)` вместо `preload` (2026-11-01: настройки `hud.settings_menu()` и
  `main_menu.settings_menu()`, выбор и создание мира, «Присоединиться», «Создать сервер», сервер
  `local_host.gd`, план тестового мира: о нём спрашивают по `WorldStore.TEST_SEED`). Новый такой экран
  делается так же.

Граф по папкам из кода: [DEPENDENCIES.md](DEPENDENCIES_RU.md).

## Точки входа

| Вход | Что запускает |
|---|---|
| `scenes/main.tscn` (главная сцена в `project.godot`) | `src/client/main.gd` — игра |
| `godot --headless --path . -- --server [--port N] [--seed N \| --world <папка>]` (из сборки ПК — `Cloeverden.console.exe --headless -- --server`) | `scenes/server.tscn` со `src/server/server_main.gd` — сервер без окна ([systems/network.md](systems/network_RU.md)) |
| `godot --path . -- --join ws://host:port [--name X] [--bot]` | игра, сразу входящая на сервер; с `--bot` играет сама (`src/client/input/bot.gd`) |
| APK для Android (пресет `Android` в `export_presets.cfg`) | та же главная сцена; Android рисует через Vulkan (решение 188, [systems/android.md](systems/android_RU.md)) |
| `godot --headless --path . --script res://tests/<имя>.gd` | тесты, каждый `extends SceneTree` |
| `godot … --script res://tools/<имя>.gd` | инструменты: валидатор, скриншоты, карта, бенчмарки, генераторы ассетов |
| `python3 tools/<имя>.py` | версия сборки, патч web-сборки, рисовалки на Pillow, индекс документов |
| `.github/workflows/build.yml` | CI: линт, проверки, тесты, тест фризов, web-, ПК- и Android-экспорт, проверка в Chrome, публикация на Pages и в релиз GitHub на каждое слияние ([testing/CI_PIPELINE.md](testing/CI_PIPELINE_RU.md)) |

Тесты и инструменты запускают ту же сцену: создают `main.tscn`, ставят `main.skip_setup = true`
(без меню «Новый мир») и при необходимости `save_root` (свои сохранения).

## Main и модули

`main.gd` только собирает сцену и ведёт кадр; работа живёт в модулях. Это цепочка частей (`main_base.gd`
скрипты и поля ← `main_scene.gd` интерфейс, материалы и 3D-сцена ← `main_loading.gd` ход загрузки ←
`main_world.gd` меню и пути в мир ← `main_frame.gd` помощники кадра ← `main.gd` `_ready`, кадр, ввод); вызывающие
грузят `main.gd`. Клиентский модуль получает узел
Main как `game` (`Controls.new(self)`, `ChunkStreamer.new(self)`…) и через него видит соседей
(`game.world`, `game.clock`, `game.settings`). Общие (shared) модули Main не знают: им передают только
нужное (`Workshop.new(character, placed, rules)`). Правила над миром держит сеанс
(`src/shared/game/session.gd`): он делает `WorldActions`, `Storms`, `Wildfire` и `Wildlife`, принимает персонажей и
делает тик (каждый кадр узла сервера: в игре — кадр клиента, у сервера без окна — до 60 раз в секунду,
`FPS` в `src/server/server_main.gd`), и заказывает мир (генерация вокруг игроков в
бюджете, забывание дальних чанков); его крутит узел сервера `src/server/runner.gd` под корнем дерева,
раньше Main в каждом кадре ([systems/session.md](systems/session_RU.md)). Сеанс крутится на сервере внутри
игры; виды клиента читают
копии (`game.character`, `game.workshop`, `game.placed`, `game.clock`, `game.wildlife`), которые
`src/client/net/mirror.gd` кормит событиями протокола ([systems/network.md](systems/network_RU.md)).

Модуль спрашивает соседа на один шаг вглубь: `game.character.count(id)`, `game.settings.value("shadows")`,
`game.link.my_id()`, `game.hud.typing()`, но не через части соседа (`game.character.inventory.count`,
`game.hud.chat.typing`) и не через его закрытые поля (`game.controls._ray`); соседу, у которого такое спрашивают,
делают для этого маленькую функцию (аудит UI-4). `tools/lint.py` проверяет это в `src/client/`: `game.a.b` —
самое глубокое, кроме последнего шага сигнала или вектора (`game.land.changed.connect`,
`game.player.position.x`). Панель производительности — собственная у Main (`game.perf`, делается раньше любого
модуля и показывается HUD), так что модуль отмечает в ней свою работу с первого кадра.

### Порядок сборки

Main собирает игру по перечисленным фазам (`Phase` в `main_base.gd`); каждый шаг может пользоваться тем, что
сделали шаги до него, а `BUILT_BY` называет поля, которые делает каждая фаза, так что порядок проверяется, а не
только записан: `_reach` пишет в журнал ошибку о поле, которое всё ещё null, `missing(p)` их перечисляет, а
`save_test` проверяет, что фазы идут по порядку и ничего не пропущено. Модуль, который знает Main, берёт его в
конструкторе, `X.new(game)` (одна форма: виды, сделанные вместе со сценой, тоже); модулю, которому нужны лишь
некоторые части, дают их (`Workshop.new(character, placed, rules)`, `creatures.world`), но не Main.

| Фаза | Кто делает | Что делает |
|---|---|---|
| `MODULES` | `_ready`: `_make_input_and_settings` (связи, ввод, режимы стройки и фермы, прочитанные настройки), `_open_world_or_server` (звук, выбранные сохранение и мир, активированные его бандлы, сокет), `_make_game_modules` (правила, камера, стример чанков, небо, копии клиента, персонаж, сбор, руки, мастерская, маркеры, вьюпорт) | `perf`, `team`, `land`, `controls`, `settings`, `sound`, `save`, `view`, `chunks`, `sky`, `clock`, `placed`, `character`, `workshop`, `mirror`, ... |
| `UI` | `_build_ui` | `hud`, `death_screen`, `freeze_log`, ...; следом главное меню (`_build_menu`) |
| `WORLD` | `start_world` (или `_join_world` через сокет): генератор (`WorldGen` или `TestGround`) с картой материалов сохранения, мир и сеанс (звери, действия рук, бури; персонаж входит в него с мастерской), хост с узлом сервера под корнем дерева, затем `_build_scene` | `gen`, `world`, `actions`, `player`, `effects`, `creatures`, `others`, `plan_view`, ... |
| `PLAY` | кадр, когда место вокруг старта построено (`ready_to_play`) | `shaders` |

Фаза игры — `phase`; `phase_reached(p)` говорит модулю, который ждёт нужную. Узел, который делает сцена (`_build_scene`), работает только с `WORLD`, так что модули `MODULES`, `UI` и `WORLD` он спрашивает без проверки на null (`ice_view.gd`, `plan_view.gd`, `boats.gd`...); проверка остаётся для того, чего может и правда не быть: `host` и `session` через сокет, `bot`, `menu` без меню, `shaders` до `PLAY`, и поддельный Main юнит-теста.

Кадр: узел сервера (до Main): шаги сеанса — часы, персонажи и мастерские, звери, бури — и генерация
чанков в бюджете клиента; `_process` Main: пока мир не готов, достраиваются ближние чанки (затем спавн,
вещи, звери, прогрев шейдеров) → копия часов и небо → события тика (`host.flush`), тело игрока, ввод,
сбор, руки, `input` серверу → следы, автосохранение → срез уровней, меши чанков (за вычетом времени
генерации), крышки, бюджеты узлу на следующий кадр → карта крыши и миникарта → камера, прогрев, журнал
фризов → HUD и экран смерти; затем `auto_quality.update` («Качество → Авто», `src/client/ui/settings/auto_quality.gd`:
считает кадры в окнах по 5 с и сдвигает настройки графики на шаг вниз или вверх,
[systems/rendering.md](systems/rendering_RU.md)). Время каждого шага отмечается `perf.note` / `perf.add` (панель F3). Пауза
меню останавливает Main и шаги сеанса, но не узел: мир достраивается дальше (`_build_while_paused`).

## Как правила говорят с картинкой

- Правило получает того, кто действует, как `who` (на клиенте — `src/client/game/character.gd`: тело,
  руки, сумка, сообщения игроку) и спрашивает у него только нужное.
- Что изменилось, правило сообщает сигналами, клиент подключает к ним свои виды:
  `WorldActions.cell_changed` / `looks_changed` / `drops_changed` / `taken` → чанки и вещи на земле;
  `Placed.added` / `removed` / `lit_changed` / `fuel_changed` / `cell_changed` → `props.gd`, огни, чанки;
  `Wildlife.born` / `gone` / `stepped` → `creatures.gd`, следы, голоса; `Inventory.changed`,
  `Workshop.changed` / `made`, `Knowledge.learned`, `SkillSet.leveled`, `Clock.season_changed`,
  `Character.state_changed`
  → интерфейс и звук. На сервере к ним подключён `player_link.gd`, который шлёт события клиенту; копии
  на клиенте (`src/client/net/remote_*.gd`) отдают видам те же сигналы.
- Правила, которые хозяин задаёт всем (свободная стройка, износ, мгновенный крафт), правила читают из
  общего объекта `rules.gd`; в одиночной игре его заполняет `settings.gd`, у сервера — раздел `[rules]`
  его конфига (`src/server/config.gd`).
- `WorldActions` — цепочка частей по темам (`actions_base` ← `actions_gather` ← `actions_fight` ←
  `actions_water` ← `actions_dig` ← `actions_build` ← `actions_farm` ← `actions_nature` ← `actions_tame` ←
  `actions_boat`, решение 168): стройка по чертежу и режим стройки (`plans.gd`), огород и режим огорода
  (решение 169), природа, которая зарастает и расселяется в тёплые сезоны, приручение, плоты и лодки
  (`vessels.gd` хранит суда на воде, решение 178). Жесты и таблички тоже хранятся на сервере
  (`gestures.gd`, `placed.gd`, решение 183) и сообщаются другим в их записях `people` и событиях.
- Сигнал подключается методом, а не лямбдой с `self`: лямбда держит объект, и RefCounted не
  освобождается (см. `src/shared/game/character_base.gd`).

## Работа по кадрам

Ничего размером с карту или чанк не делается в одном кадре:
- генератор делает чанк в три стадии (`TERRAIN` → `PLANTED` → `SHAPED`), каждая заданием по ряду или
  дереву (`WorldGen.start` / `step`);
- меши чанков и растения строятся по столбцу ячеек (`ChunkMesher`, `Foliage`);
- генерацию крутит сеанс (`Session.make_chunks`) до кадра, меши — `chunk_streamer.gd` в бюджетах кадра
  за вычетом генерации (правки, затем дальние чанки, затем крышки);
- автосохранение снимает свой срез за кадр, а рабочий поток пишет файлы (`SaveWriter`; браузер: по файлу за
  кадр), миникарта красит по чанку, прогрев шейдеров — по шагу.

Нарушение ловит `tests/frame_test.gd`. Подробности бюджетов: `plan/architecture/performance.md`.

## Данные и контент

Код просит контент по роли (`Items.with_prop("workbench")`, `Plants.of_kind("ears")`,
`Mat.of_role("ore", …)`, `Biomes.tree(b, roll)`), а не по id; по id названы только записи ядра
(`Mat.GRASS`, `Placed.CAMPFIRE`). Реестры заполняют свои статические переменные при загрузке класса
и пересобираются `Mods.activate` / `refresh`. Подробно: [DATA_MODEL.md](DATA_MODEL_RU.md).

Текст игры: каждый текст для игрока — ключ `[…]` (решение 186); переводы лежат `lang/<код>.yaml` в моде и бандле, сервер
шлёт ключ или `Lang.line`, клиент переводит у себя (решение 183, [systems/lang.md](systems/lang_RU.md)). При
запуске из папки проекта `content_watch.gd` замечает изменённые файлы модов, а модуль `mod_reload.gd`
перечитывает реестры, картинки и звуки (решение 184, [systems/content.md](systems/content_RU.md)).

Файлы модов идут от сервера к игре (решение 189): `hello` несёт хеш файлов модов игры (`mod_files.gd`);
если он не серверный, сервер отказывает с `mods` и отдаёт свои файлы (`src/server/content_host.gd`); игра
берёт недостающие (`src/client/net/mod_fetch.gd`), хранит их по хешу в `user://mod_cache/` (`mod_cache.gd`,
сверх предела уходят самые старые) и играет с ними через `Content.serve`: каждый файл мода читается через
`Content` (`real`, `text`, `file_exists`…), никогда через `FileAccess`. На телефоне свои моды приходят из
zip (`src/client/ui/settings/mod_import.gd`).

## Интерфейс

Окна собираются из набора (`src/client/ui/kit/`: статичные части `kit.gd`, `window.gd`, `switch.gd`,
`choice_rows.gd`, `slot_strip.gd`, `fading_list.gd`, `two_tap.gd`, `shade.gd`) с общим стилем
`common/ui_style.gd`; новое окно делается из набора, а новая общая часть идёт в набор и в «Галерею интерфейса»
(«Тестирование → Отладка», `tests/unit/ui_test.gd`). Подробно: [systems/ui.md](systems/ui_RU.md).

## Проверка на сервере

Хозяин сервера может добавить ботов, за которых играет сам сервер (`src/server/server_bot.gd`, их шагает
`test_commands.gd`, «/test …» в чате), включить тестовый мод, проверяющий отправку файлов модов
(`test_mod.gd`), и запустить сервер для игровой проверки на срок (`playtest_host.gd`); собственный бот игры
(`--bot`) играет через сокет, как игрок ([systems/network.md](systems/network_RU.md)).

## Сохранение

Каждая общая система сама отдаёт и принимает своё состояние (`to_dict` / `from_dict`, `to_list`);
клиентский `save_game.gd` решает, когда писать, и регистрирует части игрока `save.track(имя, объект)`;
файлы пишет и старые сохранения переводит общий `world_store.gd` (`materials_of`, `CONTENT`). Подробно: [systems/saving.md](systems/saving_RU.md).

## Как расширять

1. Новая система — новый модуль в папке своего слоя; Main создаёт его и, если нужно, вызывает в кадре.
   Правило, которое идёт во времени (для всех игроков), — шаг сеанса (`session.gd`), не `_process`.
2. Правило — в `src/shared/game/`; его вид и ввод — в `src/client/`; связь — сигналами правила.
3. Новые числа контента — поле схемы в `src/shared/content/content_schema.gd` и YAML мода, не константа.
4. Новый станок или класс инструмента — только данные: `items.prop` и `items.tool` — открытые классы,
   что делает вещь, говорят её флаги (решение 152, [specifications/BUNDLE_SYSTEM.md](specifications/BUNDLE_SYSTEM_RU.md));
   работа в мире есть только у девяти классов `Tools.WORLD_KINDS`. Закрытые роли (`plants.kind`,
   `materials.role`, `biomes.where`, `biomes.zone`) новым значением требуют кода.
5. Работа размером с чанк — задание по частям в бюджете `chunk_streamer.gd`.
6. Текст для игрока — ключ `[…]`; новый ключ или запись — его английский и русский в `lang/en.yaml` и `ru.yaml` рядом (`tools/lang_check.py --write en`, `--write ru`).
7. После правки — проверки из `CLAUDE.md`; правила, станки, рецепты, инструменты — ещё `progress_test`.

Решения, на которых это держится, с причинами: [DECISIONS.md](DECISIONS_RU.md).
