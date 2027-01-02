# Saving

Status: ACTIVE. A Russian copy: [saving_RU.md](saving_RU.md).

**Purpose.** To save the world on the device: only what the player changed (the generator makes the rest
again from the seed), the player, the clock, things on cells, the explored map (of a server's world too); to open a
saved world and to convert the saves of old versions.

**Files**
- `src/shared/world/world_store.gd` — the world's files under `user://saves` (in a browser — IndexedDB): a
  folder per world (`world_dir(seed, options)`), `world.json` (the world's own number `id`, the seed, settings, mods, levels, the clock,
  things, plots `territory`, blueprints `plans`, nature's light layer `nature` — what lies its time and what was
  gathered this spring on the chunks nobody changed, `WorldData.lights_to_list`, what fell from the sky `meteorites`; the fields — [../DATA_MODEL.md](../DATA_MODEL.md), «Saves»),
  `players/<name>.json` (the place and the modules' parts; `local.json` is the world's own character, the same record alone
  and on a server, [network/identity.md](network/identity.md)), `chunks/<cx>_<cz>.bin` (a changed chunk:
  `WorldGen.pack`, `store_var`, zstd), `map/<rx>_<rz>.bin` (a region of the map, `store_var` packed with FastLZ since optimization row 9, zstd before: both read alike), `map/cave_<rx>_<band>_<rz>.bin` (a region of the map of the caves, `CaveMap`, the same way; `WorldStore.read_caves`, `SaveWriter.cave`), `map/marks.json` and more of the map (`MapKeeper` below), `current.json` (which world
  to start from), `world.json.bak` (the `world.json` before the last save), `backups/` (the copies a server keeps of the
  world and single player of its own, «Copies of one's own worlds» below; neither the saves' export nor a world's file takes them). A file is written beside and moved
  over: an interrupted write leaves the old one whole. A save of several files is written beside first
  (`write_chunk(key, d, true)`, `put_beside`) and moved together by `commit` only when every write went well,
  `world.json` last (`move_world`: the one there, if it was read whole or written here, becomes the backup);
  `discard` drops a failed one. `read_world(dir)` / `open_world()` — the one reading of a save for single player,
  the server and `list_worlds`: `world.json`, else `world.json.bak` (`backup`), else an `error`.
  `id_of(meta)` — the world's own number, 32 random hex figures: a world without one (new, or saved before 2026-12-22)
  gets it with its first save, a copy of the folder keeps it, a world made anew gets another. It lets nobody in and is
  told to nobody: `map_name(id, who)` is what each player's game knows the world of a server by (`MapKeeper` below).
  `FORMAT` (= `SaveMigrations.FORMAT`, 2); `read_player(name)` (a player's record, migrated); `list_worlds`, `erase`; `PLAYERS`, `ACCESS` and `was_hosted(dir)` name what a server keeps
  in the same folder.
- `src/client/old_saves.gd` — on PC, the saves kept under a former name of the game (`OldSaves.FORMER`, the
  folders inside the system's data folder) moved into today's `user://` at the start, before anything reads it,
  and the former folder deleted ([../RENAMING.md](../RENAMING.md)).
- `src/client/ui/settings/saves_file.gd` — the saves as one file, «Settings» → «Other» → «Saves» (`SavesFile`):
  «Export to a file» packs a zip of `saves.json` (`{"kind": "saves", "format", the game, its version, the
  platform, when}`), `user/<path>` for what `KEPT` names of `user://` (the worlds' folder, the maps of the servers'
  worlds and the settings' files: `settings.cfg`, `servers.cfg`, `player.key` and `player.code` by which servers know the player, `server.cfg`, `book.cfg`, `versions.cfg`, `news.cfg`,
  the works of the main menu's editors, `works.json`, and the biomes the player has been in, `biomes.json`, both taken in
  beside those of here, `Works.joined`, `KnownBiomes.joined`, and so are the copies of buildings,
  `BuildCopies.joined`; what is pinned on the screen and the newcomer's hints, `pinned.cfg`, `pinned_errands.cfg`, `first_day.cfg`: a zip from before the biomes were kept has the maps of its worlds
  looked through, [world-generation.md](world-generation.md) «The start of a world»;
  caches, logs and the journal stay out, a half-written `.tmp` too) and `content/<path>` for one's own mods
  (`ModFiles.extra_dir`), and hands it over (the system's save dialog, the browser's download; on Android into
  `Download/<the game>` of the shared storage through MediaStore, no dialog: `AndroidFiles` below); «Import from a
  file» takes such a zip, or any other file of the game's (`LoadFile`, [ui/screens.md](ui/screens.md)) (the system's file picker, on Android one the game opens itself and reads by the address
  it answers with, `AndroidFiles` below; a file input of the page): a world of here saved later than
  the file's (`saved` of their `world.json`) stays, else the player is asked before anything is cleared (`SavesFile.replaces`, the window
  «These worlds are already here», `FileWorlds`: nothing tells whether both copies were played): the file's takes its folder whole, a copy
  of the one here kept first (`WorldCopies.before`), those of here stay and the rest comes (`take` with `keep`), or nothing is taken; the mods' and the
  settings' files take the place of those here. The character of the file (`PlayerCode.of_file`,
  [network/identity.md](network/identity.md)) goes on at once on a device whose player has been on no server; where another
  one plays the player is asked which (`SavesFile.asks`, the window «Two characters», `settle`), nobody turns into another
  player unasked, and `servers.cfg` waits for the answer: the servers and the name are that character's. The one not picked is
  set aside with its key pair (`PlayerCode.bring`). The maps of the servers' worlds go by the key pair of the device they
  were drawn on, so they come with a character new here or where the pair is the same, each when it was saved later than the
  one here (`saved` of its `map/marks.json`); a
  world's `summary.json` after its `world.json`, the settings
  last. Only those paths are written (`target`: plain names, `KEPT`, `ModFiles.valid_path`), each file's size
  taken from the zip's own list first (`ModZip.sizes_at`). Both are an object that does a few files a `step`
  (the menu shows the per cent); while a zip is taken the world in play is no more saved and the settings no
  more written (`Settings.frozen`), and the game then starts again from the menu (`Main.restart`). So the saves
  go to another device, are kept aside, or come over from the Android app of the game's former name
  ([android.md](android.md)).
- `src/client/ui/menu/world_file.gd` — one world as a file for another player (`WorldFile`, «A world given to another player»
  below): never the saves' file above, which has the keys to every server in it.
- `src/client/ui/settings/android_files.gd` — the phone's shared storage through Android's own classes (`AndroidFiles`:
  `JavaClassWrapper` and Godot's `AndroidRuntime` plugin, Android 10 and later): Godot 4.5.1's file dialogs on
  Android give a path made from the address of the file chosen (`FilePicker.kt`), its save dialog deletes the
  file it made, and the game may neither write such a path (Android 10, a memory card) nor read another app's
  file there (Android 11+), and a pick of another app's file through the Downloads or Recent gives no path at all.
  `to_downloads` writes a file of the game's into the Downloads (`MediaStore.Downloads`, `RELATIVE_PATH`).
  `open_picker` opens the system's document picker on the game's own request code and `picker_answer` takes its
  answer, the file's content address with the right to read it, which `copy_uri` reads: Godot's activity is an
  androidx `ComponentActivity`, whose result registry keeps an answer for a request code bound to a key with no
  callback as a pending result; the game binds `PICK_CODE` to `PICK_KEY` once (the registry's saved state with
  that pair added, restored: androidx.activity 1.8.1 of Godot 4.5.1's template binds every saved pair anew) and
  reads the answer from the registry's saved state. Any file anywhere comes so, another app's, a card's, a
  cloud's. Where that cannot be set up, Godot's own picker is shown and `copy_picked` reads its pick by the
  address rebuilt from Godot's path (`com.android.externalstorage.documents`, the phone's own storage, then the
  card the path names). Every call into Java is checked (`JavaClassWrapper.get_exception`) and what failed goes
  to the journal.
- `src/shared/world/save_writer.gd` — the files of one save (`SaveWriter`, optimization row 17, audit CPU-4 C,
  NETSAVE-3 B / 4 C), for single player and the server alike: the frame gives it the snapshot (`chunk`: the record
  turned into bytes with `var_to_bytes`, written by `WorldStore.write_bytes_beside` as the very file `store_var` wrote;
  `map`; `json`; `text`, made already; `world`: the parts, joined by the writer, and the summary), `start` writes them all beside their
  places and moves them in (`WorldStore.move_all`, world.json last, then the summary), or drops them after a failed
  write (a region of the map that failed drops only itself: `maps_failed`). In a task of the engine's
  `WorkerThreadPool` on a PC, in the Android app and on a server (`can_thread`, by `TableLock.threads`: threads, not
  the browser, two cores);
  in the browser and with `threads_off` a step a call (`step`), all at once with `run`. The task reads no world and
  touches no member of the store: the owner hands what it did to `WorldStore.landed` on the main thread. One writer
  a store at a time; a writer let go while its task runs waits for it.
- `src/shared/world/save_migrations.gd` — every step that makes a save of an older format into the format of
  now, in one file (see «Formats and migrations» below).
- `src/client/map_keeper.gd` — the player's map on their device, whatever world they play (`MapKeeper`; decision 245,
  queue 2ю item 3): the regions of the land and of the caves, `map/marks.json` (`{"format", "saved" (Unix time), "of" (whose it
  is, the key of the character), "markers", "trail"}`: `Markers`, `Trail`; the maps of the device's other characters wait in
  `maps/<key>/` beside `map`, `MapKeeper.take_turn`, [network/identity.md](network/identity.md)), `map/passed.bin` (what the teammates were passed of it, `MapShare.to_dict`)
  and, on a server, `map/seen.bin` (what the player saw of strangers, `Seen.pack`, [network/client.md](network/client.md)),
  and `map/notices.bin` (what was told on the screen, `MessageLog.pack`, [ui/hud.md](ui/hud.md)),
  and `map/deposits.bin` (the deposits the player has seen, `Deposits.pack`, [ui/maps-settings-debug.md](ui/maps-settings-debug.md)).
  A world of this device has it in its own folder, written with the world's save (`put`, `landed`): the markers when they
  changed, the rest with every `MAP_EVERY`-th save; in a save of before `marks.json` the markers and the trail are in the
  player's record and are taken from there once (`open`). **A server keeps no player's map**: the game does, in
  `user://maps/<name>/`, `name` told by the welcome (`map`, `WorldStore.map_name`: a hash of the world's number and the
  player, so the same at any address of the server and in a copy of the world, and another for each player). `join` puts it
  back before the server's first events are taken; `update` writes it every `INTERVAL` 120 s and `SOON` 10 s after a
  marker changed or a teammate's map was added, `flush` at once when the menu opens, the game is hidden or left, `close`
  the last time when the connection is gone (the player may be in from another window by then), `stop` ends it with no
  last write (all data cleared, `Settings.wipe_all`). Only what changed is
  written, by a `SaveWriter` like the world. The first time in a world that is a copy of one of this device the map comes
  from that one (`WorldStore.world_of_map`); then the two part. The maps of the servers' worlds take at most `LIMIT` 64 MB
  together, in the browser, which holds its files in memory, `LIMIT_WEB` 16 (`trim`, at a join): the ones written longest
  ago go first, then the regions of this one painted longest ago. A server made in this game plays a world of this device,
  so its map is that world's, the one single player has. Off in tests, tools and bots (`enabled`).
- `src/client/save_game.gd` — when to write: once per `INTERVAL` (30 s): the snapshot (chunks packed, the
  world's record, the map with every `MAP_EVERY`-th save, 2 min) in a frame of its own, then its files
  by a worker thread on a PC and in the Android app (`SaveWriter`, optimization row 17; ended in the first frame it
  is done, `_land`), in the browser a step a frame (a chunk, a region — FastLZ, ~5× quicker than zstd, not read
  back: `WorldStore.write_map_at` —, the player, `world.json` joined, its file written, the summary, then
  everything moved in at once, the one step not split: optimization row 9, the save's slowest frame here ~10 → ~3
  ms). A save cut off before the moves leaves the one before; a failed one keeps its chunks unsaved. `current.json`
  only when it does not name this world yet. The benchmark times `autosave` in the «World» run;
  `no_thread` has the tests save as a browser does. `settle()` ends a save under way (so does
  `active = false`), and everything is written at once
  on the menu, loss of focus, exit, and in a browser when the page is hidden or left (the page calls the game:
  a hidden page draws no frame, and the engine writes the files to IndexedDB only in the next one, so
  `tools/web_patch.py` gives the page `cloeverden_fs_sync`, called after that save; what a page sends to IndexedDB as it
  closes or loads anew is dropped with it, so that call first keeps the files the store lacks as a draft in localStorage
  (`tools/web_draft.js`: up to ~5 MB, without the map and the logs when it does not fit, else none), which goes once a pass
  has written them, or is put back by the next page before the game reads its files; the engine's own pass to the
  browser's store waits `SYNC_WAIT` 2 s, so a save's files go in one or two passes, not one a frame; a pass writes only the paths the game opened for
  writing, made, moved or removed in the persistent folder, not a comparison of every file of every world and
  mod with every entry of the store, which with thousands of files took hundreds of small tasks and fed the
  garbage collector; a folder moved, a failed pass and the first after loading still compare everything); `world.json` is written
  as the server writes it (`src/shared/world/world_text.gd`, `WorldText`: joined without indents from the JSON
  text of its parts, each part and each thing placed stringified again only when it changed, and only when a part
  but the clock changed or `WORLD_EVERY` 60 s went by; always on the menu, focus loss and exit; audit DATA-103),
  over the one read, so what a server keeps there (`teams`, `fights`, `start`, `next_player`) stays; what to write is given by the shared systems (`to_dict` / `to_list`: the
  clock, things, the character, the bag, skills, plots, blueprints); the modules register the player's parts
  by `save.track(name, object)` (a part the server decides is tracked in `Main.start_world` and named in
  `ServerStore.SECTIONS`, `record_of` and `restore` as well: the two saves keep the same, for the one whose world it is in
  the same file; the melodies, a list and not a dictionary, are put in by `player_parts`). The player's record is read once
  the content is laid out (`read_player`, `OwnPlayer.settle`: whose the world is, one number for all that is theirs); what
  only a server keeps in it stays as it was read (`player_parts`). Its text is kept part by part as `world.json`'s
  (`WorldText.parts_of`): the melodies are most of it (12 of 15 KB with the bundles' ten) and seldom change.
  Choosing a world (`choose_world`, `switch_world`; `replace_world` — «New world»
  over a saved one: its save deleted, even the one played here, so it is made anew with the mods chosen; a server's
  `access.json` stays, its players' records go, and the warning says so; not while another process plays it), restoring
  (`restore_player`, `restore_clock`, `restore_world`). On a computer the world is held while it is played (`knock`, `take`,
  `let_go`, `WorldHold`), so that neither a server nor another window of the game writes the same files
  ([network/apart.md](network/apart.md)). Off in tests and tools (`enabled`).
- `src/shared/game/session.gd` — the one save code of the session's state for single player and the server
  (`to_saved`, `read_clock`, `from_saved`, [session.md](session.md) «Saving»); `WorldStore.settings_of(meta)`
  reads the world's settings for both and for `list_worlds`.
- `src/server/server_store.gd` — the same for a server without a window: writes the world every 10 s and on
  `stop`, with the commands, fights and players by their keys ([network.md](network.md)); the next player's
  number is past every number the world knows (`OwnPlayer.free_number`: the players' files, the teams, the land).
- `src/shared/game/player/own_player.gd` — the world's own character (`OwnPlayer`): one record for single player and a server,
  what to do with two characters of one player, one number for all that is theirs in a save
  ([network/identity.md](network/identity.md) «The world's own character»).
- `src/shared/content/mods.gd` — `of_world(meta)`: the bundles of a saved world by its `world.json` (shared
  code: the server opens worlds by the same); `missing(meta)`: the mods and bundles it lists that are not here.

**Copies of one's own worlds** (decision 454; `src/client/common/world_copies.gd`, `WorldCopies`, over the server's
`src/shared/world/world_backups.gd`, `WorldBackups`, [network/server.md](network/server.md)). Single player keeps the last
`KEPT` 3 of a world, in the browser (its files are in memory) `KEPT_WEB` 1, in the world's `backups/`, apart from those a server keeps of the same world.
- Once a day: `SaveGame.update` asks `wants` while the world is played and has the files copied as the last save left them, at
  first as they were before this play; by a worker thread, in the browser `STEP_MS` 3 ms a frame. No save is written meanwhile; one
  that must be (`settle`: the menu, the game hidden) cuts the copying off, and it is made anew. None of the test and demo worlds.
- Before a world gives its place: to a file's (`file`), to one made anew (`anew`), to a copy it goes back to (`before`). The first
  two take the whole folder (`WorldStore.clear_dir` leaves `backups/`), so their copies have the explored map too (`WHOLE`); any
  other leaves the map as it is. Where the copy cannot be written a file's world does not come and nothing changes.
- Going back: the window «World backups» ([ui/screens.md](ui/screens.md)), `WorldCopies.go_back`.
- A tab closed while a copy is not yet in the browser's store: the draft leaves `backups/` out when it does not fit.
- Test: `world_backups_test.gd`, `save_test` (`_world_given`, `_saves_asked`).

**A world given to another player** (decision 245, queue 2ю item 6; `src/client/ui/menu/world_file.gd`, `WorldFile`; its windows
in [ui/screens.md](ui/screens.md)). «World» → «To a file…» → «For a friend» makes a zip of one world, «Load…» there and on
«Create a server» → «World» takes it in. «For yourself» (`WorldToFile`) makes the same file with the player's own character
(its code, name and looks: `PlayerCode.given`) and their map of the world beside it: on another device of theirs the
character plays from then on and finds itself in the world, the one who played there stays among the characters. Such a file is as
secret as the code; the window says so.
- What is in it: `saves.json` with `kind` `world` (so the saves are not mixed up with it), under `world/` the
  `world.json`, the changed chunks, the record of everyone who played there and of `access.json` only who may come in
  (`WorldFile.LISTS`: the bans, the list of one's own, the codes given up); under `content/` the mods of the world that the
  game does not bring itself (`own_mods`). The files are named one by one, so whatever else lies in the folder stays: the
  map explored, the markers, a character set aside, the backup. **Nothing in a friend's file lets anybody in anywhere**: no `player.code`,
  `player.key`, `servers.cfg` or `server.cfg`, no key in the giver's record, no owner, host, author or cheater.
- Whose who is ([network/identity.md](network/identity.md) «The world's own character»): the giver's character goes as any
  other player's, by the hash of their key (`OwnPlayer.handed`), and the world is nobody's (`own` 0). The one who takes it
  goes on as the character they had there on its server, found by their key (`OwnPlayer.settle`), or as a new player; the
  others, the giver among them, find theirs by their keys once a server is made of it. The map the one who takes it drew on its
  former server is the world's own from then on (`_bring_map`: of that one and the one of the same world here, the later).
- What stays here is told as given away until it is played again (`handed.json`: `saved` of `world.json` as it was,
  `WorldStore.mark_handed`, `was_handed`; for a world saved before there were numbers it keeps the number it went by). The
  world played behind the menu is written before it is packed and no more once it is given; the scene starts again then.
- One that another process of this computer plays (`SaveGame.taken`: a server apart from the game, another window of it,
  [network/apart.md](network/apart.md)) is neither packed nor replaced: the list of worlds says so before a window is opened, the
  window before it begins.
- Taking one in: nothing the file says is trusted. `open` reads the zip's own list first (a file not in it, or named twice, is
  refused, each kind has its most bytes), names are taken by their shape (`_place`), `world.json` must be all a list of worlds
  reads (`_listable`) and of no testing world; the lists are read again by name and `own` is 0 whatever it says. A chunk is left
  out, and its ground made as it was at first, when its file names a size over 8 MB (the engine makes room for what is named
  before it reads: `WorldFile._chunk_of`) or holds what the game would never be done with there: a number no material has, a
  level over the top, a tree that is none (`_chunk_fits`). The world is laid out in `user://world_import`, read back as the game
  will (1e999 comes in as infinity and goes out as no JSON) and takes its folder's place in one move (`_swap`: the one there stands in
  `saves_aside` meanwhile, and `mend` puts it back at the next start if the game was stopped between the two,
  `SaveChoice.choose_world`). A folder is named by its seed and settings, so a world of the same ones stands there: it gives its
  place unasked only when it is this very world, given away, not played since and no later (`asks`).
- A mod comes whole and only where there is none of its name; the game's own are never written over. `mod.yaml` is written
  last, so one that came in part is none and comes again. Bundles that are neither here nor in the file are named in the window.

**An old world updated to the land of now** (the button «Update the world…» of «World», for a world whose settings of
the land lack what new worlds have; `src/client/ui/menu/update_world.gd`, `UpdateWorld`, its table `LAND` says what each
setting brings: a new setting of the generator gets a line there). A save keeps only the changed chunks, so the world is
updated where it stands, by the same seed: `src/shared/game/world_update.gd` (`WorldUpdate`) gives it the settings of new
worlds (`newer`: but those the player picks, `PICKED`) and the bundles with land and life it lacks of those switched on
(`new_bundles`). The window leaves what is asked in `WorldUpdate.asked` and starts the scene in the old world, whose bundles and
generator are needed: `Main._update_world` does the update behind the loading screen before anything of the world is laid
out, then starts the scene in the new one.
- First what must not change is written down as the old settings make it: the chunks with things, blueprints, plots, vessels,
  tamed animals, buried chests, ice holes, fallen stones, the start and the players (`_marked`), and `RING` chunks round
  those and round the changed ones. All else is made anew when walked to; the light layer `nature` of it is dropped. About 20 ms
  a chunk on a PC. Where the two lands meet they are nearly level: with the settings made since «landscape» 92–99.9 % of the
  land keeps its height within a level; a world from before it, 76 % (the window warns of it).
- The new world is laid out in `saves_updating` (`STAGE`), `world.json` last, and takes its folder in one move; the old folder is not
  touched till then and stays unless the player said otherwise. A world whose updated one is there already is not updated again.
  When it fails the list of worlds says so (`WorldUpdate.failed`) and nothing has changed.
- Test: `world_update_test.gd`.

**Moving house to another world** (a playtest action, «Testing» → «World» → «Moving house», single player, where
the cheats work). `src/client/game/moving.gd` (`Moving`): where to (a new world with the generator settings of this
one, or another saved world: `Moving.others`), the columns there (typed, may be left empty: then where the player was
in that world, or its spawn), the radius of what goes (`Relocation.RADII`, 24 by default) and «Keep a copy here».
`start` gathers what the player made round them (`Relocation.gather`), adds the player's parts
(`SaveGame.player_parts` without the place and what of the character belongs to that world; the map with its markers
stays too: `Moving.carried`), writes it as JSON to `moving.json` beside the worlds (`WorldStore.root`; a copy in
`moving_last.json` stays), takes it out of this world unless a copy stays (`Relocation.take_out`), saves and starts
the scene again in the world asked for (`switch_world`, `replace_world` for a new one). That scene reads the file
right after `choose_world` (`Moving.read`, only when it names this world): the player's record is made of the parts
carried over the ones of here, a new world gets no camp of the start (`SaveGame.no_camp`, `Session.from_saved` with
`camp_at` INF) nor a new bag. Once the world round the player is made, `Moving.update` (every frame of play) holds the
player over the target while `Relocation` looks for a place a few candidates a frame (`BUDGET_US` 4 ms), then sets it
all down (`Relocation.apply`), builds the chunks there again, puts the player where they stood in it, checks every
block, thing (with what it holds), light and bed (`Relocation.check`), says so in a toast
(`[moved_all_d_blocks_d]` or `[moving_lost_d_blocks_d]`) and the journal (category `world`, what was lost), deletes
`moving.json` and saves.
`src/shared/game/people/relocation.gd` (`Relocation`, plain data all through: materials and items by id, cells off an
origin): what the player made is every cell within the radius the generator did not leave (`WorldData.WILD` cleared)
but water, leaves and trunks (trees grow and fall by `set_cell`), the things set down that are not another player's
(`by`), the lights and the records of beds and sown grass; each column they take is kept as a profile from the lowest
of its ground (`wild_top`), its lowest built cell and its lowest dug cell up to its highest built cell or thing: built
cells as they are (material, form), the generator's ground as ground, air as air. The search tries places ring by
ring (`STEP` 2) round the target out to `SEARCH` 40 columns, each scored by the change the profiles would make there
(ground to dig or fill, water, trees, cells another built: `WATER_COST`, `TREE_COST`, `MADE_COST`; the vertical shift
the median of the columns'), only where the chunks are made and no thing stands; the first ring with a place of mean
change `GOOD` or less ends it, else the best. `apply` takes away the trees on and round the footprint (their trunks,
the leaves nearer them than any tree kept), writes each profile (built cells as they were, ground only where there is
none, air where there was air), clears the column over it and fills it under it down to the ground, then sets the
beds, the sown grass, the things (`Placed.put` with `Placed.more_of` of their records) and the lights, the hung ones as they hung.
Test `relocation_test.gd`.

**A world whose bundle is missing is not opened** (audit DATA-3, the owner's pick): its cells, trees and
creatures of that bundle would be lost at the first save, and the bundle would drop out of `mods` and `known`
for good. Single player (`SaveGame.missing`) leaves the save unread and unwritten, `main.begin_world` does not
start it, and «Одиночная игра» greys «Продолжить» and names the missing ones under it
(`[world_bundles_missing]`). The server refuses to start such a world (`failed` names them, the host's window
shows it) and does not `renew` into one. A renamed mod (`Mods.RENAMED`) is not missing.

**A world whose save cannot be read is not opened** (audit DATA-4): when neither `world.json` nor
`world.json.bak` can be read (a JSON cut off, another `format`), single player (`SaveGame.broken`,
`refused()`) and the server refuse it the same way as a missing bundle, write nothing into its folder, and the
menu says `[world_save_unreadable]`. An unreadable `world.json` with a good backup opens the backup (the
save before), and the next save writes `world.json` again without replacing the good backup.

**Formats and migrations** (audit DATA-11, GAME-15, the owner's pick: old worlds always stay readable). `world.json`
and each player's record carry `format` (now 2). Reading one (`WorldStore.read_world`, `read_player`) runs the
steps of `SaveMigrations` from its format up to `FORMAT`, in order, on the Dictionary as JSON gave it, so the
modules' `from_dict` read only the format of now; a save of a newer format than the game's is not opened (the
same refusal as an unreadable one). Steps: 1 → 2 — world: the chest and campfire kept by name (`props`,
`chest`) become things `placed`; player: crafting jobs saved before serials get them. A new step: raise
`FORMAT`, add `_world_<n>` / `_player_<n>` and a check in `store_test` (`migrations`); a step is never
removed. What depends on the content loaded stays read as the content loads: renames by `was`, the bundles
by the `content` mark (below), the numbers in chunks by `numberings`.

**Conversions of old saves** (the mark `content` in `world.json`, now 9):
- before 2…8 — the mods split off the base (plants, tools, sounds, music, materials, resources, biomes,
  `Mods.SPLITS`) are added to the world's set; before 6 — the list of mods is expanded into bundles
  (`Mods.expand`, `Mods.RENAMED`);
- a supplementing bundle (only items, recipes, eras, the start and sounds, and beasts when its `bundle.yaml`
  says `joins: true`: `Mods.additive`) enters a world
  with its mod, if the world did not know it and the world has what it needs (decision 4А, `Mods.of_world`).
  What the world knew is written by `known` in `world.json` (all the bundles at the moment of saving), so a
  bundle the player switched off stays off; a world saved before `known` knew the bundles
  `Mods.OLD_ADDITIVE`, and the torch — from the mark 9. A bundle with cells, trees, shrubs, plants or biomes
  does not enter an old world: it changes the ground and the material numbers;
- the numbers in chunk files (cells' materials, tree species, bush types, column biomes) follow the load
  order of the mods, which a mod update or a missing bundle changes. `world.json` keeps every order its chunks
  were written in (`numberings`: a list of `{materials, trees, bushes, biomes}` id lists) and each chunk file
  names its own (`order`, an index; a chunk without it is of the first). At the start the loaded order is
  added to the list when it is new (`WorldGen.number_by`, `numbering.gd`); a chunk of another order is
  translated as it is read (`Numbering.translate`; its cells by the chunk's job, `REMAP_LEVELS` levels a step, not in
  one frame, audit DATA-16), a chunk written names the loaded one. Nothing is rewritten
  in the background, and an unvisited chunk keeps its meaning however many saves follow (audit DATA-1/2).
  A save without `numberings` has one order: before 5 the old list `OLD_MATERIALS`, otherwise `materials`
  from `world.json` (`Numbering.of_world`, `WorldStore.materials_of`); an id no longer loaded becomes stone,
  the first tree species or bush type, or no biome. The old ids of items, recipes and materials are the
  records' field `was` (`Content.canon`, read by `Items.canon`, `Crafting.canon`, `Mat.remap`); there are no
  rename tables in code (audit DATA-11). `was_count` counts only an old id of another name: a thing moved to
  another mod (`tools:planks` → `materials:planks`) is one for one;
- the stairs of the demo and test worlds' houses, things (`tools:stairs`) in a world saved before 2026-12-22 and blocks
  of steps in the ground the generator makes now, are left out as the things are read (`Session.still_set`: those on
  the plan's `old_stairs` columns). One a player set down (`by`) stays, and so do those in a chunk the save keeps, whose
  cells are the old ones (`session_test` `_test_old_stairs`).

**Limits.** A world's set of bundles changes only by the arrival of supplementing bundles; a bundle with
cells or beasts an old world will not see. A renamed record lists the old ids in its field `was` (no code
needed); renaming a bundle needs an entry in `Mods.RENAMED`. A saved chunk returns at once at the stage
SHAPED. A world's set of bundles is decided by shared code (`Mods.of_world`); the material numbers and old
ids are converted by the shared `world_store.gd` and `numbering.gd` (`Numbering.of_world`, `OLD_MATERIALS`,
`CONTENT`), the same for the server. A live mod reload that shifts trees, bushes or biomes during play is
not yet translated in memory (only materials are kept, `Mods.cells_kept`).

**Tests.** `tests/unit/world/store_test.gd` (`save`; `backup`: world.json.bak kept and opened, both unreadable refused; `commit`: a save of several files moved together or not at all), `tests/save_test.gd` (plays, saves, starts again; the world
remembers the known bundles; an old save without a torch and without a sword gets the torch, and the sword
not), `tests/unit/content/content_test.gd` (`old_worlds`: a supplementing bundle enters, a bundle with beasts and a
bundle without what it needs — do not, worlds of the marks `content` 1–9 open with all bundles),
`tests/unit/player/character_test.gd` (old ids in the bag).

**In more detail.** `plan/architecture/simulation.md` («Storing the world»), the decisions about saving in the
journal `plan/decisions.md`.
