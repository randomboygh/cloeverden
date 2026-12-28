# Имя игры и переименование

Английская версия: [RENAMING.md](RENAMING.md) (она основная, эта — копия).

Статус: ACTIVE. Где записано имя игры, как её переименовать и что при этом остаётся прежним.

## Где имя

Имя записано в одном месте: `config/name` в `project.godot`. Из него берут:

- код — `Protocol.game_name()` (`src/shared/net/protocol.gd`): название сервера по умолчанию (`src/server/config.gd`,
  `host_screen.gd`), первая строка журнала сервера (`server_main.gd`), отчёт «Данные для теста» (`settings_menu.gd`),
  подсказка «сервер запускают на компьютере» (`menu_pages.gd`, имя подставляется в перевод через `%s`);
- движок — заголовок окна на ПК и `<title>` web-страницы;
- CI (`.github/workflows/build.yml`, задачи `pc` и `publish`) — имена программ `<Имя>.exe`,
  `<Имя>.console.exe`, `<Имя>.x86_64`, архивов `<имя>-windows.zip`, `<имя>-linux.tar.gz` и текст релиза;
- рисовалки: `tools/art/logo/make_logo.py` (логотип, имя заглавными на своей доске: `assets/ui/logo*.png` главного
  меню и `src/client/ui/menu/logo_places.gd`), `tools/art/make_splash.py` (заставка `assets/splash.png`) и
  `tools/art/make_icon.py` (карточка превью ссылки `assets/web/og.png`), которые берут логотип оттуда;
- презентация `tools/promo/make_promo.py`: финальная карточка тизера и ключевой арт (`docs/media/key-art.png` в
  README) рисуются с логотипом; после переименования `build` делает их заново из отснятых скриншотов (сначала `shoot`,
  если их нет, см. `tools/promo/README.md`).

Копии, которые код прочитать не может: теги `og:site_name`, `og:title` в `html/head_include` и пути
`export_path` в `export_presets.cfg`, имя в `README.md`, `CLAUDE.md` и в `docs/`.

## Имена, которые у неё были

- **Survivium** до 2026-12-11, затем **Cloeverden** (пишется CLOEVERDEN в меню, на заставке и в
  презентации). С этим переименованием новое имя взяло и всё остальное: папка сохранений (сохранения
  переехали, см. ниже), репозиторий и веб-адрес `randomboygh.github.io/cloeverden`, идентификатор пакета Android
  `io.github.randomboygh.cloeverden` (новое приложение: сохранения старого переходят через файл, см. ниже),
  JavaScript-имена, общие у страницы и игры (`window.cloeverden_*`), артефакты CI (`cloeverden-web` …),
  `cloeverden-builds/` библиотеки. Сохранён только псевдоним ключа подписи Android, `survivium`: он записан внутри
  хранилища ключа в секретах ([systems/android.md](systems/android_RU.md)). Датированная история (`docs/history/audit/`,
  `docs/history/plans/`, `docs/reports/`) хранит имя и ссылки своего дня.

## Как переименовать

```
python3 tools/rename.py "Новое имя" --dry-run   # что изменится
python3 tools/rename.py "Новое имя"
python3 tools/doc_index.py
```

Скрипт меняет `config/name` и папку сохранений `config/custom_user_dir_name` (прежняя встаёт в начало
`OldSaves.FORMER`, так что сохранения переезжают при первом запуске), копии из списка выше (имя целым словом, как
написано и заглавными; `docs/history/audit/`, `docs/history/plans/`, `docs/reports/` — история своего дня) и заново рисует логотип,
заставку и карточку превью (`tools/art/logo/README.md` называет, что для этого нужно). Затем посмотреть
`assets/ui/logo.png`, `assets/splash.png` и `assets/web/og.png`; блик, шляпа и воробей меню сами подстраиваются под
любое имя. Последним он перечисляет оставшиеся упоминания строчными (адреса и идентификаторы): каждое — отдельный
выбор, ниже. Прогнать проверки. Иконка — клевер без букв, имя её не касается.

## Куда переименование доходит дальше имени

- **Папка сохранений.** На ПК `user://` — это `<системная папка данных>/godot/app_userdata/<имя>`
  (`config/use_custom_user_dir`, `config/custom_user_dir_name` в `project.godot`). При первом запуске под новым
  именем `src/client/old_saves.gd` (его первым делом зовёт `Main`, и для сервера из терминала тоже) переносит
  миры, настройки, `server.cfg` прежней папки в новую и удаляет прежнюю папку; файл, который в новой папке уже
  есть, остаётся (свежий лог движка). В браузере данные лежат в `/userfs` страницы (IndexedDB сайта
  `randomboygh.github.io`, какой бы ни был путь), на Android — в папке приложения: имя на них не влияет.
- **Адрес и репозиторий.** `randomboygh.github.io/<репозиторий>` (`src/client/net/updates.gd` и
  `src/server/tunnel.gd` `PAGE`, `og:url` и `og:image` в `html/head_include`, ссылки в README и в
  документах), `randomboygh/<репозиторий>` (`src/client/net/playtest.gd` `REPO`). Репозиторий переименовывают на
  github.com (Settings → General), а с ним и копии в коде: GitHub отправляет ссылки старого репозитория на новый,
  но старый адрес страницы перестаёт открывать игру, так что закладкам на телефоне нужен новый. Поле сайта
  репозитория (About) меняют вручную.
- **Файлы релиза** называются по `config/name` (`<имя>-android.apk` …): сборка, сделанная до переименования,
  просит своё обновление по своему имени (`Updates.update`), поэтому её кнопка «Обновить» ничего не находит; новую
  сборку один раз ставят вручную.
- **Внутренние имена** `window.<имя>_*` (страница и игра, `text_field.gd`, `sign_window.gd`, `gl_watch.gd`,
  `save_game.gd`, `clipboard.gd`, `tools/web_patch.py`, `tests/browser_smoke.mjs`), ключ `localStorage` у
  `LoadTrace`, имена артефактов CI (`<имя>-web` …): игрок их не видит.
- **Идентификатор пакета Android** (`package/unique_name` пресета `Android`,
  [systems/android.md](systems/android_RU.md)): другой идентификатор — другое приложение, без обновления поверх
  старого и без его сохранений, поэтому он меняется только пока игры нет в магазине. Сохранения можно переносить между
  установками через файл («Настройки» → «Другое» → «Сохранения», `SavesFile`,
  [systems/saving.md](systems/saving_RU.md)).
