# The game's name and renaming

Status: ACTIVE. Where the game's name is written, how to rename it and what stays as it was. A Russian
copy: [RENAMING_RU.md](RENAMING_RU.md).

## Where the name is

The name is written in one place: `config/name` in `project.godot`. It is taken by:

- the code — `Protocol.game_name()` (`src/shared/net/protocol.gd`): the main menu's inscription
  (`main_menu.gd`, in capitals), the server's default name (`src/server/config.gd`, `host_screen.gd`), the
  first line of the server's log (`server_main.gd`), the «Data for the test» report (`settings_menu.gd`), the
  hint «a server is started on a computer» (`menu_pages.gd`, the name is put into the translation through
  `%s`);
- the engine — the window's title on PC and the web page's `<title>`;
- CI (`.github/workflows/build.yml`, the jobs `pc` and `publish`) — the names of the programs `<Name>.exe`,
  `<Name>.console.exe`, `<Name>.x86_64`, of the archives `<name>-windows.zip`, `<name>-linux.tar.gz` and the
  release text;
- the drawing tools `tools/make_splash.py` (the splash `assets/splash.png`: the name and the menu's sparrow
  sitting on its first letter) and `tools/make_icon.py` (the
  link preview card `assets/web/og.png`);
- the presentation `tools/promo/make_promo.py`: the teaser's end card and the key art (`docs/media/key-art.png`
  on the README) are drawn with the name; after a rename `build` makes them again from the rendered shots
  (`shoot` first when they are gone, see `tools/promo/README.md`).

Copies the code cannot read: the tags `og:site_name`, `og:title` in `html/head_include` and the paths
`export_path` in `export_presets.cfg`, the name in `README.md`, `CLAUDE.md` and in `docs/`.

## The names it had

- **Survivium** until 2026-12-11, then **Cloeverden** (written CLOEVERDEN on the menu, the splash and in the
  presentation). With that rename everything else took the new name too: the saves folder (the saves moved,
  see below), the repository and the web address `randomboygh.github.io/cloeverden`, the Android package id
  `io.github.randomboygh.cloeverden` (a new app: the old one's saves come over through a file, see below), the JavaScript names the page
  and the game share (`window.cloeverden_*`), the CI artifacts (`cloeverden-web` …), the library's
  `cloeverden-builds/`. Only the alias of the Android signing key, `survivium`, is kept: it is written inside
  the keystore of the secrets ([systems/android.md](systems/android.md)). The dated history (`docs/audit/`,
  `docs/planning/`, `docs/reports/`) keeps the name and the links of its day.

## How to rename

```
python3 tools/rename.py "New name" --dry-run   # what will change
python3 tools/rename.py "New name"
python3 tools/doc_index.py
```

The script changes `config/name` and the saves folder `config/custom_user_dir_name` (the former one goes to
the front of `OldSaves.FORMER`, so the saves move at the first start), the copies from the list above (the name
as a whole word, as written and in capitals; `docs/audit/`, `docs/planning/`, `docs/reports/` are the history
of their day) and draws the splash and the preview card again. Then look at `assets/splash.png` (the sparrow
sits on the first letter: `BIRD_X` in `make_splash.py`) and `assets/web/og.png`; the menu's glint, hat and
sparrow fit any name by themselves. Last it lists the lower-case mentions left (addresses and identifiers):
each is a choice of its own, below. Run the checks. The 32×32 icon is a picture without letters, the name
does not touch it.

## What a rename reaches beyond the name

- **The saves folder.** On PC `user://` is `<the system's data folder>/godot/app_userdata/<name>`
  (`config/use_custom_user_dir`, `config/custom_user_dir_name` in `project.godot`). At the first start under a
  new name `src/client/old_saves.gd` (called first thing by `Main`, also for a server from the terminal) moves
  the former folder's worlds, settings, `server.cfg` into the new one and deletes the former folder; a file the
  new folder already has stays (the engine's fresh log). In the browser the data lies in the page's `/userfs`
  (IndexedDB of the site `randomboygh.github.io`, whatever the path), on Android — in the app's folder: the
  name does not affect them.
- **The address and the repository.** `randomboygh.github.io/<repo>` (`src/client/net/updates.gd` and
  `src/server/tunnel.gd` `PAGE`, `og:url` and `og:image` in `html/head_include`, the links in the README and the
  docs), `randomboygh/<repo>` (`src/client/net/playtest.gd` `REPO`). The repository is renamed on github.com
  (Settings → General), and the code's copies with it: GitHub sends the old repository's links to the new one,
  but the old page's address stops opening the game, so bookmarks on a phone need the new one. The repository's
  website field (About) is changed by hand.
- **The release files** are named by `config/name` (`<name>-android.apk` …): a build made before a rename asks
  for its update by its own name (`Updates.update`), so its «Update» button finds nothing; the new build is
  installed by hand once. The one exception is the former Android app's `survivium-android.apk` (below).
- **Internal names** `window.<name>_*` (the page and the game, `text_field.gd`, `sign_window.gd`,
  `gl_watch.gd`, `save_game.gd`, `clipboard.gd`, `tools/web_patch.py`, `tests/browser_smoke.mjs`), the
  `localStorage` key of `LoadTrace`, the names of CI artifacts (`<name>-web` …): the player does not see them.
- **The Android package id** (`package/unique_name` of the preset `Android`,
  [systems/android.md](systems/android.md)): another id is another app, with no update over the old one and
  none of its saves, so it changes only while the game is not in a store. The saves of the app of the former id
  come over through a file: CI builds the game once more under that id (`survivium-android.apk`, installed over
  the former app), whose «Settings» → «Other» → «Saves» → «Export to a file» writes them into a zip and lends it
  to the new app, which takes it with «Move the saves over from …» (`SavesFile`, [systems/saving.md](systems/saving.md));
  a new id changes `SavesFile.APP` (and the former one `FORMER_APP`) with the preset.
