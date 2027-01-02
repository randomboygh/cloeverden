# Maps, settings, debugging, shared parts

Part of [Interface and settings](../ui.md). The maps, the settings, the performance panel and the shared drawing.

- Maps: `minimap.gd` (framed by the panels' and buttons' frame, `UiStyle.panel` with its glint, its whole
  4-px band left clear: the map's sunken dark edge lies inside it, `FRAME` 5 = frame + edge; the map is painted a chunk at a time into regions of 32 chunks, kept from visit
  to visit in any world, one's own or a server's (`src/client/map_keeper.gd`, [saving.md](../saving.md)): a chunk
  with its trees once it is PLANTED, the crowns its neighbours plant later added, again once SHAPED; the queue
  nearest to the player first — `ChunkStreamer._on_generated`, `_next_paint`; marks
  of what was placed, of sacks and of rafts and boats on water, except the one one sits in — `set_marks`, from
  `hud.gd` (on a server a stranger's only where the player has been, as it was seen last: the server tells no more,
  [server.md](../network/server.md) «The far land», and what earlier visits saw the game remembers itself, `seen`: `src/client/game/seen.gd`); teammates — `draw_mates` by `Team.mates`, see [territory.md](../territory.md); the peaceful circle round a server's start —
  `draw_peace`, on the whole map too ([respawn-pvp.md](../territory/respawn-pvp.md)); with a compass in the
  bag (an item's `compass`, `hud.gd` looks for one when the bag's stamp changes) the nearest of the player's own
  beds, fires, chests and stations (a thing's `by` is them or a teammate, `Land.mine`) and their own land stay at
  the edge while none of that kind is on the map, and a wind rose in the top right corner shows the north, its north ray red — `draw_homes`, `draw_rose`, `rose_image`;
  a compass may keep only some kinds (`compass.keeps` of `COMPASS_KINDS`, the water compass of the first era: bed and
  fire) and show no rose (`compass.rose`); the compasses in the bag add up (`set_compass`);
  the way the player walked (`src/client/game/trail.gd`, kept with the map like the markers, walked by `hud.gd`
  every state update) is drawn in the map's own pixels (Bresenham per point, laid as the trail grows, `Trail.pixels`),
  fading with age: without a compass the last minute dotted 2 on 2 off (`TRAIL_BARE`, `Trail.dash`), with one as long
  as its `compass.trail` (10 min) whole; on the minimap's land layer (turned with it) and on its own clipped layer of
  the full map — `draw_trail`, `Trail.runs`;
  a bell the player or a teammate rang (`Protocol.RANG`, `Main.bell_rang`) is a small bronze bell kept at the edge for its
  `bell.call` seconds, on the full map too — `call_at`, `draw_calls`, `BELL_MARK`;
  the map's pieces (`PIECE` by `PIECE` chunks) count how often they were painted (`stamps`, `bump`), and a teammate
  standing near is passed the player's map and lays theirs under it (`map_share.gd`, see
  [teams-land.md](../territory/teams-land.md));
  a red cross for each piece of a map in the bag (Treasure.spots_in, set by Hud with the compass's check), kept at the
  edge while beyond it, on the full map too — `set_treasure`, `draw_treasure`, `TREASURE`;
  the minimap turns with the camera, the way it looks always up (`turn`): the ground and the land are drawn as
  wide as the map's diagonal on layers turned round the middle, which the ground shader clips to the upright
  map (`place_turning`, uniforms `turn`, `pivot`, `plain`), the marks over them placed by `to_screen(..., turn)`;
  `shaders/map_ground.gdshader`, which tints the green land by the season's `grass_tint` and whitens the land but water and hot sand by `snow_amount`; the relief is painted into the map's own pixels, lit from the
  north-west — `_lit`, `_tops`; land kept from before it gets it as it is walked again; round the explored land lies a starry
  sky, `MapFrame.Stars` over the ground with `shaders/map_sky.gdshader`: it asks `Minimap.explored` for a pixel a chunk and
  draws the stars, a ragged edge biting into the land and a faint glow, darker by night — `set_night`; a chunk just explored
  comes up out of the stars in `FADE_MS` — `_fresh`, `fading`; the whole map, `wide`,
  has frost along its frame while snow lies and its land by night as if by a candle), `map_view.gd` (a window of the kit as large as the screen, `KitWindow.fills`; the ground, the trail and the marks are
  layers in its sunken `well`, which takes the presses; a pinch moves the map after the middle of the
  fingers and scales around it, the wheel — around the cursor; a finger released over another button is
  forgotten too — `_input`; the windows opened on it, of a marker and of the layers, stand over it all in the well's
  pixels, whole on the screen at any size of the interface — `_kept` — and stay open as a phone's keyboard comes up), `src/client/game/markers.gd` (the player's markers; teleport from the «Testing»
  page). A marker has a colour, a picture of `Markers.ICONS` or none, and a name of up to `NAME_MOST` letters (saved as
  `[x, z, colour, picture, name, shown to the team]`, older saves have the first three or five; who sees it, «Кому видно»: the player, the team, everyone,
  and the team's calls «Сюда»: [teams-land.md](../territory/teams-land.md)): the map's window of a marker (`_show_popup`) sets
  them. What is changed there is a draft (`_draft` beside `_was`) until «Применить» (`apply`); a tap aside leaves all as it was.
  The pin alone acts at once (`_toggle_pin`; a new spot is set by it). «Применить» is off while nothing is changed (a new spot may be set at once) or it may not be done, the reason said over it
  (`_why_not`). The bin puts the spot back as it was before anything was set (`_remove_marker`): a marker goes at once, a place
  discovered gets its own name and look back. «Всем» makes the marker the name of a mountain, a lake or an island
  ([place-names.md](../territory/place-names.md)). On the full map a marker with a picture is a round pin of its colour
  (`Markers.pin_image`, a flag without one), its name under it from `NAME_ZOOM`; on the minimap the picture in its
  colour (`dot_image`, a diamond without one). Every window of the map (a marker, a place, a sign, a new spot) has
  «Идти сюда»: the body walks there by itself (`MarkerWalk`, [build-mode.md](../interaction/build-mode.md)), a dotted
  line to it on both maps (`Minimap.draw_walk`). The window's one row of acts: the bin, in the developer mode «Переместиться
  сюда» (`MapView._move_there`: `Character.travel_to_column`), the walk, then «Применить», the main one; a sign and a sack have the walk alone. The distance and the scale bar are in the player's measures
  ([lang.md](../lang.md) «Measures»). Signs written (`Placed.is_sign`) are collected by `set_marks` into
  `signs`; the full map shows their first line from `SIGN_ZOOM` (`draw_signs`) and a tap on one's mark shows all of
  it, long lines wrapped (`MapView._wrap_words`). The special places the player discovered (`Knowledge.places`, noted by the server's `Places.look` once a
  second round each player: a grotto's mouth, a sinkhole or a spring (`Places._springs`, world setting `springs` 1) within `Places.SEE` cells, the land of a biome with a
  `landmark` seen, a hall of a cave kind with one stood in; one of a kind within `Places.same` of a known one is the
  same) are drawn by `draw_places` (`src/client/game/place_marks.gd`): on the full map a light round pin with the
  place's picture (`PlaceMarks.PICTURES`) and its name under it from `NAME_ZOOM`, on the minimap the picture alone;
  `Hud._on_places` tells each new one in a toast with the quiet sound `discovery`; a tap on one's pin opens the
  marker's window without the pictures: a name and a colour of `Markers.COLORS` given (`Markers.place_edits`) and the
  bin, which gives it its own back and, when it has them already, «Hide the place», takes it off the maps for good (`Markers.hidden`), all saved with the markers. One's own sack
  has «Ваш мешок · 103 м» under it (`draw_sack_words`), and a tap on it opens its window (`_show_sack`): how far, for how
  long it lies, whether its mark stands on the screen ([hud.md](hud.md), `WayMarks`); a marker's and a place's window has the same pin (`_toggle_pin`), which says «Закреплено уже 5 из 5» once as many are kept. Names and lines that would cover one already
  drawn are left out (`taken`). While a rare phenomenon runs, its mark (`PlaceMarks.running`, a pink pin, on the minimap the flower
  alone) stands on the lands it comes to that the player has been in (`Knowledge.lands`), and `Hud._tell_phenomena` tells its news
  once ([phenomena.md](../phenomena.md)). What fell from the sky has a dashed ring instead, for everyone (`PlaceMarks.circles`,
  `_draw_circle`): it lies somewhere in it; its picture is in the middle, on the minimap kept at the edge while it is beyond.
  Under the ground both maps show the caves (backlog 2к item 9, `src/client/ui/map/cave_map.gd`): while the first roof
  over the player's head is natural ground (`CaveMap.in_cave`, asked by `Minimap.set_level` from `hud.gd` each state
  update) the ground layer draws, over the land dimmed (`LAND_UNDER`), the passages seen at the player's level. Each
  time the player moves `MOVE` cells or a level, `CaveMap.look` walks the open columns within `SIGHT` cells (a column
  joins its neighbour where their open cells within `DOWN`/`UP` levels of the feet touch, so a passage behind a wall
  stays unseen), a step of `Minimap.CAVE_BUDGET` µs a frame (`step`, from `Minimap.flush`), and paints a pixel a cell:
  the floor's material (water by depth) and the rock beside (`WALL`). Levels are cut in bands of `BAND`, each with its
  own regions of `REGION` chunks (keys `Vector3i(x, band, z)`), so caves one over another keep apart; a pixel's alpha
  is its level (`code_of`, always under `Minimap.PALE`), and `map_ground.gdshader` (`cave`, `level`) shows those within
  `WINDOW` levels of the player's (lower darker, higher lighter) and dims them out to `FAR`. Saved beside the map's
  regions ([../saving.md](../saving.md)); passed to a teammate near with the land's map ([teams-land.md](../territory/teams-land.md)). Shots `cave-map-grotto*`, `cave-map-sinkhole`
  (shot key `cave_seen`).
  The deposits the player has seen stay on the map (queue 2аг, `src/client/game/deposits.gd`, `Deposits`): the cells of ore, clay,
  salt and peat (the materials of those roles, natural ones only) and the plants with `on_map` (obsidian, sulphur, pumice, soapstone).
  Each time the player moves `MOVE` cells or a level, or `RELOOK` ms have gone, `look` goes over what is within `SIGHT` 12 cells, a step of
  `BUDGET` µs a frame: what is open to a side and lies under the open sky, or, in a cave, stands in a clear line from the eyes,
  is noted, one a chunk and band of levels of each kind; one that is there no more is forgotten once the player is by it.
  Ore inside the stone is never told, nor is where one not seen may be. `marks` makes one mark of those of a kind that lie close
  together (`NEAR`, wider for what is met at every step, `is_common`: clay, peat). `Minimap.draw_deposits` draws the thing's own picture, the common
  ones from `DEPOSIT_ZOOM` only, as the names; a tap opens its window (`MapView._show_deposit`: when it was seen, the
  pin, the walk, and the bin, which hides it for good, `Deposits.hide`). The glass down the right opens the search
  (`src/client/ui/map/map_search.gd`, `MapSearch`): deposits by kind with how many and how far the nearest is, the player's markers, places discovered, names
  of the land. A kind of deposit picked there (`Minimap.find`) shows alone, at any zoom, with the distances, over the markers (nameless meanwhile) and with no places discovered, on the minimap too, which
  shows no deposits else; the glass, lit, shows all again. Shots `ui-map-deposits`, `ui-map-search`, `ui-map-search-found` (shot keys `deposits`, `map_find`).
  Every mark opens a window (`src/client/ui/map/map_spots.gd`, `MapSpots`): the things set down and the boats, the teammates, their calls,
  markers and sacks, the bells, the treasure crosses, the phenomena. `under` finds them by the pictures drawn, `facts` says what the
  client knows (whose it is, how full, how long a fire burns on; contents and fires only in the chunks it holds and only what may be
  opened, else «As it was when you came by»), `acts` and `do` what can be done: what wants hands is walked up to
  (`Controls.do_at`, within `TapWalk.MOST`), a teammate's marker is kept as one's own. A thing takes a name, drawn under its picture from
  `NAME_ZOOM`, and the pin; both are kept as a place's are, by the kind `thing <item>` (`MapSpots.PIN`), and go with the thing
  (`Hud._on_thing_gone`, `forget_gone` as the map opens). Several marks under one finger open a list (`map_pick.gd`, `MapPick`), whose
  last row sets a new marker; any other window has the same as a button. A new marker's window tells of the ground (`ground`: the biome, the height, whose
  land, with the rights of one's own). A new kind of mark gets its window there.
  What the maps show is the player's pick (backlog 2к item 6): the whole map's button «Show on the map» (icon
  `map_layers`, down the right) opens `src/client/ui/map/map_layers.gd`, a small window with a switch for each kind (in two columns
  where the screen is too low for one, `fit_in`) of `MapLayers.KINDS`, what matters most first (teammates with their calls «Сюда», sacks of the player and the team, markers
  with the team's, own things with the compass's edge dots, places discovered, names of the land, deposits, treasure crosses, land claimed with its banners,
  rafts and boats, signs, the trail, bells, graves — the crosses where players died, `map_grave` (2о item 6), beasts' lairs and nests, doors with windows, fences and stairs, furniture with the
  small things of a yard; which kind a thing set down is, its item says: `Minimap.kind_of_thing`). The last three are off until the player switches
  them on (the setting's default; settings saved before it get them added once, `map_hidden_default`), own things are then what a home is
  found by: beds, fires, whatever stores, stations something is made at. A kind switched off is drawn on neither map and its pins are not tapped
  (`Minimap.shows`, `hidden_kinds`, `set_hidden`, `kind_of_mark`); the player and the north always show. Kept in the
  setting `map_hidden` (comma-separated, the same in every world, read by `Hud._build_map`); a new marker placed while
  the markers are off switches them on again. The same switches stand on the settings' tab «Interface» under the strip
  «Show on the map» (`SettingsMenu._interface_rows`, `Settings.show_on_map`; applied by `Hud.set_map_hidden`).
- Settings: `src/client/ui/settings/settings.gd`, a chain of parts `settings_base` (tables, fields, readers) ← `settings_store`
  (load, save, old keys, consents) ← `settings_apply` (`apply`) ← `settings_fullscreen` ← `settings_playtest` (the
  switches) ← `settings` (the developer's actions); callers preload `settings.gd` (the saved settings and the switches of «Testing»: each module reads its
  values there; «Save» on «Testing» keeps the switches of `TEST_SAVED` in section `test` of `settings.cfg`, loaded
  at the next start, «Defaults» there puts them back and forgets them; «All survival» turns the `SURVIVAL` ones
  at once; on a server they work where it lets the player cheat, [../network/testing.md](../network/testing.md)), `settings_menu.gd` (pages of rows «name ‹ value ›», sections parted by strips `{"section": icon, "title"}` → `Kit.section`; the settings' tabs «Game», «Controls» (`_controls_rows`: the controls card, the stick and the buttons of a touch screen or a computer's keys, what turns the camera), «Interface» (the look, the hints, the buttons shown, what the maps show), «Graphics» (its «Screen» strip starts with «Screen mode» on a computer: window, borderless window over the whole screen or full screen, Settings `window_mode`, saved; in a browser «Full screen» on or off, not saved), «Sound» (the music's and the sounds' volumes, each under its strip) and «Other» («Show all settings» first, below; «Saves»: «Export to a file» and «Import from a file», which say on themselves how their work goes, `SavesFile` ([../saving.md](../saving.md)); the mods' files kept from servers and «Clear server data», where one's own mods go); «Game» has, under «Time and weather», the section «Death» (what a death takes in the worlds of this device, `death_loss`, and what that means; on a server its rule, faded: `_death_rows`), then «Automatic actions» (the user's ask 2026-12-20): «Simple mode» on top turns every automation on or off at once (`Settings.set_simple_mode`: the switches of `Settings.AUTOMATIONS` and the pickup «everything» / «nothing»), lit only while all of them are on (`simple_mode`), then «Auto pickup», «Over the load», «Not picked up», «Take the right tool», «Resow when reaping», «Eat and drink by itself», «Walk to a tap», «Make with parts» (`craft_parts`), «Door in a room» and «Make missing blocks» (`build_make_lacking`); then «Work by itself» (`_work_rows`: the lock on the action button and what goes on by itself, `Settings.WORKS`, a switch each and one for all, `set_works`, [../interaction/work-lock.md](../interaction/work-lock.md)); then the section «Building»: «Things from the bag» — by blueprint (a door, a window or furniture is drawn into the blueprint) or at once (`build_things`), and «Ground under a figure» — cut and legs (a figure drawn on uneven ground cuts
  into a slope and stands on legs out of it) or as it lies (`build_level`, [../interaction/plans.md](../interaction/plans.md), «On a slope») (the setting «Blocks and things apart» went on 2026-12-20: the build mode's tab says it, `BuildMode.only`), and ends with «Other players» (whose invitations come, where asks stand, the chat and the gestures, who died where); «Make with parts» is off by default (`craft_parts`, decision 217; the craft tab queues the parts a thing lacks before it, [../crafting/workshop.md](../crafting/workshop.md)); an option whose name does not say what it does has it said under the name, in a line or two (`SettingsMenu.ABOUT`, or the row's own text, one for each value where it differs with it: `_about_of`; a new option of such a name gets its line too), a button too (`_add_action`), and the heights below count those lines (`_cell_height`, kept in `_cells`); a tabbed page keeps one height on every tab, its longest section's (the window's, never its rows': a tab whose rows fit shows no scroll bar), and a taller tab scrolls in it; on a server the rows of day length, time of day, season and weather are faded with a note, the server's host sets them in its window; the version and «What's new» from
  `build_info.json`: also opened from the main menu, the cross goes there; the changes are built by
  `CHANGES_STEP` while scrolling). With a newer build out (`src/client/net/updates.gd`) the page starts with its
  changes under the strip «Update <version>», then the ones that came since the build run before on this device
  under «New since <version>» (`user://versions.cfg`), then the rest, dimmed, under «Earlier»; the page has two tabs: «Week in brief» (opened first, `SettingsMenu._add_weeks`: one week's short story for players from [../../WEEKLY_NEWS.md](../../WEEKLY_NEWS.md) at a time, its days between arrows to the older and the newer week (`week_at`, the newest again each time the page opens), and under them the strip of its group as in «All changes» (`week_groups`: a week only the newer build's latest.json has comes with the update, a week ending after the build run before is new since it, the rest «Earlier», dimmed), parts under strips with their icons; written each Sunday by a scheduled thread, with the week's videos the README shows, which the game leaves out) and «All changes» (the list above, its legend of kinds); beside «Back» are
  «Ideas and feedback», which opens the players' talk, the repository's Discussions (`Updates.open_feedback`), and
  «Update», which reloads the web page or downloads the latest release's APK or PC archive (shot `ui-main-menu-changes-update`).
  Opened while the newer build is still asked for (`Updates.asking`), the page has «Checking for updates…» with a
  throbber in place of its version (`_tell_version`, shot `ui-main-menu-changes-asks`) and takes the answer in where it
  stands (`_answered`): filled anew at its top, left as it is for a player who reads further down or an older week, who
  gets «Update» alone. While the browser loads the new page «Update» says «Loading…» under a throbber (`_light_update`).
- The sections of «Settings» and «Testing» are built once and kept (`SettingsMenu._kept`, a column and its
  `ChoiceRows` each, the others hidden in `_holder`): shown again while their rows' shape holds (`_shape`: the rows less
  their Callables, a marker as it is now, and the language), their values refreshed and the buttons that tell their
  work as built (`_renew_kept`); built anew when it changed (a consent, the cheats, a marker). The pages made each time
  (changes, journal tabs, keys…) go into `_plain`. While the pause menu stands alone over a covered world
  (`Hud.world_covered`), `Hud._ahead` makes the settings' window, then a section of «Settings» a frame
  (`build_ahead`), once a session (optimization row 18: the window's script alone took ~110 ms to compile on a PC at the
  first tap).
- The main options (`src/client/ui/settings/main_options.gd`, `MainOptions`, the owner's ask of 2026-12-26): a tab of «Settings»
  and «Testing» and the tab «Settings» of the server's window begin with the options of `MainOptions.MAIN`, those most
  players look for or change more than once, about a quarter of the rows. The rest wait under the strip «More settings»
  at the tab's end, which tells how many they are and opens them under it with a movement (`FoldStrip`, `FoldPart`,
  [kit.md](kit.md)), under section strips of their own (`SettingsMenu.split_rows`, `_add_part`, `HostScreen._shows`,
  `_turn_part`). A row that is no option stands among the main ones where it says so (`"main": true`), a tab with a main
  option on it alone (`SettingsMenu.tabs_of`: «Testing» is left with «World», «Player» and «Markers»). The settings keep a
  part as the player left it while the game runs (`_opened`), its rows built a row a frame while the tab is looked at
  (`_build_more`), so that it opens at once; the window's height counts the open ones (`_page_height`), its columns do
  not. «Show all settings» (`all_settings`, off as the game comes, the first row of «Settings» → «Other» and the last of
  a part of «Testing») puts every option in its place, with no strip, and shows the rest of «Testing»'s tabs. An option folded goes
  on working as it is set, a server gets every setting, «Defaults» puts them all back but for this switch, and the
  novelty dots lead to it by the strip. A way named in a text says the strip: «Settings → Game → More settings →
  Resow when harvesting». **A new option is a detailed one until it is named in `MAIN`**; name it there only if a
  newcomer looks for it. The benchmark opens the tabs with every option in its place. Tests: `ui_test._test_main_options`,
  `save_test._main_options`, `_part_unfolds`, `_ways_told`, `_host_options`; shots `ui-main-*` (shot key `main_options`,
  the other shots show every option).
- Keys (audit UI-10): `src/client/input/keys.gd` is the one table of the game's keys (`Keys.ACTIONS`: action, group,
  name, default keys, physical keycodes). Every game key handler asks it (`Keys.action_of`, `hit`, `held`, `slot_of`)
  instead of naming a keycode: `controls.gd` (walking, a slow quiet walk while `sneak` is held, the hands, the camera, the build mode, the playtest keys),
  `hud.gd` (statistics, AI debug, gestures, chat, the knowledge book), `map_view.gd` (map), `gesture_wheel.gd` (the hotbar keys pick a
  gesture). Fixed, never in the table: Esc, Ctrl+Z / Ctrl+Y in the build mode, the mouse, and the arrows, Enter and
  Space in the menus' lists. A key does one action: `Keys.bind` takes it from another that had it. The player's own
  bindings (only those that differ) live in section `keys` of `settings.cfg` (`Keys.load_from`, `save_to`, called by
  `settings_store.gd`), apart from the settings so «Defaults» of the settings leaves them. Every hint naming a key
  follows the bindings: the help in the corner (`Keys.help`, `Hud.keys_changed`), the hotbar's numbers, and the
  buttons' tips set with `Keys.tip(control, "[chat_key]", "chat")` (a template with `%s`, filled by `ButtonTips`).
  The page «Controls» → «Keyboard» → «Keys» (on a computer; `keys_page.gd`, the sub-page `keys` of
  `settings_menu.gd`): a strip a group, a row an action with two key buttons; a tap waits for the next key (lit),
  Backspace / Delete empties the place, Esc gives up, «Defaults» puts every key back; the testing group only in
  developer mode. While a text field has the keys (the chat, a sign, a search over a list), they do not walk, jump or work
  (`Controls._typing`). Shots `ui-keys-pc`, `ui-keys-wait-pc`, `ui-keys-taken-pc`; test `ui_test._test_keys`. A gamepad
  later adds its own column to the same table.
- Playtest keys (`Controls._playtest_keys`, in the table's group `test`): Z — the next season, X — rain on/off, T —
  the clock ×100; only in developer mode (`Settings.testing_unlocked`) where the switches work (`Settings.may_cheat`),
  else nothing.
- Debugging: `perf_panel.gd` (F3; the graph button in the top row only with the setting «Interface» →
  «Statistics button», hidden by default, decision 186, `Hud.show_stats_button`; the panel is opened by F3 and
  by «Testing» → «Debug» → «Statistics»; F3 also prints `Main.print_debug`, the line `debug: …` with the view, the
  player's place and what the engine holds, `PerfPanel.held`: the browser's scripts read it, `tools/browser_game.mjs`;
  every frame is counted, the paused game's too, by the tree's signal, `Main._count_frame`, as the pause stops Main's own
  frame: a freeze under the pause menu is told with the mark `pause` and is the first to leave a full log of freezes,
  `PerfPanel._drop_freeze`, while the average rate, the ordinary frame and the memory by minute stay the running game's,
  as the log is copied from under the pause), `freeze_log.gd` and `gl_watch.gd` (in the browser only: it wraps WebGL's calls; the page answers a JS
  boolean to `JavaScriptBridge.eval` as 0/1, so ask for a string; `GlWatch.software()` — the
  browser draws without a video card: a fresh WebGL2 context with `failIfMajorPerformanceCaveat` is refused or
  the renderer is software — SwiftShader, WARP, llvmpipe; then under the buttons of the menu's first page — how
  to switch on graphics acceleration, decision 186, and in «Analytics» → «System» — the line `Browser: … draws with`;
  `StartTimes.slow_code()` — the computer's browser runs code without compiling (the scripts of the
  menu's own scene took over 6 s, all of the game's over 40: Edge with «Enhanced Security on the Web» does so, 27 s
  instead of 1.3 and a world in 387 s, 2026-11-11), then under the buttons — how to switch this mode off; the «menu»
  mark in «Loading» is set only while a world is not requested, otherwise a menu opened from the game after the scene
  restarted counted as a step of loading; the freeze log: the game's parts, the engine — everything outside the measured parts, so
  every node with noticeable work in `_process` measures itself with `perf.note`: «rays», «sound», «fire
  shadows», «animals»; world generation by the server is the part «world», `Runner.took_us`, drawing, the
  browser's page and garbage collection, compiled shaders (each by its own uniforms, so which `.gdshader` it is can
  be looked up), data in the GPU; a wait of over 25 ms between two frames of the page has the mark
  `between frames`: «the page busy 100 of 120 ms», its thread was at work outside the game's code, or «the page waited
  112 of 120 ms, the GPU done after 95 ms», the browser asked for no frame, and when the GPU's process was done with
  what it was sent (`PerfPanel._waited`; the watch's own timer, which a busy thread keeps waiting, and a fence); a line also tells in brackets what
  was around the player where that changed from the line below, `FreezeLog.scene`: daylight, weather, water,
  roof, cut view, fires, animals drawn, screen effects; the frames of the world's building and of the shader
  warm-up ahead stand behind the loading screen and are left out: `PerfPanel.reset` on both, the warm-up's slow
  frames are in its own summary), `src/client/view/shaders/draw_census.gd`; «Analytics» → «System» has the memory once a
  minute since the start (`PerfPanel.memory_line`: the page's heap and the engine's WebAssembly memory in the
  browser, `GlWatch.memory`, `window.cloeverden_wasm` from `tools/web_patch.py`; video memory and objects everywhere);
  The journal's windows «Analytics» and «Detailed data» (pages `analytics`, `details` of the settings window,
  their tabs and texts from `diag_report.gd`; the tabs are pictures, the one shown with its name, its picture dark
  on the amber as the name, `TabRow.dark_icon`), the section «Debug» of the settings' «Other» that opens them, the
  section «Benchmark» under it (`benchmark.gd`, its report a tab of «Analytics» after a run; the world run's
  camera case taps the turn buttons and the camera's reset, `Benchmark._turn_step`) with its page `bench` (`bench_page.gd`: the
  quick check and the last ones side by side, a switch for each detailed run, `bench_plans.gd`, `Benchmark.run(kinds)`, their
  button telling the count and the minutes, changed in place, `BenchPage._tell_start`, the last report) and
  the consent of «Other» → «Privacy» (`consent_window.gd`): [../logs.md](../logs.md). «Loading» (`start_times.gd`, in
  «Analytics» → «System»: in the browser the page, the download of wasm and pck — from the network,
  the cache or the page's own store, for the pck how much of each (`tools/web_cache.js`), the start of the engine; then graphics up to the engine's line «OpenGL API», which the page catches —
  `cloeverden_start` in the `head_include` of `export_presets.cfg`, compiling the scripts up to the static var of
  `main.gd`, the mods' data inside it — read by the static init of `materials.gd`, `Content.read_ms`,
  `load_ms`, the scene, the modules' `_ready`, the menu, the world from the choice in the menu — place, chunks,
  meshes and the first frames (the shader warm-up and calm frames); everything before the menu from opening
  the page), «Earlier starts» (the last ones in `user://starts.txt`: a start's line is kept at the menu, `keep`, and
  gets the first world's time, the benchmark's told apart, `keep_world`, and the warm-up's, `add_to_kept`, whatever
  scene they come in, so a benchmark begun from the main menu tells its start too); «Server» — requests to the rules through the
  protocol and their bytes, the encoding time (`Connection`, [network.md](../network.md)).
  «Testing» → «Debug» holds the developer's tools: «What is drawn», the draw calls, «Shader probe» (`shader_probe.gd`,
  its page goes back to «Testing»), and under «Danger» the probe from its start and «Clear all data».
  The «Interface gallery» (`ui_gallery.gd`, «Testing» → «Debug», loaded only on opening; the settings window
  hides for that time so that its rows do not scroll under a finger), a `full` KitWindow (its tabs never move its
  frame) with icon tabs (more than three: the one shown with its picture and name, `UiGallery.icon_tab`): all kinds
  of window elements on the tabs «Buttons», «Tabs», «Rows», «Cells», «Dots», «Fields», «Lists», «Windows», «Look», «Vibration» — window
  buttons (plain, amber, unavailable, two-touch, green), small ones and with an icon, joined ones, action pairs edge
  to edge (a fire's «put out | add fuel», the bag's «eat | place in front»), a
  block in the corner, ground colours, the screen's octagonal and framed buttons; joined tabs, icon tabs, icon tabs
  with counts («Analytics»), tabs short of room (`TabRow.set_pad`), the column of kinds of things; settings rows,
  switches, actions, section strips (with a name, a picture alone), explanations, places; cells with a number, a
  hand, a key, a bar, quality, the character's slots (PersonPanel's looks), pale, the chosen thing's chips, the
  «State» chips (`PersonEffects.show_list` with a sample list), the weight gauge; the dots by their rule ([kit.md](kit.md)
  «Dots»): their colours, a stack of them, a small way of a tab, kinds and cells that goes out as the game's do
  (`DotsWay`), the light of a new part; input fields; scrolled lists;
  a sample window and a sample `full` window opened over the gallery, the test window of the streaks of light
  (`LightWindow`, [kit.md](kit.md) «One streak to a line»), the words at the controls themselves (`Callouts`, here at the
  gallery's own tabs and button); text colours, the large font, frames
  (panel, well, field, slot, stage, frame), the speech balloon, the paper tags, the keys' caps and all `UiStyle.ICONS` icons. «Vibration» has a button for every pattern of `Vibration.PATTERNS` (named in
  `UiGallery.VIBRATIONS`, under the step of the setting it needs) and hurts and a strike's tick; a tap buzzes it
  whatever the setting (`Vibration.feel`, `feel_pulse`), with no click buzz over it (`Sound.OWN_BUZZ`). Everything is
  pressable, the line under the page says what was pressed; the gallery does not change the game. A new shared
  element is added here too. The shots `ui-gallery-<tab>`, `ui-gallery-full` (the sample full window), `ui-gallery-light` (the streaks' test window), `ui-gallery-callouts` and
  `ui-gallery-slots-end`, `ui-gallery-vibration-end` (`gallery_scroll`) in `tools/shot/shots.gd`.
  «Effects and phenomena» (`screen_effects.gd`, «Testing» → «Debug» → «Tools», loaded only on opening) lists every effect
  laid over the whole screen, by group (`ScreenEffects.GROUPS`): death (the twelve looks of `DeathFx.LOOKS`, shown
  over the living world by `DeathFx.preview`), body (hits, healing, food through `Hud.show_body`; the low health's
  heartbeat, the cold's icy frame), weather and air (lightning `Sky.struck`, far thunder, drops and frost
  on the glass, rainbow, northern lights, fog, blizzard and sand haze, heat haze over sand, hot air over a fire), states (drowsiness,
  dream, visions, strong drink, spores) and interface (a new level's glow, shake, the blur behind a menu). Opening it closes the settings
  and the pause, so the game runs; the window stands at the screen's bottom over no shade, taps beside it reach
  the game. A switch holds an effect on through its owner's `held` dictionary (`CameraRig`, `AirEffects`, `Sky`,
  `BodyFeedback`), which the owner takes as the least its effect is, whatever the body or the weather; a button
  plays one once. «All off» and closing let every effect go; nothing is changed in the game. Its first group, «Rare phenomena», is the
  exception: it calls them into the world itself, for everyone in it (the cheats `phenomenon` and `whale`, so only for who may cheat there).
  A button brings a meteorite, an eclipse, a humpback or a sperm whale, a switch holds one that lasts (a bloom, the salmon run, a flight; one at a
  time, as «World → Rare phenomenon», and it shows what the world holds); every phenomenon of the mods is there by itself. They stay when the window
  closes, «All off» ends the one held and an eclipse called. A switch lights a forest
  fire some 13 cells off (the cheat `wildfire`: "near", `Cheats._light_near`): it holds as it burns, harms no tree and goes out whole. The second
  group, «Nature», is pictures on one's own screen again: heat lightning (`Sky.flash_afar`), northern lights, rainbows, whirls, will-o'-the-wisps,
  a crater's fires, ash, a downpour's front, steam, a ground blizzard (["scene", a `hold_…` of `Effects`]), diamond dust, hoarfrost and dew
  (["pin", a pin of `Sky`]), what the benchmark holds too. A new full-screen
  effect gets a row there (and `held` on its owner if it follows a state). The shots `screen-fx`, `screen-fx-<name>`
  (key `screen_fx`) in `tools/shot/shots.gd`.
- «Game statistics» (decision 315): a tap on the statistics (`PerfPanel.opened`, an amber arrow at its right end; the
  panel takes the tap, `Hud.covers`) opens `stats_window.gd` (`StatsWindow`, loaded when first asked for) over the game,
  which goes on, with a page in the look of the server's «Server load» ([screens.md](screens.md)): both are made of the
  parts of `load_sheet.gd` (`LoadSheet`: the lamp with its verdict, the graph of 5 minutes, the lines, the bars, the list
  of what took long, the saves). `stats_page.gd` (`StatsPage`): green from 90 % of the frames the game should draw a
  second (60, or the player's own limit), amber from half of them, red under it; the graph is a column a second as tall as
  its average frame (the top is 50 ms, lines at 30 and 60 FPS), paler over it its longest one, a red dot over a freeze;
  what an ordinary frame of the last 10 s goes on, by `PARTS`: the parts of the statistics gathered into rows with plain
  names, a part no row names counted in «Everything else» (a new part a player should see goes into `PARTS`), what of the
  drawing waited for the GPU and the screen (on a phone most of it) with the wait, so «Processor busy» is the processor's:
  the renderer tells its own work (`PerfPanel.rendered`) some frames late, so it is set against the drawing of all the 10
  s, never of one frame; the last freezes, those within `PerfPanel.GATHER` 30 s of each other as one; the picture, the
  memory, the world held. In single player also the world's rules by step (`RULES`), new land and the saves
  (`SaveGame.told`); in another's world, whose server does those, the connection: the ping (`ServerTime`), the bytes sent
  and got. The numbers are `frame_load.gd`'s (`FrameLoad`, `PerfPanel.meter`: the seconds are always kept, what a frame
  goes on is added up only while the statistics are shown; the paused game is not counted), asked every second. On a wide
  screen the page stands in two columns (`StatsPage.set_double`); its window has room for as many freezes as may be told
  (`tall`), so it keeps its size. Shots `ui-touch-stats`, `ui-touch-stats-page`; tests `game_stats_test`, save_test
  `_game_stats`.
- Drawing cheaply (2026-12-02): the renderer (GL Compatibility) joins consecutive rects of one texture into one
  draw call and starts a new one at every change of texture, of kind (a nine-patch, a polygon) or of a control's
  `modulate`. So the interface's small pictures share one texture, `common/ui_atlas.gd` (`UiAtlas.add(img)` gives
  an AtlasTexture of its page; the nine-patches of `UiStyle`, its icons, `outlined`/`centred`, the item pictures of
  `ItemIcons`, the slots' quality glows, `NarrowDigits`, `UiAtlas.white()` for plain rects), and the frames are drawn
  as nine rects of it by `common/patch_box.gd` (`PatchBox`, what `UiStyle.panel/button/slot/...` return; StyleBoxTexture's
  nine-patch would cost a call per frame). A slot (`hotbar_slot.gd`) draws its words on a canvas item of its own
  after all the cells beside it (`_ink`), and is faded by `fade`, never `modulate`; the touch stick sends its
  shapes as one triangle list. Phone layout, xvfb: the HUD 73 → 29 calls, the bag 213 → 86, the craft tab 154 → 74.
  A Sprite3D draws a whole texture: give it `UiStyle.icon_alone(name)`, not an atlas region.
- The sun's glint (2026-12-21, user picks: lit edge + shade; 2026-12-22: one streak to a line): panels and buttons
  (`PatchBox.glint`, set by `UiStyle.panel/tinted_panel/stage` and a button's normal/hover states) glow faintly on the
  lighter band facing the sun or the moon; the bottom and far side lie in a faint shade. Whole-pixel colours only:
  warm white by day, orange at a low sun, pale blue by the moon; dimmer under clouds, none on a moonless night. A window's
  frame catches it fully; a button inside a panel the less the lower it stands in it, hardly at all at its bottom
  (`PatchBox._nearness`, 0.95 at the top to 0.5 at the bottom, in four steps). The octagonal touch buttons catch it on
  their straight edges (`PatchBox.corner_cut`), the stick on its ring's (`TouchStick._glint`).
  The streaks (`======== ==`) lie one to a line of lit edges ([kit.md](kit.md) «One streak to a line»):
  `common/glint_lines.gd` (`GlintLines`). A frame tells of itself as it is drawn (`meet`) and draws the pieces of the streaks
  that fall on it (`Frame.lit`). The lines are laid (`_lay`) when something shown has moved, come or gone (looked for every
  `LOOK_EVERY` frames): upper edges, and lit sides, up to `SAME` 3 px apart are one line. The frames in a window
  (`Place.ground`, the outermost lit frame that holds them) are taken together with those of the windows beside it, a window
  lying over others apart (`_layers`); the game's screen and what comes and goes over it, the messages and the chat, have
  lines of their own (`set_screen`, told by the Hud), or each message would move the streaks. Then only the pieces move, a
  pixel at a time, and only the frames they left or came to are drawn anew: ~0.35 ms to lay a window of 16 frames, ~0.02 ms to move its pieces (a cloud machine).
  When the time of day turns (the light's kind changes: sunrise, sunset, moonrise) a spark flares at each streak's lit end
  (`Frame.tip`), one after another from the light's side (`UiLight.spark_arm`, ~1.3 s; the interface is redrawn at each
  75 ms step of theirs, `SPARK_TICK`, not every frame; only as the day turns by itself, when the low sun comes or goes: a
  jump of the clock sparks nothing).
  Where the light is: `common/ui_light.gd` (`UiLight`, aimed by `Sky._aim_ui` by the light's bearing on the screen, so a
  turn of the camera moves it). It goes evenly from the right edge at sunrise over the middle at noon to the left edge at
  sunset, the moon the same by night: `place` and `rise` (its height) to the pixel for the streaks, `side` in whole steps
  for the lit edges, which bump `version`; in a film (`tools/shot/film.gd`), where a day passes in seconds, `smooth` leaves
  the steps out. `Hud.catch_light` redraws the shown parts of the game's layers when `version`
  changes (~50 controls, ~0.15 ms on a PC, a few times a game hour and at a camera turn) and a few frames after a HUD part
  is shown or hidden.
- Shared: `src/client/common/ui_style.gd` (it extends `common/ui_icons.gd`, the icons the menu's own scene draws, and reads all others from `common/ui_icons_later.gd` (`LATER`); panels, frames, buttons, the font; `accent(b)` — the amber «press» button, `arm` /
  `succeed` — red and green, `well()` — the shared sunken frame of text), `item_icons.gd` (item pictures
  `icons/<icon>.png` 12×12 and the icons of `assets/ui/`, among them the bare hands, `hand` (the right one) and
  `hand_left`, and the grey pictures of the character's empty slots, `slot_<place>`, shown faint; the path of an item's picture is looked up on disk
  once, `ItemIcons._paths`; an item that places a block and has no icon shows its material as a small cube
  in the items' style, cut from the terrain atlas once, `block_image`: the front from its side tile, a lid
  of two rows of its top tile going back up to the right, the right side in shade, an outline in a dark
  tone of the tile's mean colour), `hotbar_slot.gd`, `icon_tabs.gd`, `tab_row.gd`, `fact_chips.gd`,
  `scroll_column.gd` (a column of buttons: more than six or than fit in height beside the cells, `fit_height` —
  arrows at the top and bottom and a finger drag, like the hotbar's; the tabs of kinds `icon_tabs.gd` are on
  it), `scroll_row.gd` (the same lying down: a row of small buttons that shows as many as fit the width it is
  given, never wrapping or widening the window; the rest behind thin arrows left and right and a finger drag, a
  button at a time; `reveal(i)` brings one into view; the crafting tab's «Dye» colours), `drag_scroll.gd` (a drag over a ScrollContainer's list scrolls it, including one started on a button: as
  soon as the finger moves, the press of the list's buttons is released, and the finger's release presses
  nothing; a touch of a slider, a bar or an input field stays theirs; like a phone's lists, a flick flies on
  and slows by itself (`FRICTION`; a touch stops it and picks nothing), a pull past the top or the end stretches
  the list less and less (`PULL`) and springs back when let go (`SPRING`), a flick into an end bounces off it a
  little (`BOUNCE`); the mouse wheel glides an eighth of the list a notch and bounces too; `glide_to` glides the list to a given scroll, slowing as it comes (`GLIDE`), a touch stops it (`touched` counts the touches and wheel turns, so a caller gliding again gives way to them); a list whose rows fit
  neither scrolls nor stretches and leaves its wheel to the list around it; the stretch moves the content after
  each sort of the ScrollContainer, its scroll stays within bounds; the engine's own touch drag of the list is
  off; `DragScroll.attach`: every `Kit.scroll` (settings, testing, main menu pages, host and join windows,
  «Load world», «New world», the gallery), the bag, crafting, «Land», «Team», the server log). The crafting recipe list taller than four rows
  (`CraftPanel.ROWS`) or than the window's room scrolls.
