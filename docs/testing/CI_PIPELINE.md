# CI: how the pipeline is built

Status: ACTIVE. The files: `.github/workflows/build.yml` and, once a night, `nightly.yml`
([The nightly run](#the-nightly-run)); the Godot setup — `.github/actions/godot/`. How to
run the same locally — [TESTING_GUIDE.md](TESTING_GUIDE.md). A Russian copy:
[CI_PIPELINE_RU.md](CI_PIPELINE_RU.md).

## When it runs

| Event | What goes |
|---|---|
| A PR (opened, a new push, reopened, a label set) | everything except, by the job `changes`: the check in a browser, if the PR does not touch what the browser shows differently (the label `smoke` turns it on); the way to every recipe (`progress`), if the PR touches neither the content nor crafting: the mods' `data/`, `bundle.yaml`, `mod.yaml`, `src/shared/content/`, the hands' `actions_*.gd`, `world_actions`, `workshop`, `placed` and its parts `placed_*`, `craft_queue`, `inventory`, `felling`, `fishing`, `quality`, `storms` (the wash-up's items), `vitals`, `character_needs` (audit TEST-106), the test itself, `run_all.sh`, `.github/` (the jobs `progress (…)` then pass at once with their steps skipped; a rule elsewhere that cuts the way shows in `main`'s run, and the first red run names the merge); the Windows, Linux and Android packages (`pc`, `android`), which nothing on a PR uses, if the PR does not touch their export: `export_presets.cfg`, `project.godot`, `icon.png`, `tools/build_info.py`, `tools/content_cache.gd`, `tools/script_order.gd`, `tools/shader_names.gd`, `src/client/view/shaders/shader_entries.gd`, `.github/` (the jobs are skipped, which a required check counts as passed). The label `full` turns everything on |
| A push to `main` (a PR's merge) | everything, always: `main` is the safety net for what a PR skipped and for two PRs green apart that break together (#513 + #514); if all jobs succeed — publishing. The one exception: when every file changed since the release marked Latest is docs (`docs/`, a Markdown file at the root, the PR template: none goes into a build, `tools/docs_only.py`; a week's video under `docs/media/` is not docs, the site carries it), the job `changes` says `build=false` and only `lint` runs — no tests, builds, release or deploy (the PR's run checked the docs; #949 alone took 13 minutes and made a 169 MB release) |
| By hand: Actions → Test and build → Run workflow | everything, as in `main`, with no publishing (it is only for `main`) |
| By hand: Actions → Playtest server → Run workflow | not a check: `.github/workflows/playtest.yml` runs the game's server from `main` behind a Cloudflare tunnel for the given minutes (up to 300) with bots (`--join … --bot`, `src/client/input/pilot/bot.gd`; by default the test world, 3 bots, 120 minutes, free items), the link for a phone is in the step «Link for the phone: open this step» and in the status `playtest-link`, the game finds it itself («Testing» → «Join the test server»); the world is not saved |
| Once a day, by the first build of `main` to reach `deploy` after 03:43 in Moscow; by hand: Actions → Nightly → Run workflow (any branch's newest web build, for as many minutes as asked) | `.github/workflows/nightly.yml`: half an hour of the game in a browser, for what grows with the time played, and beside it hands at random and the server with 16 players ([The nightly run](#the-nightly-run)). A PR that changes the check itself (the workflow, `tools/long_session.mjs`, `tools/browser_game.mjs`, `tools/long_server.py`, `tools/server_bots.gd`) plays main's newest build by it too (not a required check) |

A new push to the same PR cancels its previous run. On `main` runs are not cancelled, and each push has a
concurrency group of its own (one group keeps only one pending run, so a third merge in a burst cancelled the
second's); the job `release` runs one at a time (`concurrency: release`), so of two releases the later
one sees the other's tag and takes Latest only when it is the newer: every merge is checked
to the end, and a breakage does not hide behind the next merge (before, the run of a merged PR could turn out
«cancelled»).

## Jobs

All jobs go in parallel, each on its own machine (except `smoke` and `phone`, which wait for the web build, and
publishing, which waits for everything). The fast ones fail first.

| Job | What it does | Time | Blocks |
|---|---|---|---|
| `lint` | `tools/lint.py` (rules of scripts and texts, Python, shell, JS, JSON, workflow, the files `hand` lists exist), `tools/doc_index.py --check` (paths in documents, freshness of the code index and of the README's news, no video a week does not show), `tools/lang_check.py --strict en,ru` (every key exists in English and Russian, there is no Russian text in the code) , `tests/run_server_script_test.sh` (the release's server start script `assets/pc/run-server.sh` with a stand-in game: restarts after a crash, stops, logs) and `tests/web_programs_test.mjs` (the page's scripts that build the shaders beside the world and keep them for the next start, with a stand-in for WebGL), `tests/web_draft_test.mjs` (the files not saved yet, kept as the page goes), `tests/web_cache_test.mjs` (the engine's wasm and the game's pack kept on the device, an update in parts); without Godot | ~10 s | yes |
| `checks` | `parse` (every script compiles, `tools/parse_check.gd`), `validate` (the mods' data and each bundle separately), `report` (freshness of `docs/generated/content-*.md`), `balance` (freshness of `docs/balance/GAME_BALANCE_TABLES.md`, `tools/balance_report.gd --check`). Then every shader drawn once (`tools/shader_check.gd`), on Mesa's drivers that draw on the processor: `shaders_android` on Android's renderer (Vulkan) with the engine's shaders as the APK gets them (`tools/android_patch.py`), the programs they are built into looked over by Vulkan's rules as well (`spirv-val`), `shaders_gl` on the browser's and the PC's; on a PR only when it touches what the check in a browser looks at (`changes`, `smoke`) | ~1 min, ~2 with the shaders | yes |
| `tests` | `run_tests` (the unit tests in two parts, `run_tests_world` and `run_tests_game`, each in a copy of the tree) and `server_test` side by side, then the two parts of `save_test`, `save_test_story` and `save_test_windows` (it plays frame by frame and failed under load beside the others); a part of the unit tests is killed at 750 s, `server_test` at 450 s, a part of `save_test` at 300 s ([Time](#time)) | ~5–8 min | yes |
| `progress (hunting)`, `progress (metal)`, `progress (other)` | three parts of `progress_test` on three machines: recipes that need something got from an animal (a carcass, a fish), those that need ore, and the rest; chosen by measured time (below) | ~2.5, ~2, ~4 min | yes |
| `frames-first` | `frame_test` alone on a machine (it measures frames), then once more without worker threads (`frame_browser`: `-- --no-threads`, `TableLock.threads`), as in the browser, whose build has none: the land, the meshes, the saves and the log are then all made in the frames. Where only times were over, in both plays, it passes and hands their names on to `frames` | ~3 min | through `frames` |
| `frames` | the verdict of `frames-first`: red where that is; where times were over there, the same test again on this other machine, red by those over here too (GitHub's machines have slow spells of minutes, [TEST_COVERAGE.md](TEST_COVERAGE.md) «Flaky checks») | seconds, else ~3 min | yes |
| `perf` | only on a PR: `tools/perf_compare.py` runs `tools/perf_probe.gd` by turns in the PR's tree and in main's (the PR's base, checked out beside it), three times each, and sets the least of each number against main's on the same runner: the mods' data loaded, a chunk made by stage, its meshes and plants, every script of the game compiled, the start from the scene made to the world ready, a frame among the benchmark's novelties by day and at night and in the forest (the middle one, 95th percentile), a frame of a walk through new land without worker threads (the average, 95th percentile). A table in the run's summary; over 10 % slower is a warning, over 25 % (and over a floor of ms) fails it. Not a required check: a red `perf` is looked into by the feature's thread before the merge (the user's picks 2026-12-17; CLAUDE.md «Performance of a feature») | ~7 min | no |
| `phone` | only on a PR, after `export`: the PR's web build and main's newest one (the artifact of the commit the PR is set on, else the newest) side by side in headless Chrome as a weak phone: its processor slowed down fourfold, a phone's window, an Android browser's name (`tools/perf_browser.mjs`, `tools/perf_compare.py --browser`). Told against main's: the build's size (the pack as it is and gzipped, the engine gzipped, and under the table the kinds of files that grew in the pack), the seconds to the menu and to the world in all (both from the page opened, the wait in the menu left out), the programs of the warm-up and their time in WebGL calls, the game's code a frame standing (the middle one) and over two minutes of walking (the average), the draw calls and vertices asked for. Nothing is drawn (Chrome there draws on the processor), so no frames a second: what the GPU takes, only a phone tells. Over 10 % more is a warning; over 20 % for the size and the start (the menu, the world, the warm-up), over 25 % for a frame (and over a floor) fails it. One build against itself in CI, four runs: within 10 %, the warm-up's time in WebGL calls within 15 %; a change that small tells nothing. Not a required check, as `perf` (the user's picks 2026-12-22, decision 241) | 4.5–6 min | no |
| `export` | the version and «What's new» (`build_info.py`), web export, the patches `web_patch.py` and `web_cache.py`, then the shader programs of a player's first start beside it (`first_programs.mjs` plays the build once in headless Chrome, 20 s, [pitfalls.md](../systems/rendering/pitfalls.md)); the artifact `cloeverden-web`; on `main` the weeks' videos from `docs/media/` go to the site beside it (`video/`), where the README's posters link | ~2 min | yes (for the deploy) |
| `pc` | the Windows and Linux export, before it the names the engine's shader cache gives the 3D shaders (`tools/shader_names.gd` draws each once with Mesa under `xvfb`, [pitfalls.md](../systems/rendering/pitfalls.md)): without them the builds only start slower the first time, so on `main` its failure is a warning, on a PR it is red; the artifacts `cloeverden-windows`, `cloeverden-linux` | ~3 min | yes (for publishing) |
| `android` | the Android APK (arm64), the engine's shaders in its template changed first (`tools/android_patch.py`) and looked for in the APK after, signed by the key from the secrets ([../systems/android.md](../systems/android.md)); the artifact `cloeverden-android` | ~2 min | yes (for publishing) |
| `smoke (desktop / phone / upright)` | the web build in headless Chrome (`tests/browser_smoke.mjs`); the phones draw the lightest preset (`?quality=0`, `Settings.use_page_quality`), the desktop the default picture; the phone's game is opened twice in one browser, for the shaders kept | 1–4 min | yes, when it runs |
| `release` | only `main`: the GitHub release `v<stage>.<PR>` with the notes of `tools/release_notes.py` (the «What's new» lines since the last release) and the APK and PC builds; no release for docs only; deletes all but the 50 newest and each stage's last ([Releases](#releases)) | seconds | — |
| `deploy` | only `main`: the web build to GitHub Pages, one deploy at a time (`concurrency: pages`) and only of `main`'s newest build: its newest commit, or one followed only by docs merges (they build nothing); an older run finishing late or rerun leaves Pages alone. Its last step starts the nightly run once a day | seconds | — |

«Blocks» here means: `release` and `deploy` wait for its success, and by the project's rule a PR is merged
only on green CI. So that GitHub itself does not let a red PR be merged, in the repository's settings
(Settings → Rules → Rulesets → «main protection», https://github.com/randomboygh/cloeverden/settings/rules/27271944 →
Require status checks to pass; there is no classic branch rule) mark the jobs `lint`, `checks`, `tests`,
`progress (hunting)`, `progress (metal)`, `progress (other)`, `frames`, `export`, `pc`, `android`. `smoke (…)` is not put there: on a PR with
no client changes it is skipped; nor are `perf` and `phone`, which measure (`phone` till it has proved itself).

## The nightly run

What only a long game shows: the memory and the frames that get worse with the time played (the user's pick 2026-12-22,
decision 241). The job `browser` of `.github/workflows/nightly.yml` takes the web build of main's newest run that has
one (the artifact `cloeverden-web`; none in the last 7 days: nothing new to play, green) and plays it for 32 minutes in
headless Chrome (`tools/long_session.mjs`):

- **When.** Once a day: the last step of `deploy` (`build.yml`) starts it when the time is past 03:43 in Moscow and it
  has not been started since, so it plays the first build of `main` to go to the site after that. A day with no such
  build has nothing new to play. GitHub's own schedule is not used: the first night had not come five hours after its
  time (2026-12-23), and others tell of 8 to 14 hours and of days with none at all, in young repositories most of all.
- **How.** Laps of four minutes, each a whole game day, all the same: round a square of land in two minutes, a stop of
  most of a minute on its last side, and the last minute standing at the start. The land on the way is made and built
  anew every lap; the stop is for the land that stays built round the start, which a faster machine would have more of.
  The weather comes and goes by itself, but with no wind: a storm breaks some fifty branches off the trees round the
  start, 5 MB of video memory, and they lie there for three laps. So at the end of each lap the place, the hour and the
  land are the same, and what the game holds is the same too, but for what it never let go of. (With another way every
  lap the memory grew by 20 to 40 MB an hour, no leak: land met for the first time brings its plants, its beasts and its
  piece of the map.)
- **What.** Every minute: the engine's memory in use, counted block by block in its heap (the heap's length says little:
  a hundred megabytes lie free in it), in all and in its small records alone: the arrays, the land's most of all, whose
  room is a power of two, and the tables of a megabyte and more waver by megabytes from lap to lap; the page's own
  memory after its garbage is collected, the video memory, the objects and nodes, the GL objects, the frames and the
  freezes (a frame whose code took over 100 ms).
- **Red** when from the middle one of laps 3–5 to the middle one of laps 6–8 something grew by more an hour than its
  limit (`MEASURES` in the script); also on a script error, a crash of the page, a game that has not answered for three
  minutes, a walk that does not go or come home, a number the game no longer tells. The build before #1683, whose engine
  and page both leaked, grew by 66 MB an hour in the engine's small records, 129 in all, and by 21 in the page. Without
  the leaks (fourteen sessions, 2026-12-22 to 2026-12-25) it is 1 to 5, 0 to 24 and 1 to 3.5, the video memory from 9 less
  to 1 more (19 with a storm), the objects up to 1210, the GL objects up to 1655, and there are no freezes. The limits
  are 10, 40, 8, 20, 2000, 3000 and 25: one and a half times the most of that, or more.
- **Where to look.** The run's summary: what grew, the table of the measures with a curve, the sizes of the engine's
  blocks and of the video card's buffers that grew the most, every minute's row. The artifact `long-session` (30 days):
  the rows with every size of block, the game's console, a picture of the end. What to do with a red one:
  [TESTING_GUIDE.md](TESTING_GUIDE.md), «Diagnostics».
- **What it does not see.** What grows only with new land, in windows, in crafting and building, in a storm's wind, with
  other players (the job `server`, below, sees the server's side): it walks one way. What a video card holds beyond the engine's own count: nothing is drawn. What the game
  holds more from the start than a night before (15 MB with one merge of 2026-12-25): the minute's rows of two nights show
  it, and the weekly performance check sets them side by side.
- **Who sees red.** The author of the commit played, whom GitHub writes of a comment on it (the job `tell`; of a red run
  itself it writes to the one who started it, and that is a workflow here), and the weekly performance check, which
  reads the week's runs. It blocks nothing.
- **Hands at random.** The job `hands` beside it plays main's newest commit without a screen, five minutes in the demo
  world and five from the main menu on (`tests/hands_test.gd`, `hands_world` and `hands_menu` of `tests/run_all.sh`), with
  that night's number as its seed: every button, list, key and window by chance. Red on a script's error, which is often
  a crash with no word in any log in a build for players: such a one took the game off a phone's screen in 0.6.1767, and
  on that version these hands met it in three runs of five, two or three minutes in. Its log is the artifact
  `logs-hands` (30 days); red is told the same way. Not among the checks of a pull request: what it finds is seldom of
  that request, and the next seed finds another.
- **The server with many players.** The job `server` starts main's newest commit as a host would, a world saved every
  ten seconds, and has light players come in over sockets (`tools/server_bots.gd`: sixteen of them in one process, no
  picture, no copy of the world): 4 for a lap of six minutes, 8 for five laps, 16 for one (`tools/long_server.py`).
  Each has a camp 640 cells from the next, so the land of every one of them is the server's to make, to keep and to
  forget: a team in one place is much lighter. A lap is a game day: two minutes of it round a square of land, by
  turns, so that a third of the players walk at any moment, the rest at the camp, with a fire, a sign, an axe, the
  chat and a gesture. Every ten seconds the server's own command `load` ([the load](../systems/network/server.md)) and
  the memory of its process are written down. Red when a number of players costs more than its limit (`LIMITS`: a
  tick's work without the making of the world, the ticks a second, long ticks, the ping) or something with 8 players
  grows from laps 2–3 to laps 4–5 by more an hour than its limit (`GROWTH`: the memory, a tick's work, the traffic,
  the chunks, the animals, the things set down and, apart from them, the homes the beasts laid, which grow in number by
  some 125 an hour, fewer every lap); also on a script error, a crash, a player put out. The first runs
  (2026-12-26): a tick's work 1.5 ms with 4 players, 2.4 with 8, 6.7 with 16 (up to 2.9, 3.6 and 11.6 on a slower
  machine with half of the players walking, where 16 of them outran the making of the world and the ticks fell to 46 a
  second), the memory 451, 538 and 680 MB, with 8 players 10 MB more an hour. The summary has the tick step by step
  for each number of players; of each tick over 150 ms what the server's main thread did in it (`Watch`: worked, was in
  the kernel, waited, or the whole machine stood still) and, every ten seconds, what the machine gave it; the artifact `long-server` (30 days) the rows and both logs. What it does not see:
  fights, building, storms, a slow link, players walking against walls and trees (they go through everything), a phone
  as the server.

## Releases

Every build of `main` that passed every job is a release on GitHub (Releases), made by the job `release`:

- **Version and tag.** The version is the one the game shows, `<stage>.<PR>` (`tools/build_info.py`): the stage
  is `application/config/version` in `project.godot`, the PR the one the commit merged (its subject ends with
  `(#N)`). It is valid semver: the stage is the minor number (raised by hand when an MVP stage closes), the PR
  the patch (it only grows). The tag is `v<stage>.<PR>` on the merged commit, the title `Cloeverden <version>`.
- **Notes.** `tools/release_notes.py` reads the PRs merged since the last release's tag (`git log`, so the
  checkout has the whole history and the tags) and groups their «What's new» lines by kind: New, Improved,
  Fixed, Optimized, Core; in English only (the game shows them in its own language, from `build_info.json`);
  a PR with no such line, or with none in English, is listed by its title. Then the downloads and the link comparing the two tags. With no release before, the notes start where the stage
  began. A main run that failed makes no release: its changes go into the next one.
- **Files.** `cloeverden-android.apk`, `cloeverden-windows.zip`, `cloeverden-linux.tar.gz` (the names do not
  change, so `https://github.com/randomboygh/cloeverden/releases/latest/download/<file>` always gives the
  newest build). The web build is Pages, with `latest.json` beside it (`build_info.py --latest`: the version,
  when its PR merged, its 100 newest changes): every build of main asks for it a few seconds after its menu shows
  and offers the update in «What's new» (`src/client/net/updates.gd`).
- **Latest.** The release of the newest merge into main is marked "Latest" explicitly (`--latest=true`), whatever
  its number: a PR opened early and merged late (#603 after #623) has the smaller number but is the newest
  build. "Newer" goes by the history (`git tag --contains HEAD`); a run finishing after the run of a later
  merge (main's runs are never cancelled) makes its release without the mark. The notes go from the release tag nearest in the history, not the highest number.
- **No rolling prereleases.** `android-latest` and `pc-latest` are gone (user pick 2026-11-30); the newest build is `releases/latest`.
- A rerun of a main run edits its release (notes and files) instead of failing.
- **No release for docs only.** A merge into `main` that changed only docs since the release marked Latest builds
  nothing and makes no release ([When it runs](#when-it-runs)); its «What's new» lines go into the next
  release's notes, which start at the last release's tag. "Since Latest", not "this commit", so a code merge
  whose pending run a docs merge replaced is still released by the docs merge's run. Pages keeps the last
  build, so the game's update check (`latest.json`) never offers a version that has no release.
- **Old releases are deleted.** After a release `tools/prune_releases.py --keep 50` keeps the 50 newest
  `v<stage>.<PR>` (by the version), the last release of every stage (the one that closed it: `v0.3.777`,
  `v0.4.904`), the one marked "Latest", the one just made and the rolling prereleases; every other release is
  deleted with its tag (the owner's pick, 2026-11-27), the oldest first and at most 30 a run (`--max`: GitHub
  limits a token to about 80 writes a minute, two a release), so a backlog clears over a few runs. A failed
  delete only logs and waits for the next run.
  `--dry-run` prints the list without deleting (`GH_TOKEN`, `GITHUB_REPOSITORY`; REST only).

## Results and logs

- In a job's log each check is a collapsed group «name: N s, exit code».
- The run's summary (the run's page, the Summary tab) is a table of every check: seconds, the result, the
  score line («3227 checks, 0 failed»), under it the first `FAIL:` lines of the failed ones.
- A failed check sets an annotation `::error` with the first line of the failure — seen right in the PR.
- The logs of each check are the artifact `logs-<job>` (kept 3 days; the builds 7 days: `retention-days`), even if the job
  failed.
- GitHub itself sends the email about a failure to the run's author (the account's notification settings).

## Security

- The token's default rights are read only (`contents: read`); `changes`, `export`, `pc` also read the PR
  (`pull-requests: read`), `phone` and the nightly run take main's web build out of its run (`actions: read`), `release`
  writes a release and its tag (`contents: write`), `deploy` — Pages (`pages: write`, `id-token: write`) and starts the
  nightly run (`actions: write`), whose job `tell` leaves a comment on a commit (`contents: write`). A PR's code gets no
  write rights.
- The secrets: the built-in `GITHUB_TOKEN` and the Android signing key `ANDROID_KEYSTORE`,
  `ANDROID_KEYSTORE_PASSWORD` (only the `android` job reads them, and only in a build of `main`: a PR's APK is
  signed by a key made for its run; the keystore file is deleted after the export); none is printed. A PR runs
  the workflow file of its own branch, so this keeps the key from a PR's run only while nobody but the owner can
  push branches; a protected environment would hold it even then.
- Third-party actions are only GitHub's `actions/*`, pinned to a commit (SHA) with the version in a comment,
  each on a major that runs on Node 24. Update by replacing the SHA with the commit of the new tag
  (`git ls-remote https://github.com/actions/<name> 'refs/tags/<tag>^{}'`).
- The toolchain is pinned: the runner image `ubuntu-26.04` (not `ubuntu-latest`), the Android build tools
  `35.0.0` that sign and verify the APK (installed if the image lacks them). The smoke test's Chrome is the
  runner's; its version is printed in the log.
- The playtest server's `cloudflared` is checked against `CLOUDFLARED_SHA256` in `playtest.yml`: a new
  `CLOUDFLARED_VERSION` needs its sum there (`sha256sum` of the downloaded `cloudflared-linux-amd64`).
- Godot and the export templates are downloaded from the engine's release and checked against the SHA-512
  from `.github/actions/godot/SHA512-SUMS`; for a new Godot version two lines from the `SHA512-SUMS.txt` of
  its release are added there, otherwise the job fails with a clear error. The cache is keyed by the version
  and these sums.
- `playwright-core` for the smoke test, `phone` and the nightly run is pinned by version (`1.64.1`), with no lock file.
- Every test writes to its own `user://` (`XDG_DATA_HOME`), the developer's saves are not touched; the tests
  call no external services (the server test listens on localhost:7791).
- Checking the code and publishing are separated: only `release` and `deploy` publish, only into `main`, only
  after all checks succeed.

## Time

Measurements before and after — [../history/audit/TESTING_CI_REPORT.md](../history/audit/TESTING_CI_REPORT.md). The longest
are the path to every recipe (`progress_test`), divided into three parts that go on three machines
(`--part`, see `_part` in the test), and the unit tests, in two parts on one. Each job is limited by `timeout-minutes`, each check — by its own limit in
`tests/run_all.sh`, which warns of a check that passed past 3/4 of its limit (`::warning` on the run).

How the parts were chosen (audit TEST-1, 2026-11-27). Two halves, «needs a beast» and the rest, were far from
equal: on main `progress (hunting)` took 124–174 s and `progress (other)` 750–1393 s, 93 % of its 1500 s limit at
worst, the long pole of every run. Timed recipe by recipe, the rest's cost was in its trips out (54 of them):
fish (~135 s), the brick stations (bloomery, fireplace, forge), the smelting (iron, platinum, steel, the brick
stove, the lantern), the windows' glass and the dyes' berries. Each part makes what its recipes need from an
empty bag, so a part pays again for what it shares with another (the camp, the brick stations); split by
what is needed (an animal's carcass or catch, then ore, then the rest) they share little. Locally (three side
by side on 4 cores) and on #954's PR run, each on a machine of its own:

| part | recipes | trips | locally | CI |
|---|---|---|---|---|
| before: `other` | 194 | 54 | 1035 s | 750–1393 s |
| before: `hunting` | 30 | 6 | 89 s | 124–174 s |
| `hunting` (beasts and fish) | 37 | 6 | 220–231 s | 217 s |
| `metal` (needs ore) | 54 | 29 | 440–455 s | 418 s |
| `other` | 133 | 30 | 510–517 s | 685 s |

A part ends by naming its slowest recipes (`slowest: …`): when one passes ~1100 s (3/4 of the limit), split
it by them again. Moving a station that only one part's recipes use into that part (the bloomery into `metal`)
saved nothing: the first brick station a part makes pays for the clay and stone trips, whichever it is.

The trips made few (2026-12-22). `other` had grown to 288 recipes and 88 trips out, and its job took 742–1370 s on
main's last 14 runs, by the machine. Some 60 % of it was the trips. Digging never went back to where it had dug:
each time it went on from the camp along the spiral of trips (46 of them for the sand of the glass), and at each
place it waited until the client had built the meshes of all 121 chunks round it, though a search looks at 9 to 25.
Now a search starts where its thing was found last (`_back_to`), makes only the land it looks at (`_make_land`), the
nearest first (`_steps`), and a tool is made for digging only when none in the bag digs (a stone pickaxe was made 21
times beside the copper one in `metal`). The rest of the zone and its meshes still come in the frames meanwhile, as in
the game. The same recipes are made, the same things set down and the same few things given, by the same calls:

| part | recipes | trips | the test locally | the test on CI | CI job before (14 main runs) | CI job now (#1652) |
|---|---|---|---|---|---|---|
| `hunting` | 54 | 14 → 3 | 109 s | 95 s | 193–365 s | 151 s |
| `metal` | 71 | 57 → 7 | 98 s | 64 s | 462–760 s | 116 s |
| `other` | 288 | 88 → 4 | 297 s | 185 s | 742–1370 s | 238 s |

A recipe that needs something new from far off adds about a trip; what is needed again costs no new one. If a part
nears its limit again, look first at «N trips out» in its log and at what each trip was for (`trip …` lines).

The unit tests in two parts (2026-12-22). `run_tests` had grown to 56 files and 326–521 s of its 600 s on main's last 15
runs, by the machine: the longest check of the build, and close to failing it. Half of the time is three files,
`generation` (71–124 s), `editor` (58–92 s) and `view_trees` (25–46 s), so the parts are cut by time along the topics
(`--part`, `WORLD` in `tests/run_tests.gd`), and both go in the job `tests` as before, on one machine of 4 cores:

| part | files | checks | CI, the slowest machines | locally, all 4 cores busy |
|---|---|---|---|---|
| before: all in one | 56 | 20509 | 516, 521 s | 636 s |
| `world`: the land, its meshes, the bodies in it, the picture | 16 | 2527 | 310 s | 257 s |
| `game`: the content, the rules, the network, the interface | 40 | 17982 | 307 s | 295 s |

On such a machine the whole job takes 447 s instead of 646–654 s. The three processes slow each other there
(`generation` 162 s instead of 124 s, `server_test` 152 s instead of 107–111 s), so a third part would save little.

A new file is in `game` until it is named in `WORLD`. Each part has a copy of the tree (`copy_tree` in
`tests/run_all.sh`, a second or two): the content tests write mods into `content/`, which `server_test` beside them
would count among the server's files, and a run of unit tests removes those of another. If a part passes 3/4 of its
limit, look at the seconds each file prints before moving files or making a third part.

The save test in two parts (2026-12-25). `save_test` played its 100 scenes one after another, alone on the machine:
146–197 s of its 300 s on the day's runs before #1799, 194–251 s since, and nearly every PR of the interface adds a
scene. Cut in the middle of its time (`--part`, `_run` in `tests/save_test.gd`), it plays the same scenes with the same
checks (seven more are of the second world's start and of the parts themselves). CI's times are those of its first run in
two parts, with 1009 and 3217 checks by then:

| part | checks | CI | locally, 4 cores | locally, 2 cores |
|---|---|---|---|---|
| before: all in one | 4131 | 194–251 s | 251 s | |
| `story`: the menus, a world played, saved, read again and died in, the walks, the hints, the knowledge book | 987 | 111 s | 121 s | 129 s |
| `windows`: every window at three sizes of screen, the build mode, the stations, the animals, the taps on far things | 3151 | 133 s | 148 s | 152 s |

`windows` begins in a world of its own (`_start_settled`) by day, its player no newcomer, with the things of `HAD` known. A
new scene goes into the list of the part whose world it needs, else into the shorter one's, and takes away what it set
down. If a part passes 3/4 of its limit, look first at `_every_window` (31 s), `_far_taps`, `_far_works` and `_thing_cards`
(15 s each) in `windows`, at `_run_falls` and `_marker_walk` (11 s each) in `story`.

## What to do when CI is red

1. Open the run's summary: which check and the first `FAIL:` lines.
2. Repeat the same check locally: `GODOT=~/godot/godot tests/run_all.sh <name>`.
3. `frame_test` and `progress_test` are sensitive to the machine: the failure message has numbers (the chunk's
   measure beside the measuring, the frame's parts, the places and frames of waiting). A job's rerun is
   allowed only if the numbers show a failure of the machine, not of the code; otherwise — fix the code. Every
   such case is a row in [TEST_COVERAGE.md](TEST_COVERAGE.md), the section «Flaky checks».
4. After a merge follow the run of `main` to the end (the project's rule) and fix red at once.

## The import cache

`.github/actions/godot` keeps the import of the last run (`.godot/` and the `*.import` files beside the pictures
and sounds) in the Actions cache, keyed by a hash of the imported files (`assets/`, the pictures and sounds of
`content/`, `shaders/`, `project.godot`); a run whose files changed takes the nearest key, and the import redoes
only what changed.

## The version and «What's new»

The client's version is `<stage>.<PR>`: the stage is `application/config/version` in `project.godot` (raised
by hand when an MVP stage closes or the code is reshaped), the PR is the last one merged into `main`
(`0.1.67` contains PR #67). CI writes it with `tools/build_info.py` into `build_info.json` (not in git;
locally — `dev`) together with the last 500 changes from the descriptions of the merged PRs (up to 10 pages of 100 PRs; one
JSON line per change); the main menu («What's new») and «Testing» show the version and open them, the page
makes 40 changes at a time and loads the next ones on scrolling. Each change is written in the PR description
in two languages: a Russian line `Что нового [вид]: …` and an English one `What's new [kind]: …` (for a
player, not a programmer; the n-th line of each language is the same change), and optionally in another
language of the game: `What's new (de) [fixed]: …`. The page shows the game's language, else English, else
Russian (`SettingsMenu.change_text`, the field `texts` of a change; `text` is the Russian one). The kinds:
`новое`/`new` (the default), `улучшено`/`improved`, `исправлено`/`fixed`, `оптимизировано`/`optimized`,
`ядро`/`core` (code moved, tools, tests); a PR that does several things gives a line for each, for example
`Что нового [исправлено]: Костёр больше не гаснет под крышей.` with `What's new [fixed]: A campfire no longer
goes out under a roof.` Old PRs have only the Russian line.

A frame of software WebGL in CI takes a second and more (the desktop's 4 to 11 s, by the machine it got) and what a key or a tap does comes with the next one, while the page itself is free (since 2026-12-23; before, it stood till the frame was drawn, and a tap waited with it): keep the events in the smoke test few, wait for what they bring (`answer`) instead of a time, and for a control that stands still (`settled`) before a tap on a page just opened. A newcomer's game opens the controls card a dozen frames after the menu has gone: the desktop does its steps before it comes, the phone closes it first. FPS in CI means nothing.
