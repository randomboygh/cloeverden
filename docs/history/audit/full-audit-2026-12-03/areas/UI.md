# Deep audit 2026-12-03: UI area (src/client main, settings, ui, input, audio, game, common; web_patch.py; lang)

Commit 5e87467. Read-only. Scratch benches are in
scratchpad/work-UI/ (kb_bench.gd, music_bench.gd + fake_sound.gd, atlas_bench.gd, craft_bench.gd).

## What was read / run
- Read: main.gd 150-400 (frame, notifications, input), audio/music.gd whole, music_score.gd compose, sound.gd (unlock, streams, _process, _fade),
  hud.gd 360-620 (update_state), hud_menus.gd (covers, close_windows), hud_messages.gd (toasts), knowledge_book.gd 100-560,
  craft_panel.gd 365-560 + 925-950, inventory_window.gd 955-1075, hotbar_slot.gd setters, benchmark.gd header/start/_go/_remember/_restore,
  settings_apply/store/playtest, keys.gd, controls.gd 60-330, touch_guard.gd, caches.gd, ui_atlas.gd, ui_style statics, item_icons.gd,
  gl_watch.gd, sign_window.gd keys log, camera_rig.gd resize/poll, tools/web_patch.py (main), creatures.gd _process, host_screen/map_view/land_map `_process`,
  perf_panel freeze lists, settings_menu `_fill`/`fit`/`refresh`.
- Run: `tools/lint.py` 0 problems, `lang_check --strict en,ru` 0 problems (4181 phrases). Layering: my own scan found 16 back edges, all in the
  allowed list of `content_test._test_client_layers` (healthy). `grep` for `Lang.t(..) %` / `"[key]" %` : none.
- Benches (desktop headless, Godot 4.5.1): knowledge-book list, music hitch, UI atlas growth, craft refresh. Phone = x4-5 general, x10 GDScript.
- Limits: no browser/phone run, so web audio, touch and keyboard paths are traced only. Per-slot redraw cost of HotbarSlot was not measurable headless.

## Old rows (UI-1..UI-17 of 2026-11-27), checked in code
- UI-1, UI-2, UI-3 (main.gd is now a chain of parts, 17 KB), UI-5 (Z/X/T gated by `_playtest_keys()`), UI-6/UI-7 (build_mode and settings split into parts), UI-10 (keys.gd rebinding exists), UI-11, UI-15 (partly: `Caches` exists): fixed or mostly fixed.
- still open: UI-12 (kit.md line 6 still says "all the game's windows are already moved to the kit"; ~38 ui files do not use kit/window).
- still open: UI-16 (each screen still has its own portrait/narrow rule, 4 `size.x < size.y` forms left in ui/).
- still open: UI-9 (being worked on), UI-8 (23 `is_opening` uses, inline door/window checks not re-counted), UI-13/14/17 not re-checked.
- UI-15 extends: see UI-104 (two caches are still outside `Caches.forget_files`).

## Findings

### UI-101 · High · Performance (phone, late game)
- **What:** The knowledge book rebuilds its whole list on every keystroke of the search field and on every tab change; with a late-game "things" tab (282 rows) one rebuild costs about 110-130 ms on a desktop, so roughly 0.5-1.2 s on the phone, per typed letter.
- **Where:** `src/client/ui/knowledge_book.gd:132` (`_search.text_changed.connect(func(_t): _fill_list())`), `:458-488` (`_fill_list`), `:303-324` (`_ids_of`), `:403-419` (`_keys`), `:265-273` (`_recipes_of`), `:515-536` (`_pic_row`), `:539-549` (`big_icon`).
- **Evidence:** `_fill_list` frees every row (`c.queue_free()`), then for every id calls `Lang.t(_title_of)`, `_pic_row` (a Button with 8 theme overrides when dim), `Kit.dot(b, _marks.any_new(_keys(tab, id)))`, and `_keys` calls `_recipes_of` which scans all `Crafting.RECIPES` (`_recipe_ids`) per row. `_ids_of` itself sorts with `Lang.t` twice per comparison and is called again by `_show_first` on wide screens (`:224-231`).
  Bench (scratch kb_bench.gd, 242 recipes, 282 seen items, all known): `_ids_of("items")` 7-11 ms (median ~11 ms, first call 60 ms cold); `_fill_list()` on tab items: 257 ms first, then 108-130 ms (rows 282); stations tab 6.4 ms (15 rows); creatures 0.4 ms. Headless has no theme/text shaping, so a real client is not cheaper.
  Also `big_icon` makes one `ImageTexture` per item (`ImageTexture.create_from_image`, `:546`), outside `UiAtlas`, so 282 rows are 282 textures and the renderer cannot batch them (the atlas was built for exactly this, ui_atlas.gd header).
- **Why it matters:** The phone freezes for about a second on each letter typed in the book's search, and on opening the items tab; cost grows with the number of items (324 now, content grows). Frame budget rule: nothing map- or list-sized in one frame.
- **Proposed fix:** (1) debounce the search (rebuild 250 ms after the last key); (2) keep the row buttons per id (build once, hide by `visible` on filter and on dim/new changes) so a search is 282 `visible` flags; (3) compute `_ids_of` once per `show_tab` and cache `_recipes_of` by item (index recipes by `makes` once in `_ready`); (4) put `big_icon` into `UiAtlas.add`; (5) a bench in `tests/` with a full-known knowledge.
- **Effort:** M. **Risk:** low (visual parity check). **Confidence:** high for the desktop numbers; medium for the phone factor.

### UI-102 · Medium · Corner case (audio)
- **What:** `Music.update(delta)` takes the raw frame delta. After a hidden tab or a locked phone the next frame's delta can be seconds or minutes, `_time` jumps, and `_play_due` fires every note that was due in that one frame (up to 44 here), each stealing a voice and a web-audio `play()` call; the player hears a burst of up to 8 notes at once.
- **Where:** `src/client/audio/music.gd:129-136` (`_time += delta; _play_due()`), `:191-207` (`while not _notes.is_empty() and _notes[0][0] <= _time`), called from `sound.gd:476-477` with no clamp (`controls.update(minf(delta, 0.05))` is clamped, music is not).
- **Evidence:** scratch music_bench.gd: `m.start("day")` gives 44 notes; `update(0.016)` plays 0; `update(end+100)` makes 44 `streams()` calls in one frame (themes day/fire/dawn: 44/43/42 notes, pieces last 131-517 s). The piece also ends at that frame (`_time >= _end`), so the first thing heard after returning is the cluster, then silence. Whether the browser delivers a big delta after `visibilitychange` is not verified here (Godot web normally pauses; focus-out is handled only for the save, `main.gd:364`).
- **Why it matters:** An unpleasant noise on return to the app on the phone, the exact place "meditative" is the promise. Also `_pad` is re-set per note.
- **Proposed fix:** clamp `delta` in `Music.update` (`minf(delta, 0.25)`), or on a delta over ~1 s call `let_go()`; same clamp for `think`'s accumulator. Add a case to `sound_test.gd` (hitch of 1000 s plays at most a few notes).
- **Effort:** S. **Risk:** low. **Confidence:** high (path and bench), medium (trigger on real phones).

### UI-103 · Medium · Corner case (benchmark leaves the world changed)
- **What:** The benchmark (a ~5 minute run, open to every player who gave the analytics consent, not only developer mode) teleports the player up to 3000 cells away, stops the world clock and pins weather, and only restores all of it at the end of `start()`. Nothing restores on app hide, tab close or crash. Autosave and `NOTIFICATION_APPLICATION_FOCUS_OUT` (`main.gd:364`, `save.flush()`) save the world while the player is at the test place.
- **Where:** `src/client/ui/benchmark.gd:184-222` (`start`), `:516-548` (`_remember`), `:550-580` (`_restore`, returns early when `not _in_world()`), `:357-385` (`_go` / `travel_to_column`); gate `src/client/ui/settings_menu.gd:1414-1427` (only `analytics` consent), `settings_apply.gd:9-10` (`may_cheat()` is true in any world of this device).
- **Evidence:** `_restore` sets `time_boost`, hour, weather and teleports back, but only on the normal exit path. `settings.saved_over` protects `settings.cfg` only (`:521`: "a run cut short leaves the player's settings on the disk"), not the world: the clock `time_boost = 0.0`, weather pin and the player's position are server-side state saved with the world. A phone user will switch app during a 5 minute run.
  On a world this device hosts for friends (`join_url == ""`), `Cheats.apply` changes the clock and weather "for everyone on it" (`server/cheats.gd` header), so guests see a frozen clock and pinned weather for the whole run (not verified with a guest; `Requests.may_cheat` for the host path not traced).
- **Why it matters:** A run cut by the OS leaves the character in a far biome with the clock stopped (world.json), and the original position is lost (`_saved_at` is in memory only).
- **Proposed fix:** write the "before" state (position, boost, hour, weather) into the world's meta at `_remember` and put it back on load if still present; or stop the run and restore on `NOTIFICATION_APPLICATION_FOCUS_OUT`; refuse to start while other players are online; say so in `[benchmark_note]`.
- **Effort:** M. **Risk:** low. **Confidence:** medium (traced; not reproduced on a phone).

### UI-104 · Low · Memory / cache (extends UI-15)
- **What:** Two kinds of caches outlive a mod or server switch. (a) `KnowledgeBook._big` and `_pictures` are static and not listed in `Caches.forget_files()`, so after a hot reload or a join to a server with other mods the book shows the old item/creature pictures. (b) `UiAtlas` is a bump allocator with no free: each `ItemIcons.forget()` makes `_read` re-add every picture, so the atlas grows by one set of icons per reload.
- **Where:** `src/client/ui/knowledge_book.gd:97-98`, `:539-549`, `:552-580`; `src/client/caches.gd:22-26` (no KnowledgeBook); `src/client/common/ui_atlas.gd:34-60` (`add`, `_y` only grows); `item_icons.gd:68-74` (`forget`), `ui_style.gd:178-186`.
- **Evidence:** scratch atlas_bench.gd: after loading all item icons and `forget()` 8 times the page grows 92, 196, 300, 404, 495, 599, 703, 807 px of 4096 (about 104 rows of 512 px, 213 KB RGBA, per reload); at 4096 `add` falls back to one `ImageTexture` per picture and the batching the atlas exists for is lost, silently.
- **Why it matters:** Rare for players (reload / server switch ~ a handful a session), but a dev session reloading mods all day hits the cap (about 38 reloads) and slows the UI.
- **Proposed fix:** add `KnowledgeBook.forget()` to `Caches.forget_files`; make `UiAtlas` free (a `reset()` when `forget_files` runs, after every holder is dropped) or reuse regions by key.
- **Effort:** S (a), M (b). **Risk:** low / medium. **Confidence:** high.

### UI-105 · Low · Performance
- **What:** The craft panel rebuilds its recipe list (sort + `can_make` for all known recipes) on every refresh, and while open it asks `workshop.stations()` and builds a string of its keys every frame.
- **Where:** `src/client/ui/craft_panel.gd:939` (`str(game.workshop.stations().keys()) != _stations_seen`), `:395-475` (`refresh_now`), `:480-486` (`_by_kind`); `src/shared/game/placed_store.gd:496-507` (`stations_near`).
- **Evidence:** scratch craft_bench.gd with 242 recipes: `_by_kind` 1.04-1.57 ms, `can_make` loop 0.5-0.7 ms, so about 1.6 ms desktop per refresh (about 15 ms phone) per inventory change while the window is open; the per-frame station probe was not timed (a `near()` query plus a dictionary and a string a frame, small unless a dense base is near).
- **Why it matters:** A one-frame hitch (about 15 ms on a phone) at each bag change while crafting; not a freeze.
- **Proposed fix:** cache the `_by_kind` order until recipes learned change (`knowledge.recipes()` version); poll stations at 4 Hz.
- **Effort:** S. **Risk:** low. **Confidence:** medium (phone factor assumed).

### UI-106 · Low · Performance / privacy (unverified)
- **What:** `GlWatch` wraps WebGL2 `bufferData`, `bufferSubData`, `texImage*`, `texSubImage*`, the shader calls and `requestAnimationFrame` with `performance.now()` timing for every web player, from the first frame, whether or not the player gave the analytics consent.
- **Where:** `src/client/ui/gl_watch.gd:228` area (`_init` evals SCRIPT), created in `src/client/ui/perf_panel.gd:111` (`var _gl := GlWatch.new()`).
- **Evidence:** each wrapped call does two `performance.now()` plus an extra closure and a switch (`call(f, self, n, ...)`); the instrument keeps counters only, nothing is sent. Cost per call not measured (needs a phone).
- **Why it matters:** The wrapped `bufferSubData`/`texSubImage` are the per-frame upload calls of the instanced meshes; at several hundred per frame a few microseconds each could reach about 1 ms a frame on a phone. The freeze log is used by the owner on purpose, so this is "measure first".
- **Proposed fix:** measure with and without (`?nogl=1` switch or a build flag) on the phone; install the wrapper only when the freeze log or analytics is on.
- **Effort:** S. **Risk:** low. **Confidence:** unverified (what verifies it: F3 panel "browser" part with the wrapper off, same scene, on a phone).

### UI-107 · Low · Corner case (settings file)
- **What:** `settings.cfg` is written in place by `ConfigFile.save` after every `set_value`, `keep`, `set_consent`; a cut write leaves an unreadable file and `load()` then returns on `cfg.load(path) != OK` and the game starts with defaults, dropping the player's keys and consents.
- **Where:** `src/client/settings_store.gd:76-88` (`save`), `:6-9` (`load`), `src/client/settings_apply.gd:143-149` (`set_value`).
- **Evidence:** no temp-file + rename, no `.bak` (the world files have one). On the web the IDBFS sync is delayed (`web_patch.py` SYNC_WAIT), so the window of a half-synced file is real.
- **Why it matters:** Consents returning to "not given" is the safe direction; the lost key bindings and graphics choices are an annoyance only. Low.
- **Proposed fix:** write `settings.cfg.tmp`, then `DirAccess.rename`; keep `.bak`; try the `.bak` in `load()`.
- **Effort:** S. **Risk:** low. **Confidence:** medium.

### UI-108 · Low · Performance / network chatter
- **What:** Every `set_value` (even a volume step) runs `apply()`, which pushes all settings into ~15 modules, and in a world where `may_cheat()` is true re-sends the whole `cheats_of()` dictionary (Protocol.CHEATS) to the server each time.
- **Where:** `src/client/settings_apply.gd:47-141` (`apply`; `send_cheats()` at `:54`, three `RenderingServer.global_shader_parameter_set` at `:117-119`, `Crt.apply`, `set_shadow_map`), `:143-149`.
- **Evidence:** `send_cheats` builds `d := cheats_of()` for all `CHEAT_SWITCHES` and issues `game.net.request(...)` with no "changed since last send" check. Since `may_cheat()` is `join_url == ""` in a single player world, this is a request on every settings tap in every single-player world (the server answers true).
- **Why it matters:** Small cost per tap; but it is also a pattern: in a hosted world, the host's every volume tap writes the world's rules again (`Cheats.apply` sets `clock.time_speed`, weather states from the "once" keys only when sent).
- **Proposed fix:** remember the last sent dict and send only on a difference; apply only the groups whose keys changed.
- **Effort:** S-M. **Risk:** low. **Confidence:** medium (apply cost per tap not timed).

### UI-109 · Low · Docs / rule
- **What:** `Kit.title` is still a big amber title (`FONT_SIZE_BIG`) used by the pause menu, settings, host screen, map, content editor and `Kit.window` headings, while the audit's UI rule list says "no big titles". I could not find the rule's text in the repo docs (`docs/systems/ui/kit.md` does not state it), so the rule lives only in the owner's checklist.
- **Where:** `src/client/ui/kit/kit.gd:46-50`, users: `hud_menus.gd:309`, `settings_menu.gd:210`, `host_screen.gd:181,184`, `map_view.gd:109`, `editor/content_editor.gd:97`, `kit/window.gd:56`.
- **Why it matters:** Either the code or the written rule is stale; new windows copy what exists.
- **Proposed fix:** write the rule in kit.md with its exceptions, or drop `Kit.title` from the windows the owner meant. Ask the owner which.
- **Effort:** S. **Risk:** low. **Confidence:** unverified (the rule's scope).

## Healthy (leave alone)
- HUD per frame: `update_state` runs the slow part every 0.1 s (`hud.gd:477-540`), clock text every CLOCK_EVERY, Label text setters guard no-ops; toasts coalesced per frame and capped at 3 (`hud_messages.gd:27-42`).
- Nothing sounds before the first tap/key: `Sound.unlocked` starts false on web, `input()` is called from `Main._input` (before the GUI eats it), `play`, `play_later`, `_fade`, music, steps, voices all check it (`sound.gd:70,232,288,328,476,509`). Music pieces are composed once per piece (44 notes), voices 8 + 1 pad, loops faded and only written to the bus when audible (`sound.gd:520-531`).
- Developer-only switches: Z/X/T gated by `_playtest_keys()` (developer mode and `may_cheat`), F4 list under "test" in `keys_page.gd:39`, the keys log is a playtest switch, test button/menu hidden unless `testing_unlocked`. Server side CHEATS is `may_cheat`-gated (`requests_social.gd:52`).
- Player strings: lang_check 0 problems, no `Lang.t(..) % ..` anywhere; templates go through `Lang.f`/`Lang.line`.
- Layering: all 16 client back edges are in the allow list of `content_test._test_client_layers`; `Caches` (`caches.gd`) exists as the one place for restart caches.
- Per-frame lists are bounded: `freeze_log` (LOG_SIZE, `perf_panel.gd:390`), `_long_frames` (2 s + 16 per page report), `GlWatch` frames (16), Journal ring, `touch_guard._held` (per finger index).
- Touch as mouse: `controls.input` ignores emulated motion while a finger is down, `fingers` cleaned on release, the stroke follows its own device; `touch_guard` handles the removed-control release.
- `tools/web_patch.py` exits non-zero when a pattern is not found (engine upgrade), idempotent on a second run.
- Viewport safe rect poll: 2 Hz on web, one small eval (`camera_rig.gd:611-623`).

## Not covered
- Real phone behaviour: web audio after a hidden tab, soft keyboard + `text_field.gd` JS, screen rotation mid-stroke, multi-touch of the stick plus a world tap, the per-slot `_draw` cost of 80-slot bags and chests (`HotbarSlot` setters call `queue_redraw` unconditionally for texture/tag/number/key/fill_color, `hotbar_slot.gd:24-60`, so every `inventory_window.refresh` redraws every visible cell; my headless timing was unusable).
- `settings_menu.fit()` calls `_page_height("settings", 1)` which rebuilds the row specs of every settings section at each fit (`settings_menu.gd:1205,1271-1276`); not timed.
- `build_palette.gd`, `build_carry.gd`, `build_blueprint.gd`, `world_setup.gd`, `host_screen.gd` (beyond `_process`), `diag_report.gd`, `menu_*` chain, the voxel/content editor, `join_screen.gd` landscape (known), `ui_icons.gd` data.
- The ten language files beyond `lang_check` (only en/ru strict-checked, as in CI).
- Window open while dying/teleporting: only the death screen path (`death_screen.gd:196-216`, it hides the whole HUD) was read; `close_windows` (`hud_menus.gd:203-222`) does not close the map, book or craft windows (not traced whether they hide with the HUD).
