# Карта проекта

Английская версия: [PROJECT_MAP.md](PROJECT_MAP.md) (она основная, эта — копия).

Статус: ACTIVE. Полный список скриптов с их назначением: [generated/code-index.md](generated/code-index.md).

## Каталоги

```
project.godot            настройки движка: главная сцена, версия стадии, глобальные параметры шейдеров
export_presets.cfg       пресеты экспорта: Web (html head_include со стилями загрузки), Windows Desktop, Linux, Android
default_bus_layout.tres  звуковые шины (web копирует их при старте: новые шины только здесь)
scenes/main.tscn         главная сцена: узел Main со скриптом src/client/main.gd; server.tscn — сцена сервера из терминала (--server)
src/shared/              мир и правила игры; их запустит сервер; ничего не грузит из src/client/
  content/               загрузчик модов (content, yaml, mods) и реестры видов данных
  world/                 ячейки и чанки, формы земли, раскладка и генератор, сохранения на диск, трава, сугробы (где лежат, что держит тела), тестовый мир
  game/                  правила и сеанс: сумка, силы, тепло, навыки, персонаж, тело, действия рук, рубка, чертёж, вещи на клетках, крафт, часы, погода, бури, звери, рыбалка, команды, территория, бои
  net/                   протокол клиента и сервера: виды запросов, сообщения в байты; грузит только content/
  log/                   журнал игры: записи с уровнями и категориями, файл запуска, сообщения движка (journal.gd, journal_logger.gd); не грузит ничего
src/server/              сторона сервера: узел с тиком и генерацией под корнем дерева (runner.gd), персонаж игрока (player.gd), его линк с событиями (player_link.gd), запросы к правилам (requests.gd, цепочка частей requests_base ← requests_hands ← requests_things ← requests_plans ← requests_bags ← requests_social ← requests), сервер по сети (server.gd, цепочка частей server_base ← server_access ← server_accounts ← server_mods ← server_commands ← server_handshake ← server: порт, вход, связи, команды; server_main.gd — корень сцены сервера, config.gd, console.gd, tunnel.gd — доступ из интернета через cloudflared, test_commands.gd — «/test»: боты и другой мир любого сервера; server_bot.gd — бот, которого играет сам сервер (на телефоне); playtest_host.gd — срок сервера для проверки; cheats.gd — читы; content_host.gd — файлы модов, которые сервер отдаёт; real_weather.gd — погода реального мира; test_mod.gd — тестовый мод сервера); грузит только src/shared/
src/client/              картинка, ввод и звук этого устройства; main.gd, settings.gd (цепочка частей settings_base ← settings_store ← settings_apply ← settings_fullscreen ← settings_playtest ← settings), save_game.gd, away.gd, mod_reload.gd, mod_import.gd
  common/                помощники, которые грузит каждая папка клиента, не грузя других папок клиента: стиль UI и рисунки значков (ui_style.gd ← ui_icons.gd), вибрация телефона (vibration.gd, thunder_shape.gd), буфер обмена (clipboard.gd), «поделиться» телефона (share.gd), метки направлений звуков (sound_marks.gd); порядок папок — в ARCHITECTURE_RU.md
  world/                 чанки на экране: стример, меши (ячейки, склоны, вода, стволы), трава и кроны, сугробы, следы, карта крыши, дымка на краю (edge_haze.gd)
  view/                  проекция, камера, небо и свет, огни и тени, эффекты (цепочка частей effects_base ← effects_weather ← effects_fires ← effects_sparks ← effects), лучи, текстуры, воксельные модели, игрок и его лист, другие игроки, вид в пещере, чертёж, разметка земли, прогрев шейдеров
  input/                 клавиши, мышь, касания, рамка-курсор, джойстик и кнопки
  game/                  клиентские части систем: персонаж игрока, сбор, вещи и звери на экране, маркеры карты
  net/                   соединение с сервером (connection.gd), сокет к серверу по сети (socket.gd), вход на сервер, выход и свой сервер из меню (server_link.gd), сервер внутри игры (local_host.gd — единственный, кто грузит src/server/), копии мира (remote_gen.gd: чанки с сервера), мастерской, вещей на клетках, часов и зверей (mirror.gd, remote_*.gd), недавние серверы (server_list.gd), файлы модов, взятые с сервера (mod_fetch.gd, mod_cache.gd), сервер для проверки (playtest.gd)
  audio/                 шины, ухо, природа, шаги, голоса, музыка
  ui/                    HUD, меню, окна сумки и крафта, настройки, карты, смерть, журнал фризов, окна журнала и согласие, стиль
    kit/                 UI-кит: готовые части окон (окно, кнопки, поля, строки «‹ ›», два касания, лента ячеек)
shaders/                 3D-шейдеры (общий common.gdshaderinc), цветокор, карта, интерфейс
content/<мод>/           моды: mod.yaml, README, папки-бандлы с bundle.yaml, data/, sprites/, icons/, models/, textures/, sounds/, lang/ (переводы); common/ общие ассеты
assets/                  шрифт, заставка, значки интерфейса (ui/), иконки web-страницы (web/, без импорта), стартовые скрипты сервера, которые несёт релиз для ПК (pc/: `run-server.sh`, `run-server.bat`, без импорта), значки приложений (app/: Android, Windows)
tests/                   headless-тесты (run_tests + unit/, save, progress, frame, server), проверка в браузере, run_all.sh (все проверки)
tools/                   линт (lint.py), компиляция всех скриптов (parse_check.gd), хук pre-commit (hooks/), проверка библиотеки (library_check.py), валидатор, скриншоты (shot + shot/), презентация игры и еженедельное видео (promo/), карта, бенчмарки, профиль, генераторы картинок, звуков, иконки (hand_art: что они оставляют); art/, sound/
  art/<тема>/            рисунки как данные и генераторы, которые их читают (character/, animals/, trees/): источник таблиц рисунков и картинок деревьев
.github/                 CI (workflows/build.yml), сервер для проверки (workflows/playtest.yml), установка Godot (actions/godot), шаблон PR
docs/                    эта документация (audit/ — отчёты аудитов, reports/weekly-audits/ — еженедельные аудиты и открытые проблемы, planning/ — планы, balance/ — модель и таблицы баланса, testing/ — как проверять и CI,
                         security/ — модель угроз, защита протокола, права команд, анти-чит, тесты безопасности,
                         media/ — картинки README: ключевой арт презентации, GIF-петли и скриншоты, не импортируются)
```

Подробно по слоям и связям: [ARCHITECTURE.md](ARCHITECTURE_RU.md); по системам: [SYSTEMS.md](SYSTEMS_RU.md).

## Ключевые файлы

| Файл | Почему важен |
|---|---|
| `src/client/main.gd` (← `main_base`, `main_scene`, `main_loading`, `main_world`, `main_frame`) | собирает сцену и все модули, ведёт кадр; модули получают Main как `game` |
| `src/shared/content/content.gd` | данные модов: схемы всех видов (`content_schema.gd`), чтение и проверка полей (`content_fields.gd`), моды и бандлы на диске, зависимости (`content_mods.gd`), загрузка набора и патчи |
| `src/shared/content/materials.gd`, `items.gd` | самые используемые реестры (больше 40 зависимых файлов, `python3 tools/doc_index.py uses <путь>`) |
| `src/shared/world/world_data.gd` | мир, его ячейки и формы (больше 50 зависимых) |
| `src/shared/world/world_gen.gd` | генератор по стадиям и заданиям |
| `src/client/world/chunk_streamer.gd` | что и когда строится в кадре: бюджеты, срез уровней |
| `src/shared/game/world_actions.gd` | всё, что руки делают с миром (части по темам — `actions_*.gd`, см. [systems/interaction.md](systems/interaction_RU.md)) |
| `src/shared/game/session.gd` | сеанс мира: правила над миром, игроки, тик (то, что крутит сервер) |
| `src/shared/net/protocol.gd` | протокол: виды запросов клиента к правилам и сообщения в байты |
| `src/client/save_game.gd` | когда и что сохраняется (переводы старых сохранений — `world_store.gd`) |
| `shaders/common.gdshaderinc` | общий код шейдеров: сдвиг 3/4, свет, крыша; `ground`, `lamp_shadows`, `layers.gdshaderinc` держат части, которые читают лишь немногие шейдеры |
| `tests/run_all.sh`, `.github/workflows/build.yml` | все проверки локально и в CI |

## Куда класть новое

| Что | Куда |
|---|---|
| Правило игры (что решает сервер) | `src/shared/game/` (данные мира — `src/shared/world/`, загрузка данных — `src/shared/content/`) |
| Новый запрос клиента к правилу | вид и аргументы в `src/shared/net/protocol.gd`, ветка в `src/server/requests.gd`, вызов `game.net.request` на клиенте ([systems/network.md](systems/network_RU.md)) |
| Как это показать, спросить, озвучить | папка слоя в `src/client/` |
| Строка в лог | `Journal.info/warn/error/debug(category, text, detail)` (`src/shared/log/journal.gd`), никогда не `print` (lint): [systems/logs.md](systems/logs.md) |
| Новая система | новый модуль-скрипт; Main создаёт его и передаёт себя как `game`; строка в [SYSTEMS.md](SYSTEMS_RU.md) |
| Числа и записи контента | YAML мода и схема в `content_schema.gd`, не константы кода ([DATA_MODEL.md](DATA_MODEL_RU.md)) |
| Новое существо, растение, инструмент, биом | папка-бандл в своём моде (`content/animals/<имя>/` …), см. README мода |
| 3D-шейдер | `shaders/`, с `#include "res://shaders/common.gdshaderinc"` ([systems/rendering.md](systems/rendering_RU.md)) |
| Тест правила | `tests/unit/<тема>_test.gd` и имя темы в `FILES` в `tests/run_tests.gd`; генеративный — `tests/unit/properties_test.gd` ([testing/TESTING_GUIDE.md](testing/TESTING_GUIDE_RU.md)) |
| Инструмент разработки | `tools/` (рисовалки — `tools/art/`, звук — `tools/sound/`) |
| Источник рисунка (кадры как строки букв, генератор на Python) | `tools/art/<тема>/` с README его команд и `.gdignore` (Godot его не импортирует и не экспортирует); никогда не только в библиотеке |
| Картинка или звук, сделанные или доведённые вручную | список `hand` своего бандла (`bundle.yaml`, `mod.yaml`, `assets/hand.yaml`): генераторы оставляют их как есть (`tools/hand_art.gd`, `tools/hand_art.py`) |
| Окно или элемент интерфейса | из частей кита `src/client/ui/kit/` ([systems/ui.md](systems/ui_RU.md), «UI-кит»); новая общая часть — в кит и в «Витрину интерфейса» |
| Картинка интерфейса | `assets/ui/` |
| Документ о коде | `docs/` (система — `docs/systems/`) |
| Геймдизайн, решение, задача | библиотека: `plan/design/`, журнал в `plan/decisions.md`, `plan/backlog.md` |
| Скриншот | библиотека: `cloeverden-builds/<тема>/` и строка в его README |

Новые каталоги верхнего уровня без нужды не создаются.

## Что не читать без нужды

- `.godot/`, `*.import`, `*.uid`, `build/`, `build_info.json`: кеши и сборка, не в git.
- `content/**/sounds/*.wav`, `content/**/*.png`, `assets/`: бинарные ассеты; их делают `tools/make_*`, кроме тех, что названы в списке `hand`.
- `tools/art/character/`, `tools/art/animals/`, `tools/art/trees/`: рисунки как данные и их генераторы (в их README сказано, что делает каждый).
- `tools/make_sown_art.gd`: посевы из семян диких растений (`sown_<plant>`, четыре стадии по картинке дикого растения) и модели их семян.
- `tools/art/icon_art.gd` с частями `tools/art/icon_*_art.gd` (nature, materials, tools, wear, build): значки предметов, рисует `tools/make_icons.gd`.
- `tools/art/voxel_insect_art.gd`: насекомые, пойманные сачком (сетки букв), сачок и пробковая задняя стенка ящика для них (бэклог 2г пункт 12).
- `tools/art/painting_art.gd`: картины, с которыми приходят холсты, пишутся в их `canvas_picture` скриптом `tools/make_paintings.gd`.
- `tools/art/*.gd`, `tools/make_plant_art.py`, `tools/make_creatures.py` (+ `creature_kit.py`), `tools/make_frog.py`, `tools/make_fish.py`, `tools/make_wolf.py`, `tools/make_cat.py`, `tools/make_hedgehog.py`: рисовалки ассетов, большие таблицы пикселей.
- `src/shared/world/test_ground.gd`: площадки тестового мира, нужен только для них.
- `src/shared/world/test_showcase.gd`: площадки тестового мира версии 0.3 и позже, его дорожки и таблички.
- `src/shared/world/test_manor.gd`: усадьба тестового мира, большой обставленный дом с двором (последняя часть).
- `tools/shot/places.gd`, `tools/shot/shots.gd`: места и таблица скриншотов.
- `tools/shot/shot_*.gd`: части `tools/shot.gd` (цепочка, первым `shot_base`; см. `docs/systems/testing.md`).
- `tools/promo/`: презентация игры (тизер, скриншоты, ключевой арт, GIF страницы GitHub), делается из скриншотов `promo-*` скриптом `make_promo.py` по `promo.json` (команды в его README); еженедельное видео 9:16 о новинках недели делает `make_weekly.py`, неделя — пара файлов в `tools/promo/weekly/` (`<дата>.json` сцены и подписи, `<дата>.gd` её кадры, `tools/shot.gd --shots`).
- `assets/fonts/PressStart2P.ttf`, `assets/fonts/OFL.txt`: шрифт и лицензия.
- В библиотеке: `plan/history/` (история закрытых тем), `cloeverden-builds/` (картинки), `uploads/`.
