# The journal, consent and the «Debug» windows

Status: ACTIVE. How the game, the server and the engine tell of their work, where it is kept, and who may see
it. The player's side (what is collected, the consent) is in [../PRIVACY.md](../PRIVACY.md).

## The journal

`src/shared/log/journal.gd` (static, one journal a process; a single game's server writes into the client's):
an entry is `[ms from the start, level, category, text, detail]`.

- Levels: `Journal.error`, `warn`, `info` (printed too: the engine's log, the browser's console, the server's
  terminal; errors and warnings to stderr as `ERROR: <category>: <text>`), `debug` (only the journal: never
  printed, the console of a phone's browser is slow).
- Categories: `Journal.CATS` lists them with who tells what (`start`, `world`, `net`, `server`, `save`, `mods`,
  `perf`, `ui`, `sound`, `input`, `game`, `act`, `report`, `view`, and from the engine `engine`, `script`,
  `shader`).
- `detail`: the entry tells of the player (the world's seed, the place, the server's address, the actions, the
  messages with names). Only «Help improve the game» shows such entries; the rest is anonymous. Such an entry is
  printed only where the print is not kept (`Journal._echoes`: the browser's console, a server of its own, a
  headless run); in the player's game on a computer or a phone the engine's log file would keep it past the run.
  A password is never told.
- The engine's messages come in through `journal_logger.gd` (Godot 4.5's `Logger`, `OS.add_logger`): every
  `print` that is not the journal's own echo, the engine's errors and warnings, the scripts' runtime errors and the
  shaders' failures, with the script's frames (`push_error` names the GDScript line, not `variant_utility.cpp`).
  The user's folders are cut out of their texts and of every entry (`Journal.scrub`, `~`), and of an anonymous one also
  the folders that name a world or a player (`saves/…`, `maps/…`) and the servers' addresses (`wss://…`): the anonymous
  part goes into a report everyone can read (below). The unseen mark that begins a phrase with values (`Lang.LINE`,
  U+001E) goes too: an app the report is pasted into warns of hidden characters. It may be called from any thread: it only appends, under a mutex.
- Memory: the last `KEEP` (4000) entries. File: `user://journal/<date>-<time>-<role>.log`, only the anonymous
  entries (never `detail`), the last `RUNS` (3) of each role (`client`, `server` for a server of its own), the
  oldest removed at `begin`. Written every `FLUSH_MS` (10 s; 60 s in the browser, where each write stores the
  whole file in IndexedDB again) by a task of the engine's `WorkerThreadPool` where the build has threads
  (`Journal.can_thread`, by `TableLock.threads`: a PC, the Android app, a server; a PC's virus scanner held a frame
  ~75 ms at the file's closing, 2026-12-14), at once when the app goes to the background (`flush(true)`) and on closing (`end`, which
  writes `# ended at …`: a file without it ended by a crash, a killed app or a closed page); only the main thread
  writes, one write at a time, the task before waited for. «Аналитика → Система» tells how many writes and the
  slowest (`Journal.writes`, `slowest_write_us`). Past `FILE_MOST`
  (2 MB; 512 KB in the browser) only warnings and errors go in. «Clear all data» leaves the journal (like the
  engine's `logs`).
- A line: `   12.345 W* net: text` (seconds, level, `*` for detail, category). The file starts with
  `# <role> · <build> · started <time> · <OS>`. `Journal.line_sink` hears that first line and each line the file gets.
- How the last run ended (`LastLog`, `src/client/ui/debug/last_log.gd`). On a computer and on Android `user://running` lies there
  while the game runs in front: found at the next start, that run crashed (`LastLog.crashed`); what it told last is at the
  end of the engine's log of it. It also holds the last six presses and lifts of a finger or the mouse and presses of a
  key (`LastLog.pressed`, `LastLog.presses` of the run before), each written before it does its work and named as a
  freeze's `tap` is (the button's key or its class, nothing a player wrote), a key by what it does in the game
  (`PerfPanel.key_text`: «key book», «key back»; not those of walking, nor what is typed): a script's call on nothing in a
  build for players ends the game with no word in any log, and the button is all there is to go by.
  A browser keeps no such log, and what kills a page there leaves no word: its part of the code (`LastLog.PAGE`,
  `window.cloeverden_last`) keeps in `localStorage` that the page is in front (`cloeverden_running`, taken away as it is
  hidden, left or closed), the journal's first line and its last 40 (`cloeverden_lines`, by `line_sink`), the presses
  (`cloeverden_presses`) and the error that stopped it (`cloeverden_error`): one of the engine's code nobody caught, after
  which no frame comes (a later line of the journal takes it back), or the graphics context lost (of a hidden page, only
  once the player came back to it). Read and taken away by the next start. Two pages of the game at once share all of it,
  so the second one tells of a crash that was none.
- A load of a world in the browser leaves its steps where a hung page keeps them (`LoadTrace`,
  `src/client/common/load_trace.gd`): from `start_world` until the main menu closes, and in the menu's own scene
  (`start.gd`) from the rest of the scripts asked for until the world or the window they are for, every step about to begin
  that the code tells through `Journal.trace` (the server's steps, each chunk made or restored row by row, each
  chunk meshed and its parts finished, the frame's parts by `PerfPanel.note`, the moment the world is ready,
  the warm-up's steps) goes at once into `localStorage` (`cloeverden_load_trace`, the last 40). A load that ends, a
  joining that failed and a scene left on the way remove it; the next start reads it (`LoadTrace.previous`) and «Last
  run» shows it. The journal's own file
  reaches IndexedDB a minute at a time, so a page hung earlier left nothing (2026-12-09: a saved world stood
  still at 18 % with the seconds stopped). `Journal.trace` costs one call when nothing listens.
- The code never prints by hand: `tools/lint.py` fails a `print(` / `printerr(` in `src/` outside `src/shared/log/`.
  Each part tells its category; an entry about the player passes `detail = true`.

What is told: the start's steps and the world's readiness (`main.gd`, `StartTimes`), the minute's frame
statistics (`main._report_fps`, `fps … | <PerfPanel.summary>`), freezes at most once a second (`PerfPanel`; a freeze within 1 s of a press or lift is marked `tap` with what
was under the finger, `PerfPanel.tap_text`: the tip of an icon button or a button's text, the nearest names
given in the code, «world» off the interface; in the browser a tap's own work, a window opening, can come inside
the page's touch callback and show as browser time with `touchend@touch_cb`; a freeze of the paused game, under its menu
or a window over it, is marked `pause`),
auto quality, saves, mods, joining and leaving servers, the server's terminal lines, its load and its long ticks
([network/server.md](network/server.md)), every request to the rules
with its answer and time (`Connection.request`, `act`, detail; the chat's and signs' texts are not kept; the same
request within 5 s only counted, `again ×N`; the pickup's, asked every half second and always true, never:
`Connection.UNTOLD`), the messages shown to the player (`HudMessages`, detail: one line a frame, the first 3 and
`and N more`), consent changes, «Report a problem» marks.

## Consent

`Settings.analytics`, `Settings.improve` (only with analytics), `Settings.consent` (when and by whom each was
given or taken back), saved in the section `privacy` of `settings.cfg` with `PRIVACY_VERSION` (a newer policy
takes them back), apart from the settings: «Defaults» never touches them. `Settings.set_consent(which, on, by)`.
The developer mode (`set_testing(true)`) gives both (the owner's pick, 2026-11-30).

A consent given to an older version of the policy holds no more: `Settings.asks_again` tells which one, the main menu asks
for it anew once (`MenuPages._ask_consent`, `consent_window.gd` with `anew`: what is new, the whole policy at a tap), and
the old record stays in the file until it is answered. Who never gave one is not asked.

The settings' «Other» → «Privacy» has the two switches and «Privacy policy» (page `privacy`). Turning a switch
on opens `consent_window.gd` (a kit window: the short text of the option, «Privacy policy» shows the whole text
in place, «Cancel» and «I agree» alike); nothing changes but on «I agree». Turning it off is at once.

The journal is kept whatever the consent (it never leaves the device by itself); without consent there is no «Debug» in
the settings' «Other», and only the report after a crash or a long freeze shows its anonymous part (below).

## The windows

With «Analytics» the settings' «Other» gets the section «Debug» under «Privacy» (`SettingsMenu.diag_rows`, the
owner's pick 2026-11-30: no tab of its own): «Analytics» and, with «Help improve the game», «Detailed data», and a
note that the data stay on the device; then the section «Benchmark» (`_bench_rows`, below; under «More settings»,
`MainOptions`). Both windows are pages of
the settings window (`analytics`, `details`) with the tabs of `DiagReport.tabs`, as tall as the settings, a long tab
scrolling; the tabs are pictures (`DiagReport.TABS`, `UiStyle.ICONS`), the one shown with its name, a count beside
freezes and errors (the user's ask 2026-12-02: six names do not stand across an upright phone); «Clear tab» (two taps) on Freezes (`FreezeLog.clear`), Errors, Journal and Marks (`DiagReport.CLEARS`: these show and copy only what came after the tap, the journal keeps it all); their contents come from
`src/client/ui/debug/diag_report.gd`:

| Window | Tab | What |
|---|---|---|
| Analytics | System | the build, the device (model, screen, window, GPU, driver), the processor (name, threads) and the device's memory (all, free), the language and graphics settings, draw calls, objects, video memory (static memory only when the engine counts it: a debug build), chunks, the browser, how it draws and what keeps the device's screen on in it (`RunReport.screen_kept`), the start (`StartTimes`) and the starts before, how much the engine keeps of the shaders on the disk and what was cleared at this start (`Leftovers`, not in the browser), the link without its address, the shader probe's results, the run's error count and its journal file's writes (how many, the slowest) |
| | Freezes | `FreezeLog`: the usual frame, then each band (from 200 ms, 100–200, 50–100) under a strip, the worst first; in the copy a run of 3 or more small freezes alike (the same biggest part, at most 60 s apart) is one line, the first of them with `(×N to m:ss, a–b ms)` (`DiagReport._grouped`) |
| | Errors | this run's anonymous errors and warnings, the newest first, a repeated one once with `×N` |
| | Last run | the journal's file of the run before: its header, how it ended, its errors and warnings, its last 40 lines (all without detail; the minute's fps line only the last time), the last steps of a load of a world that never ended (`LoadTrace`), then the end of the engine's log of it (`LastLog`, PC and Android, the user's folders cut out; its fps lines only the last, the lines the journal's last lines hold left out, `RunReport.not_in`; in a browser what the page kept); `RunReport.last_run` gathers it, for the report below too |
| | Benchmark | only after a run (`DiagReport.BENCH_TAB`): the last report, a short line a case on the tab, the whole copied |
| Detailed data | Game | how it is played (`PlayLog`, below): what the time goes to, what was tried and left or never tried, the first times, deaths and refusals, the last visits, then the last actions, those before a crash too; «Clear tab» erases it all |
| | Place | the world (seed, options), the player's cell, the camera, the time, the weather, the light, the air, the server's address over the net («System» tells a game's own loop) |
| | Mods | the mods on, their versions and bundles, the files' hash |
| | Settings | the settings changed from their defaults (`Settings.DEFAULTS`), a line each, the test settings changed |
| | Journal | every entry of the last 10 minutes, the newest first (at most 300 shown; all copied), without what other tabs hold: the freezes and the minute's fps line (`perf`; «Freezes» has them, its `m:ss` the journal's seconds), the shaders' summaries («System»: the warm-up's; in the browser how those built beside the world went, `ShaderQueue`; what the menu made ahead, `WorldAhead`) |
| | Marks | «Report a problem»: a field for a few words and the button; the mark is an `info` entry of `report` with the words, the cell and the usual frame (`DiagReport.mark`) |

Under the tabs: «Copy tab» (the tab under the header and its heading, `DiagReport.tab_text`), «Copy all» (`DiagReport.page_text`: a header `# Cloeverden <version> ·
<commit> · <date>: analytics|full report, <now> (started …)`, then each tab under `## <Heading>`; «Detailed data»
copies the analytics' tabs too, so one paste tells everything), «Share» (that text as a file).
The copied text is in English (internal text) and reads whole in a chat with Claude or an issue; only the journal's
quotes of the messages shown (a key, or the line as the player read it) and the marks' words keep the player's
language.

«Share» (`Share.file`, `src/client/common/share.gd`) gives the text of «Copy all» as the file
`cloeverden-<benchmark|analytics|full-report>-<version>-<date>-<time>.txt` (`DiagReport.file_name`): another app may keep
only the beginning of a long message (a benchmark copied on a phone on 2026-12-24 came as its first 4096 bytes). In a
browser it goes through `navigator.share`, and one that shares no files saves it; where there is no sharing at all (the
browser Xiaomi puts on its phones, 2026-12-26; Firefox on a PC) the button is «Download report» and saves it
(`Share.takes_file`). In the Android app it goes through the system chooser, the file lent from the game's own folder
([android.md](android.md) «Files of the shared storage»).

### How it is played

`PlayLog` (`src/client/game/play_log.gd`, `game.play_log`; the user's picks of 2026-12-27) counts, over all worlds of the
device and only with «Help improve the game», what the player does. It is the client's alone and asks nothing of the server:

- An ask answered with something (`Connection.answered`) is a deed (`ASKS`; the blow's and the action button's by the tool
  in hand, `HELD`) and keeps the time on it for `GOES_ON` s; between deeds the time goes to the bag, walking or standing.
  A new request the player makes by hand gets a line in `ASKS`, a new deed also `[play_do_<deed>]`.
- A message of the screen within `SAID_MS` of an ask refused is why: only its key is kept, never the values (a name).
- Likes and dislikes are a guess: the time, what was done at most `FEW` times long ago (`left`), what never (`untried`).
- Not counted: the benchmark's world, a bot, the time under the menus.
- Files in `user://play/`: `play.json` every 30 s of play; the player's lines of the journal (`Journal.detail_sink`) every
  10 s, 60 s in the browser, in `FILES` files of 15 minutes, so 30 to 45 minutes outlive a crash. The consent taken back
  erases them (`forget`).

The player sees the summary in their own language in «How I play» (`play_window.gd`, `play_page.gd`), opened from «Debug» and
from the button by the cross on the bag's character tab, both there only with the consent.

### The report after a crash or a long freeze

A report leaves the device only by the player's press, once they were shown the whole of it, without the consent
(decision 241, backlog 2ч item 4; the look and the texts are the user's picks of 2026-12-22 and 23).

- After a crash (`LastLog.crashed`) the main menu, its own scene too, has «Send a report» («crash» at its end) until one
  is sent or the game is started again.
- After a freeze of 5 s or longer (`PerfPanel.stalled`; one of 2 minutes or longer is a device that slept, a page's time
  in the background is not counted) `HudMenus.offer_report` tells of it: the first one by a card among the asks
  (`AskList.offer`: 20 s, never «missed»), the next ones by a line over the game while the card was closed or left alone;
  a report sent brings the card back (`freeze_quiet` of the settings). The pause has «Send a report» from then on. Not
  told: a freeze of the loading, the shaders' warm-up or the benchmark, and of a browser that draws without a graphics
  card (the menu's own warning says it).
- `ReportWindow` (`src/client/ui/debug/report_window.gd`) says why, that GitHub shows it to everyone, what is not in it, has a
  field «What happened?» and the whole text (`RunReport.text`, `src/client/ui/debug/run_report.gd`): the device, how the run
  ended, its errors, its last lines, what was pressed last, a freeze's longest ones; the anonymous part of the journal
  only. «Copy» copies it.
  «Send» copies it and opens GitHub's page of a new issue inside the same tap (a browser lets no other moment open one),
  then says what became of both and the steps left there; a browser that refused the page or the clipboard is told of in
  words.
- The link (`RunReport.link`) carries the form `.github/ISSUE_TEMPLATE/crash.yml` (it puts the label `crash` on), a
  title in which the same crash reads the same for everyone (`RunReport.signature`: the error with `N` for its numbers
  and its place; with no error told, what was pressed last), and as many of the last lines as fit: 4000 letters, 2000 on Windows (the way through GitHub's signing
  in loses a link over about 4800, Windows opens none over 2048). On a phone the same goes into `body` as well: GitHub's
  app takes the link, knows no forms and drops the label. The form's fields are found by their ids (`short`, `report`):
  rename them in both places.

The developer's tools live in «Testing» → «Debug»: «What is drawn», the draw calls, «Shader probe» (its page
goes back to «Testing»), the interface's gallery, «Try the report» (`PerfPanel.try_stall`: the windows close and the game
really stands still for 6 s, so the card, the report and GitHub's page can be tried on a device; the report's title ends
with «a test of the report»), and under «Danger» the probe from its start and «Clear all data».

«Benchmark» («Other» → «Benchmark», with the consent of «Analytics»: its report is a tab of that window;
`src/client/ui/bench/benchmark.gd`, its plans `bench_plans.gd`, the user's asks 2026-12-01, 2026-12-02, 2026-12-10 and
2026-12-13), in two parts (the user's ask 2026-12-29): «Short checks» (`BenchPlans.SHORT`), a button each, one at a time, two or
three minutes: «Quick check» (`bench_quick.gd`, below), what matters most, left as it is so that versions can be compared,
and the checks made for a question of the day, taken out once it is settled (none now; the last was #2009's «Scale», what the smallest
pixel costs: a pattern for the next, whose cases may be timed whole with settings of their own, `kept`, and go by turns on a
walk); and «Detailed runs», a switch for each (`BenchPlans.KINDS`, any of them together; under them how many cases those turned
on time and about how long on a phone, `BenchPlans.estimate`) and «Run the benchmark». Either button, on a
second tap, saves the world being played and starts the game again in the benchmark's own world (`BenchLand`, seed
`WorldStore.BENCH_SEED` -3, `content/core/bench_world.yaml`: the same land on every device, made anew for each run
and never saved, `SaveGame.bench_next`; not on a server, whose world it would leave). Once that world is in play the
game goes through the run's cases by itself, a line over the screen telling which (a tap on it
stops the run; while it runs, «Other» tells the case in place of the button); then it starts again where it was
started (the same world, the player where they stood, or the main menu) and opens the report there. Nothing harms
the player meanwhile (the playtest switches `Benchmark.SAFE`: no hunger, thirst, tiredness nor drowning, cold, falls,
blows or beast attacks, the walk through everything off but in the walks; put back after). Each case is one change from the base (the
settings as the game comes, the world's pine wood, noon, clear weather).

A run plays with the settings and the playtest switches as the game comes, not the player's (the user's ask 2026-12-28), so that
runs are set side by side whatever was turned on: `BenchSettings.set_aside` before the benchmark's world is made
(`SaveChoice.choose_world`), `take_back` at the end. Only `BenchSettings.KEPT` stay the player's (language, measures, volumes, the
window, lists of things) with what «New world» makes; a new setting is reset unless named there. So the quality is «high»
with «Auto» held, on a weak device too, and the body's moves are not checked twice in the developer mode. A save meanwhile
keeps the player's own (`saved_over`), so a run cut short loses nothing; playtest switches never saved are carried over the
two restarts (`leave`, `give_back`). The report's head names the player's own settings that differ.

Each case belongs to one run (`of`). The whole run is one list in the order it is timed (`BenchPlans._all`): the
forest by day, its morning, evening and night, a walk away from it, the lake, the campfire, the ears. A run keeps its
own cases and the anchors they are set against, whoever's they are (`BenchPlans._needed`: the forest's night and the
torch for the shadows' torch steps), so a place is gone to once, an hour set once, and no case is timed twice when
runs go together. Every run times the world built on arriving in the forest and the base there. What tells was judged
by the devices' reports (Huawei, Xiaomi, a PC, 2026-12-11/12): left out since are the camera turned, the meadow, the
sea, the other places' times of day, cloudy and hail, the switches that do nothing in a clear forest by day, the
sound's case (the sound stall closed without a fix) and the smaller parts of the picture hidden one by one (hidden
together now). The runs:

- **General** (about 18 cases, some 3 minutes on a phone, all in the forest): the trees and their shadows hidden, the
  pause menu open (group «Menu open»: the world behind not drawn once its blur is whole, as played, and drawn all the
  same, as before optimization row 8), the
  sun's shadows the other way (off, or «Low» where the player has none), the group «Drawing», rain and fog, the light
  preset and a pixel a step larger, the forest at night and a torch in hand there (away from fires; the torch given
  into the bag for nothing by `Protocol.CRAFT_FREE`, «Free items» on for that one ask, and the hands put back after).
- **Drawing** (in the general run; `BenchShaders`, plan/optimization_audit.md queue row 2): the stencil marks taken
  out of the opaque shaders (on GL the engine draws every opaque thing once more, depth only, while one marks the
  stencil: this times that prepass; Android's Mobile renderer draws none, yet the Huawei's Mali-G76 gained 10.6 ms
  from it, 2026-12-13, so «Graphics» splits it), the trees' crowns throwing their empty
  texels away late, as before SHADERS-3A (`tree_volume.gdshader` `ALPHA_LATE`: what the early test saves; the same
  picture), the crowns laid out as before SHADERS-3B (`TreeVolumes.set_crowns_before`: their cards in no order and
  each leaf clump's card its whole module, as before `tools/art/trees/src/order_crowns.py`; the same picture; the
  chunks' trees drawn again for it and after it), vsync off (`DisplayServer.window_set_vsync_mode`; not in a browser, which shows its frames at the screen's
  rate), the frames held steady («Graphics»: `fps_limit` steady, the cap taken at once from the base's frames; the line
  tells the cap and the share of frames off the median by over a quarter, against the base's). A changed shader is changed in place on what the world draws, settled longer while it is built again, put
  back after with a settling for the next case (unless that one changes the shaders too and settles longer itself).
- **Shadows**: the other steps of «Shadow quality» in the forest by day and at night with the torch in hand, by the
  campfire at night and in the ears at night from «High» (the plants cast from a fire from that step; the lower ones
  are the campfire's), each set against the player's own step there; by the campfire at night also with a figure
  walking round the player (`BenchWalker`, on `PixelView.LAYER_MOVING`), then the same lit by the real shadow as the
  animals were before optimization row 24 (`PixelView.moving_lit`: the campfire's cube drawn again every frame one
  moves), with the kept real
  shadows not drawn again (`ShadowRefresh.held`: what redrawing them for the swaying plants costs; at «High», set
  against «High» there, when the player's own step keeps none: a phone's run at «Off» timed nothing kept, 2026-12-12),
  with those the player stands in drawn again every frame, as for one walking (case key `follow`, `ShadowRefresh.always`),
  with a torch put in the left hand and taken out every `SWITCH_MS` (500 ms), and with the figure's right hand in the
  bag's window pressed and let go by the mouse as often (`InventoryWindow._tap_person`; on a PC such taps stood
  40–55 ms of «engine», 2026-12-11, ~15 ms after #1272 with «draw» waiting less, as a frame that waits for the GPU
  does; the marks then named the bag's figure, which made a texture anew on each change, ~40 ms of `engine scripts`
  in those frames, then drawn into its one texture and kept by what is held, 2026-12-13; left then one frame of ~75 ms
  a run between the frames, «browser»: not the journal's file, which a task writes since 2026-12-14 (its slowest write
  1.8 ms on that PC), but `rest: input`, the tap's handler drawing a sheet kept into the texture shown, which the
  driver held till the frames queued that draw it were done, ~3 frames, 2026-12-16: now a texture of a ring the screen
  has left; the one frame stood all the same, ~90 ms, with no picture sent in it, v0.5.1434, 2026-12-17: so the
  tap's handler is timed, `PerfPanel.begin_handler` … `end_handler`, with its steps, `step_in` … `step_out`, each
  without the steps inside it: `window` the bag's window shown anew, `figure` the figure in it, `hotbar` the hands
  and the hotbar, `action name` what the action button says, the rest `other`; from 4 ms it is marked `bag tap`
  with its time and its three longest steps, and it is a piece of its own in the split of the time between the
  frames), and by the campfire at night with the light of no energy put out (`Sky.show_ever_light`, Compatibility:
  from «High» every light there casts its own shadow, so before that light the things by the fire had no omni light
  left for their first pass, and now that pass holds the engine's omni loop beside the shadowed light's code; a PC's
  GTX 1650 drew the campfire's night 21.9 → 28.3 ms on the GPU from v0.5.1379 to v0.5.1434, «Medium» and below
  ~0.7 ms more: the case tells whether it is this light), each set against the night there and followed by a line of
  what each switch cost: the slowest of
  the 4 frames from it on, on average, its parts, the game's code in it and in how many of them each of `PerfPanel`'s
  marks came (`Benchmark._after`; `ui atlas`: the interface's page of pictures sent to the graphics card,
  `UiAtlas.sends`; `glyphs`: glyphs the interface's font drew anew, counted only while a benchmark takes the frames;
  `figure preview`: the bag's figure built anew, `FigurePreview.built_us`; `figure picture`: its pictures sent to the
  textures of its ring and their time, `FigurePreview.sends`, `send_us`; `engine scripts` / `engine redraws`: where
  an engine's part over 4 ms and twice the usual one went, the other nodes' `_process` or what the engine did after
  them up to the drawing (deferred calls, redraws, layout, nodes freed), split where `PerfPanel`'s own `_process`,
  the last of the frame's, ran; `rest: frame end` / `rest: input` / `rest: physics`: off the web, where a time
  between the frames over 4 ms and twice the usual one went, the engine's end of the frame before with the
  system's messages, the input events handled or the physics steps with the calls deferred to them, split at
  `PerfPanel`'s first `_input` and first `physics_frame` after the drawing, a handler timed there a piece of its own
  and its own mark when it is the longest; `objects`: many more or fewer things drawn). A case's line names its
  longest freezes with their biggest part and their marks, each with what it says, cut to `Benchmark.SAID_MOST`
  characters (the tap's mark without the control under it, which the case names).
- **Graphics**: the other sizes of the sun's shadow map, the sun rays and the haze at the edge the other way (the other
  switches act only in rain, fog, the morning or by a fire, or were measured: the light trees), parts of the picture
  hidden (`RenderToggles`: the ground; the grass and the bushes; the crowns' node and its shadows; the animals, the
  player and the effects together; the search for their new nodes, `RenderToggles.still`, left off while timed), the
  interface, the other quality presets and a pixel a step smaller; the stencil marks taken out of the trees' shaders
  alone, their crowns' alone, their wood's alone and, the control, every shader built again unchanged
  (`BenchShaders` `stencil_trees`, `stencil_crowns`, `stencil_wood` and `same`: what
  changing a shader in place costs by itself, as one GPU may gain from it alone; optimization row 13); then the town of the benchmark's world by day (96
  things in rows, set against the forest's base) and there its things drawn unmerged, a mesh each and casting
  themselves, as before optimization row 16 (`Props.unmerged`, waited for `Props.redressing`).
- **Weather**: downpour, storm, snow, blizzard and dense fog (settled at once by the cheat `weather_now`, what each
  left on the ground put back after), a forest fire at its most round the player (the cheat `wildfire`:
  `Wildfire.light_round` sets the 10 trees nearest the player alight and the grass round them, as many columns as
  burn at once, the player's column and the eight round it clear, and `Wildfire.hold` keeps them as they burn:
  nothing spreads or burns out while timed, so it times the flames, sparks, smoke and light of all a client draws;
  settled as long as a new hour, for its smoke to rise in full, then put out with nothing burnt and
  `BenchPlans.FIRE_FADES_MS` waited for its smoke to die out), the forest in the morning and in the evening.
- **Water**: the lake by day (set against the forest's base) and its other «Water» steps by day, then at night (group
  «Water at night», set against the night there, whose line names the moon's path, the mushroom and light cells' lights
  burning, the sea's glow, the ground fog and the wisps) each part the water at night may cost switched off in turn:
  the water itself, the moon's path, the mushroom lights, the light cells' lights, all small lights, the moonlight,
  the wisps, reflections, glints, waves, steam, rings, the sky's fog and glow, the ground fog, the haze at the edge
  and the lower «Water» steps (`BenchPlans.WATER_NIGHT_HIDDEN`; the Huawei's 208 ms there, 2026-12-11; optimization
  queue row 1).
- **New** («Новинки», the user's asks 2026-12-17: a run kept up to date with the latest things that may cost a frame,
  that finds the one that costs however many came at once): the place `novelties` of the benchmark's world, rows of
  the latest things in a clearing of the pine wood (`content/core/bench_world.yaml` `novelties`: the hives with their
  bees, a wind chime, a sundial, a greenhouse, a pumpkin lantern, a jar of fireflies, rugs, a scarecrow, the training
  straw, the figurines' shelf, the yard's coops, feeder, waterer, nest and haystack, a spinning wheel, a churn, a cheese press with young cheese in it, a pillow, a soapstone stove burning, a campfire with food round it, the arch of tusks, an ice lantern, a canopy bed, a tall clock, a lamp of a meteorite's stone, druses of the gems; their lights lit). Their day is set against the forest's base; against it, group
  «Novelties»: all of them left out, then each kind of thing left out in turn (`Props.leave_out`: drawn as if gone with
  all the client does for them, their lights, bees, chimes; the world keeps them: what a case gains is what that thing
  costs); the place `reef`, the beach of a warm far island with its coral reef north (the plan's `islands` 1):
  its day against the forest's, then with the grass and the corals hidden against it; the novelties in a storm's wind
  and under the photo mode's noir filter (`BenchPlans.NOVELTIES`, case key `photo_filter`: its grade pass) and with the morning's hoarfrost held (case key `hoar`, `Sky.hoar_pin`), a morning's dew (`dew`, `Sky.dew_pin`) and the diamond dust of a hard frost held
  (case key `dust`, `Sky.dust_pin`), with a ground blizzard's trickles of snow held (case key `blown`, `BlownSnow.held`), with a fight's effects one after another and the camera backed off (case key `fight`, `FightFx.hold`), with a snowfall in depth held (case key `snow_deep`, `Snowfall.held`), with the rain, hail, sand and ash before the viewer held (case key `fall_deep`, `NearFall.held`), with a waterfall's rainbow held (case key `fall_bow`), with the steam after a summer rain held (case key `land_steam`, `Steam.held`), with a hot spring's steam held (case key `spring_steam`, `HotSprings.held`), with a yard of 24 hens, then of 24 sheep, then of 24 cows round the player, a mark over each (case keys `flock`, `flock_gives`, `BenchFlock`), with eight kites flown round the player in a storm (case key `kites`, `BenchKites`), with twelve beasts walking past, a hunter's whole trail behind each (case key `trails`, `BenchTrails`), with whirls of dust and of leaves held round the player (case key `whirls`, `Effects.hold_whirls`), and with «Chromatic aberration» and a strong «Soft glow» on (case key `values`:
  their taps in the grade), in a thick fog that one running round the player keeps parted (case key `fog_ways`, `FogWays.held`) and with the things drawn without their contour («Object outlines» off: what the case gains
  is what the contour costs) and with the border of the peaceful circle laid by the player (case key `peace`,
  `Land.take_start`) and with the glow round the storages a search finds, their pins over them (case key `glow`) and with a gem card alive over the whole screen (case key `card`, `CardViewer`: its shader at
  every pixel; `made`: put together just now, `find`: a thing of a collection got, turning in the light before its card; `paused`: as in a world of one's own, the game paused and the world behind not drawn, `server`: the world going on, its picture standing still, as on a server, while the others stand over the running world, drawn and not blurred) and with the pins that tell what the chests hold, one over every thing here (case key `pins`,
  `Hud.hold_pins`), with the lock drawn shut on the action button and a quarry's edge on the ground (case key `lock`, `Hud.hold_lock`), and by the lake's shore (place `water`, case «lake shore, day») a frost's steam over open water held against its day there (case key `steam`, `WaterEffects.steam_pin`); the place
  `steppe`, a meadow of this world made a steppe (the plan's `lands`: [biome, place, cells round it]): its day, then
  the steppe in bloom held at its height against it (case key `phenomenon`, `Settings.set_phenomenon`: the bloom with
  the most plants, 3.4 a cell instead of 2.1); the place `river`, by its rapids: its day, then the salmon run held at its
  height against it, timed once twenty of its fish have come (case key `comes`, `_come`), and by the lake's shore a wedge overhead with its
  soft shadows, timed once three of its birds are near; then the novelties'
  night, against their day, each light
  left out in turn, the northern lights held on (`NOVELTIES_NIGHT`, `Effects.hold_air`) and a crater's blue fires round the player
  (case key `crater`, `Effects.hold_crater`), the crescents of an eclipse by day (case key `eclipse`: the share of the sun covered, the cheat of that name), a meteorite coming down before them again and again (case key `meteor`, `Effects.hold_meteor`) and the light and the sparks after a death (case key `way_back`, `Sky.hold_way_back`)
  and the player's shadows from the fires near drawn every frame, as for one walking (case key `follow`), against their
  night. A
  feature thread adds its thing to the rows and, where neither the day nor the night shows its cost, a case to those
  lists (CLAUDE.md «Performance of a feature»); a thing that cost nothing over a few device runs leaves.
- **World**: the far chunks let go of and built again at the budget the frame allows here and (where that is more, on
  a PC) at the phones', and a walk of 30 s up the screen (north) from the forest through new land as with the keys
  held (`Controls.bench_move`) walking through everything (the playtest switch «Noclip», `Body.noclip`, where cheats
  are taken: a PC's walk without it stuck on the trees after 11 cells, 2026-12-13; else a step aside where something
  stops the player, `Benchmark._steer`) with the world built as in play: the cells walked, the share of frames with a chunk on the screen not built yet
  (`ChunkStreamer.lagging`), the time till the screen is whole after it (at most 20 s), the far chunks' budget.
  Then the windows (group «Windows», optimization row 18): a step every `SWITCH_MS` (`Benchmark._window_step`, two
  rounds of 14): the bag opened (grown to one of every thing by «Free items», `Protocol.GIVE_ALL`, where cheats are
  taken, put back after, the torch of the later cases given before it: the bag back to its own slots stays full), a thing given into it, closed, the settings opened (with every option, `all_settings`), their six sections, closed, the
  knowledge book opened, its animals' tab, closed; the line after the case says what each step cost (`_after`). Then the
  same with every window built whole each time, as before (`InventoryWindow.whole`, `SettingsMenu.keep`,
  `Hud.keep_book`; the cells' setters still draw only what changed).

**The quick check** (`BenchQuick`, the user's ask 2026-12-26: «only the most critical, in two or three minutes, with the
most covered») goes by itself, not with the runs above. Over half of a long run goes on the trips between its places, the
world built round each and the shaders built for a case, not on timing, so the quick check has none of it: it comes into the
world in the forest (`BenchLand.come_to`), walks to its second place, a case of its own, and has no case that needs shaders of
its own. It times about 20 cases, each settled for 0.7 s (a weather 1.5, the night 2.5) and timed for 2:

- the forest by day, the cases marked `quick` in `BenchPlans._all`, under the names they have in their runs, so the numbers
  stand side by side: the base, the trees and their shadows hidden, the pause menu (it tells the screen's rate), an autosave,
  the world turned, ten tops dug; and the windows opened, one round, the bag as the player has it (grown to one of every thing
  it stood still for seconds before the case);
- a walk of 10 s through new land to the camp;
- the camp (place and block `camp`, group «Camp by the lake»): a lake's beach by a wood with a campfire, a lantern and the last
  things of the `novelties` list, so whatever a feature thread adds there comes here by itself, all in a phone's upright
  picture. Its day against the forest's, a storm, a blizzard (the first snow of the run), its night with a torch in hand; then
  that night, where a frame is the dearest, without the small lights, with the real shadow of the nearest light alone
  (`Effects.nearest_alone`; where more than one casts one, from «high» up), without the trees, the water and the things, in a
  storm, with a pixel a step larger.

What a part of the picture costs is timed by turns (`Benchmark._by_turns`): within one case the part is hidden and shown again,
nine turns of half a second, thirteen at night, the first 0.15 s of each left out while the picture settles, and every turn
between two of the other side is set against those two (`BenchPace.change`): the frame's time, and what it asked of the
processor by the turn's own yardstick (below). A turn the device was slow in as a whole, or quick (off the middle one of its
side by over 15 % and over 4.5 times what the turns there mostly are, `BenchPace._slowed`), is left out: on a phone (0.6.1896,
2026-12-27) the small lights came out at 6.9 ±6.0 ms, the parts timed after them within ±0.8 to 1.6, while the picture drawn
was the same in every turn. The report says how far each is off (± twice the standard error over the turns; ≈ no more than
that) and the ms of every turn, those left out in brackets.
Timed one case after another, as in the long runs, the parts came out as the opposite of what they cost: on the first phone
(its browser, 0.6.1885, 2026-12-26) the night was 1.6 ms a frame dearer without its small lights than with them, as the
processor changed its speed within seconds (the same code of the game 6.1 to 10.3 ms).

A device too slow for all of it leaves out cases marked `spare`, those of the larger number first, so as to be back with the
report 165 s after the tap (`BenchQuick.is_late`, told in the report); what a place has not built within 30 s is let be
for all its cases (`Benchmark._let_be`). The report begins with «In short» (`BenchQuick.summary`): the frames a second of each
scene and what it asks of the processor at one speed (below), how much shorter the forest's frame and the camp's at night are
without each part, the stops of 150 ms or more in the cases and between them with what came before each
(`Benchmark._note_stop`: the first snow, the night laid out, a menu made; not the building the run waits for, nor the
benchmark's own work), how long its world took to be in play and the chunks round both places to be built. Then the same groups
as any run's.

**The processor's speed** (`BenchPace`, every run): a phone changes it as it likes, to keep cool, to save its battery or for want
of work, so beside the frames of a case a fixed piece of the game's kind of code, the yardstick, is timed in every other one
(`Benchmark._take_yardstick`; it counts in the frame's rest). A case's line says at what share of the run's best speed it was
timed («processor 62 %»); a drop or a gain whose base was timed at another speed says both and what the processor's part of
the frame (the game, the engine, the drawing's CPU) differs by at one speed; «In short» has that part of each scene as at the
best speed, with the yardstick's ms there, so that two versions can be set side by side on a phone that ran them at two speeds.

The base is timed again before a case once 8 were set against it since it was last timed (`BenchPlans._with_agains`),
and a case is set against the last one before it: what changes as the run goes on (the device heating up, the world still
growing round a place just reached) is not taken for a case's. The places are the plan's (`BenchLand.place`), each a
dry column the player stands on, reached as the «Markers» tab does (`Character.travel_to_column`).
A case is timed once the chunks within reach are built (`ChunkStreamer.left_to_build`; the game paused meanwhile, so
they are built on the loading budget as behind the menu but no farther, `ChunkStreamer.steady`, at most 60 s, 150 s at
a new place) and nothing was left for `Benchmark.BUILT_STEADY_FRAMES` frames in a row (what is within reach is listed
again a frame after a setting changed the picture's size: the user saw cases timed with the world not whole,
2026-12-13), built again after the settling if that brought something (the weather's ground, the trees painted
again; `SETTLE_AGAIN_MS` settled then), the maps and the trees in 3D painted meanwhile while the loading budget
lasts (`ChunkStreamer.steady`; a paint a frame left the cloud's base 474 of them after 150 s), a case timed with
chunks or paints still left saying how many in its line, with the world then held
as it is (`ChunkStreamer.hold`: nothing built, made, painted on the map or let go of, a chunk being built past the
reach let go of, `drop_beyond_reach`, so every case draws the same chunks; the first case, «chunks being built», times the building round the player on arriving in the forest, as in
play, unless fewer than 4 chunks are left, and is not set against the base, which draws more), the shaders its settings
need built a kind a frame (`Benchmark._warm`, `ShaderWarmup.rush`, at most 120 s; the line over the screen says how
many kinds are left, `ShaderWarmup.left`, and that after an update it takes longer: a PC's first start after one
built them 93 s, a kind up to 15 s, the picture standing, and the run was taken for hung, 2026-12-16; the report says
how long in all: left to the game, a kind every 400 ms, a phone's first case with the sun's shadow on came out at
500 ms a frame and the cases after a setting tried had stops «after warm-up», 2026-12-12), the figure's sheet with what the case put in
hand built (`Benchmark._dressed`, `Player.dressing`, at most 20 s: a step a frame, so at a phone's 16 fps the torch's
sheet outlasted the settling and came out as the case's «camera», 2026-12-11) and the picture settled,
for 3 s of the game's own time: sent to the background meanwhile (another window, the app put away; no pause menu
opens over a run, `Away._pause`) the case stands, neither its frames nor the time away counted (`Away.time_away`), and
goes on once the game is back, the report saying how many cases were cut so; the waits for the shaders and the
chunks leave the time away out too: every frame from `PerfPanel.on_frame` (its length, its six parts, the game's code by part), the renderer's
draw calls, objects and primitives, and the drawing of the screen and the 3D view timed by the renderer on the CPU
and the GPU (`viewport_get_measured_render_time_cpu/gpu`, `Benchmark._measure_drawing`; a browser times no GPU). A
case's line says its game's code with what of it is held to the chunks' budgets («budgeted»: the world's making and
building, which a fast device spends too, `Benchmark.BUDGETED`, audit CPU-7A) and its draw with the renderer's CPU,
GPU and the rest waited (the screen's rate, the GPU; audit PLATFORM-2A); on GL the report says that no count has
the depth prepass the stencil marks force (audit DRAW-10). A frame over 50 ms, or over twice the case's usual (median) frame
where that is longer (a phone whose every frame took over 50 ms had every frame set apart and its cases at 0 fps,
2026-12-11; `Benchmark._summed`), is a freeze and counted apart: the case's fps, ms,
parts and counts are of the other frames (one freeze of a second swelled the mean of 3 s by ~20 ms and passed a
switch for the costliest one, 2026-12-02), «all» fps of every frame, and each freeze is listed with its biggest part
and `PerfPanel`'s marks before it (shaders, garbage, upload...), the run's freezes summed in a last group «Freezes»;
the bases' spread over the run is the noise, and a case within half of it of its base is marked ≈. The frame limit is lifted, «Auto» quality held, the real time and weather set aside, the clock stopped and
the camera kept from drifting round as when the game is left alone (`CameraRig.wake`: its culling boxes would hold
the views all round) for the run; everything goes back after it. Tests run it where the player stands (`stay`,
no trip to its world); there, without cheats (a server without them), the cases of the clock and the weather are
left out. The report (internal English) has the base, the device's
screen and settings, the screen's rate (the usual rate the pause menu's frames came near, as it draws next to
nothing: a browser does not say its own, and the phone browser of 2026-12-13 ran at 90 where 60 had been taken;
else the system's; `Benchmark._screen_rate`) and whether the base runs at it, the case from which on the screen showed
fewer frames a second, where it did (a phone keeping cool or saving its battery: its browser went from 90 to 60 at case
85 of 165, 2026-12-24; `Benchmark._rate_fell`: the cases since are set against the frames it then showed, not against a
base timed at 90), the biggest drops and gains against their bases
(where the base runs at the screen's rate and the GPU is timed, as a PC's at its vsync, also «By the GPU»: the cases by
the GPU's ms against their bases', the most changed first, `Benchmark._by_gpu`, one 4 ms or more slower marked), the bases over the run, then each group of
cases under `###`, a case whose game's code takes 0.2 ms or more longer than its base's followed by the parts of it
that grew, the most first (`Benchmark._work_change`); the run ends on its tab of «Analytics» («Back» to «Other»), «Copy tab» takes it, «Copy all» and
«Share» the whole window with it last; it goes to the journal as well.

## Tests and shots

`tests/unit/ui/journal_test.gd` (levels, detail, the engine's messages and the journal's own echo, the run's file,
the runs kept, the report shared as a file: its name, the whole text, the last one alone), `tests/unit/ui/report_test.gd`
(what an anonymous line must not name, the last run and the page's lines, what was pressed last, the title and the link's
length, a consent to an older policy), `tests/save_test.gd` (`_report_alone`: the menu's own scene
after a crash; `_run_freeze`: the card, the line, the pause), `tests/browser_smoke.mjs` (`reportAfterCrash`: a page killed,
the game opened again, the report sent, GitHub's page answered by the test), `tests/frame_test.gd` (no «Debug» without
consent, the freezes' tab, the full report in English
and its tabs, the analytics without the player, «Report a problem», the benchmark: a short run in place, everything
put back, its tab). Shots: `ui-privacy`, `ui-privacy-ask`,
`ui-privacy-ask-analytics`, `ui-privacy-policy`, `ui-privacy-debug`, `ui-analytics`, `ui-analytics-freezes`,
`ui-analytics-errors`, `ui-analytics-last`, `ui-details`, `ui-details-journal`, `ui-details-marks`,
`ui-details-settings`, `ui-details-mods`, `ui-freezes-press` (`tools/shot/shots.gd`; the shot keys `consent`,
`ask`, `mark`, `warnings`).
