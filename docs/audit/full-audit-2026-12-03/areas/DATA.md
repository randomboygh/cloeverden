# DATA audit 2026-12-03 (commit 5e87467): saves, world data, content loading

**What I read.** Whole: `src/shared/world/world_store.gd`, `save_migrations.gd`, `numbering.gd`,
`src/server/server_store.gd`, `src/client/save_game.gd`, `src/shared/game/storms.gd`, `src/shared/game/ice.gd`.
Ranges: `world_cells.gd` (vars 120-210, drops 680-760, saving 975-1130), `world_gen.gd` 254-430 (pack, numbering,
restore jobs), `session.gd` 200-292 and 393-420, `actions_gather.gd` 160-200, 369-389, 555-720,
`actions_nature.gd` 140-200, `world_actions.gd` 560-585, `wildlife_herds.gd` (to/from dict, recovery),
`wildlife_spawn.gd` 254-284, `clock.gd` 547-569, `vitals.gd` 480-506, `knowledge.gd` 148-210,
`placed_kinds.gd` 368-400, `inventory.gd` (stamp), `felling.gd` 66-126, `growth.gd` 255-336, `mods.gd` 60-240,
`materials.gd` 259-268, `tools/web_patch.py` 180-245 (IDB pass), `docs/systems/saving.md`, `docs/DATA_MODEL.md`
«Numbers during play», «Saves». Diffs of #1113, #1112, #1111, #1108, #1101, #1098, #1095, #1091, #1078, #1076.
**Checks run.** Two scratch scripts (in `scratchpad/work-DATA/`, not committed), Godot 4.5.1 headless,
`XDG_DATA_HOME` own:
- `nature_growth.gd`: seed 42, 17×17 chunks (289) made by `Session.make_chunk`, four wind places over the
  square, `Storms.step_around` 4000 ticks of a ripe calm autumn then 4000 ticks of full wind per year, spring
  (`on_season`) between years; counts, save/read timings (median of 5), `expire_sacks` timing (median of 5);
  pack/unpack of a picked bush.
- `save_bench.gd`: 30 s of a real-speed storm round one player; 600 chests full of stacks: single player's
  world.json cost, its parse, the server's cached part texts.
**Limits.** No phone measurement (×10 for GDScript per the method). Did not rerun validate / the suites (the
lead runs them).

---

### DATA-101 · High · Correctness
- **What:** The spring reset of what was gathered or blown off (berries picked, twigs broken, seeds and fruit
  taken, grass cut short) runs only over the chunks in memory at the moment the season turns. A saved chunk
  that is not loaded then keeps last year's records for good: its bushes stay picked, its trees bare of
  branches and fruit, until some later spring happens to find it loaded.
- **Where:** `src/shared/game/world_actions.gd:563-577` (`on_season`: `world.bush_picked.clear()` …
  `world.tree_fruits.clear()`: the in-memory dicts only); `src/shared/world/world_cells.gd:995-1020`
  (`pack_chunk` saves `tree_records`, `bushes` lists with no year/day); `world_cells.gd:1083-1094`
  (`unpack_chunk`: `map[t[0]] = t[1]` as saved, no clock check); `world_cells.gd:312-328` (a dropped chunk's
  records are erased from the dicts, so nothing outside memory is reset).
- **Evidence:** scratch `nature_growth.gd`: a bush picked, its chunk packed and unpacked into a new
  WorldData → "still picked = true"; nothing in `WorldGen.start/step` or `Session.from_saved` looks at the
  clock for a restored chunk (grep `bush_picked|tree_fruits` in `src/`: only `on_season`, the gather rules and
  the drawers). Single player reloads only the chunks near the player, so every chunk picked (or stripped
  by a storm, DATA-102) in an earlier session and away from the player when spring comes stays exhausted.
  On a server only across a restart (edited chunks are never dropped in a session).
- **Why it matters:** Player-visible: a far berry patch or orchard never gives again; storms make this hit
  most forest chunks round where the player was.
- **Proposed fix:** Save the year (`clock.day / days per year`, or a spring counter) in the chunk record
  (`pack_chunk` gets it from WorldGen/Session) and, when a saved chunk is restored (`WorldGen.made` for a
  restore job, or `unpack_chunk` with a `year` argument), drop its gathered records and cut-grass turf when a
  spring has passed since. Old chunks (no year) count as "last year". Round-trip test in `store_test`.
- **Effort:** S. **Risk:** low. **Confidence:** high (traced + scratch).

### DATA-102 · High · Performance / Data
- **What:** The new natural events (#1076 branches and blow-downs, #1078 wind seeds and saplings, #1091
  fruit falling in a calm, #1064 berries knocked off) write into chunks as player edits: each marks its chunk
  `edited` (kept in memory for good, saved) and the branches and fruit they lay never go away (no `until`,
  unlike wash-up and kills). So with years and with the area the players crossed, the saved drops, the saved
  chunks, the chunks pinned in memory and the per-2-second scan of every drop all grow without bound.
- **Where:**
  - `src/shared/game/actions_gather.gd:652-664` (`blow_branch`: `note_edit` + `heap_drop`, no `until`),
    `:668-681` (`drop_fruit`: same), `:563-573` (`blow_berries` → `_scatter`); `src/shared/game/actions_nature.gd:144-185`
    (`blow_seeds` sets cells, `blow_tree_seed` `set_field` + `note_edit`).
  - `src/shared/world/world_cells.gd:979-985` (`note_edit`: `c.edited = true; unsaved[...]`), `:698` (`add_drop`
    → `note_edit`).
  - `src/shared/world/world_gen.gd:254-256` (`forget`: `if c != null and c.edited: return false`).
  - `src/shared/game/actions_gather.gd:369-389` (`expire_sacks`: every drop of every chunk in memory) called
    every `SACK_CHECK` = 2 s (`src/shared/game/session.gd:71,414-418`).
- **Evidence (scratch `nature_growth.gd`, 289 chunks, seed 42; storm-saturated years):**
  - edited chunks 0 → 142 after the first storm season (3 after a calm ripe autumn alone), 148 after 3 years.
  - drops 0 → 1538 → 2738 → 3736 (items 1860 → 3720 → 5580): about +1200 drops a year, never taken back;
    one chunk held 81 drops (file 4.2 KB). Wind saplings (`fields`) 209 → 351.
  - `expire_sacks` over 3736 drops: **3.4 ms desktop median** (≈ 34 ms on a phone, the single player's
    in-process server) every 2 s, growing linearly with years.
  - pack + write: 0.57 ms/chunk desktop (289 chunks 164 ms); a real-speed storm (`save_bench.gd`, wind 2.0)
    marks ~11-13 chunks unsaved per 30 s per player, so every autosave during a storm writes a dozen chunks
    (≈ 6 ms each on a phone, one a frame in single player; all in one frame on the server, NET-3 rest).
  - Memory: an edited chunk is never dropped: ~52 KB of arrays each (cells/natural/shapes 3×12 288 B + 7
    column masks ×256×8 B), unverified beyond that arithmetic; a long-lived server's storms pin every forest
    chunk any player passed.
- **Why it matters:** Cost that grows with the world's age and the area travelled, on the server's tick and in
  the save; the phone pays it in single player.
- **Proposed fix (needs the owner's pick on design):**
  1. Natural drops lie a while: an item YAML field (`lies_days`, or reuse `spoils`) gives branches and fruit
     an `until` like wash-up, so `expire_sacks` takes them (content is data).
  2. Natural changes mark the chunk `unsaved` but not as pinned, or let `forget` drop an edited chunk that is
     saved (not in `unsaved`): it comes back from the store.
  3. `expire_sacks` only over chunks that hold a timed drop (an index kept by `add_drop`/`take_drop`), or a
     spread job like `decay`.
- **Effort:** M. **Risk:** medium (gameplay: how long wood lies). **Confidence:** high (measured).

### DATA-103 · Medium · Performance (extends NET-3 rest / NET-4)
- **What:** Single player writes `world.json` whole, pretty-printed, in one frame each 30 s: no part cache as
  the server has since #1097.
- **Where:** `src/client/save_game.gd:301-317` (`to_saved` + `put_beside(..., meta)` pretty); server's cache
  `src/server/server_store.gd:263-292`.
- **Evidence:** `save_bench.gd`, 600 chests full: to_saved + stringify **14.2 ms desktop median** (≈ 140 ms
  phone), 268 KB; the server's part texts on the same session: 13.3 ms first, 2.9-4.2 ms cached.
- **Why it matters:** A frame hitch every 30 s on a phone with a big base; the save is the in-process
  server's world anyway.
- **Proposed fix:** Move the part-text cache (`_part_texts_of`, `_placed_text`, `_joined`) into a shared
  helper used by both writers (no indent in single player either), or fold into the NET-3 rest work.
- **Effort:** S. **Risk:** low. **Confidence:** high (measured).

### DATA-104 · Low · Correctness
- **What:** Single player's 30 s save packs chunks one a frame (`CHUNKS_PER_FRAME = 1`) and the player and
  world.json only at the end, so the snapshot is not of one moment: a block dug or a drop picked up in a chunk
  already packed is in the bag and still in the chunk file; a block placed is in neither. The commit is
  atomic, so it shows only when the game dies before the next save (Android killing the app, a crash).
- **Where:** `src/client/save_game.gd:228-252` (`update`), `:293-295` (`_write_chunk` packs at write time),
  `:301-317`.
- **Evidence:** traced; not reproduced (needs a kill between saves).
- **Why it matters:** Item duplication or loss after a crash; single player only (the server snapshots in one
  frame).
- **Proposed fix:** Pack the queued chunks at `_take_unsaved` (cheap: the packed arrays are copy-on-write) and
  only write them a frame at a time.
- **Effort:** S. **Risk:** low. **Confidence:** medium.

### DATA-105 · Low · Docs
- **What:** Stale docs of saved state.
  - `src/shared/world/world_cells.gd:76-78`: ice holes "Not saved: they skin over in a day anyway", but
    `Session.to_saved` saves `ice_holes` (`src/shared/game/session.gd:234`, `ice.gd:208-224`).
  - `src/shared/game/ice.gd:143-144`: the doc comment of `to_saved` ("The holes for world.json …") sits on
    `step_thin` (#1113).
  - `docs/DATA_MODEL.md` «Saves» lists world.json's fields without `numberings`, `tame`, `herds`, `vessels`,
    `ice_holes`.
- **Proposed fix:** Correct the three; `doc_index --check` does not catch them.
- **Effort:** S. **Risk:** none. **Confidence:** high.

### DATA-106 · Low · Performance
- **What:** The list of worlds parses every saved world's whole `world.json` (with every chest) to show its
  day, date and time played.
- **Where:** `src/shared/world/world_store.gd:132-146` (`list_worlds` → `read_world`).
- **Evidence:** parse of a 268 KB world.json (600 chests): 7.8 ms desktop median (≈ 80 ms a world on a phone).
- **Proposed fix:** Write a small `summary.json` (seed, settings, mods, day, saved, played) beside world.json
  in the same commit; read it first.
- **Effort:** S. **Risk:** low. **Confidence:** high.

### DATA-107 · Low · Correctness
- **What:** A player's knowledge of plants and creatures is read by the id as saved, not through `was`
  (`Content.canon`), so a renamed plant or creature loses what the player knew of it (the items do go through
  `Items.canon`).
- **Where:** `src/shared/game/knowledge.gd:182-185` (`_facts_from` with `plant_record(id)` / `AiRules.SPECIES.has(id)`),
  `:148-153` (`Content.find`, no canon).
- **Proposed fix:** `Content.canon(kind, id)` in `_facts_from` (plants by their kind, creatures by `creatures`).
- **Effort:** S. **Risk:** low. **Confidence:** high (traced).

---

## Old rows (2026-11-27), checked in code
- Fixed: DATA-1, DATA-3, DATA-4, DATA-5 (one `Session.to_saved`; `levels` still written and unread),
  DATA-6 (`Mods.REGISTRIES`; `hold_most` reset in `Trees.refresh`), DATA-8 (`MAX_DEPTH` 64; YAML 1.1 `yes/no/on/off`
  booleans remain, `yaml.gd:283-286`), DATA-9, DATA-10 (`content/core/test_world.yaml`), DATA-11, DATA-12, DATA-13
  (`generation_test._test_golden`), DATA-14, DATA-15, DATA-16 (`REMAP_LEVELS`). DATA-7 partly (the cap and
  `engine_problems` reported; the server only prints them).
- still open: DATA-2 (live part: `Mods.rescan(true)` keeps only `Mat`, `mods.gd:91-97,131-135`; Trees, Bushes,
  Biomes reorder under the live world, and chunks made after it are tagged with the load-time `numbering`).
- still open: DATA-17 (`land_cover.gd:22` `_cover_row` 258 lines, `land_water.gd:10` `_water_row` 188; 36 `grids[`).
- still open: DATA-18 (a) seed through JSON (`config.gd:155` `int(next)` unbounded), (c) a broken chunk file kept
  (`world_gen.gd:337` only `push_error`).

## Healthy
- **Atomic, all-or-nothing saves** (`WorldStore.commit`: chunks and records beside, world.json last, the old one
  as `.bak`; `_written` checks; `remove_beside` at start) for both writers; `read_world` falls back to `.bak` and
  refuses an unreadable or newer save without writing; a missing bundle refuses the world (`Mods.missing`).
- **Web store:** the patched IDB pass (`tools/web_patch.py` `survivium_push`) puts every noted path in one
  `readwrite` transaction, and a commit's renames happen in one frame, so the browser keeps a whole save or the
  one before.
- **Numberings** (`numbering.gd`): every numbered kind (materials, trees, bushes, biomes) has its id table per
  chunk order; old chunks without `order` read as the first; translation before regrow; cells a few levels a step.
- **New saved state is bounded and checked:** herds and fear decay out of the dict (`wildlife_herds.gd:118-161`)
  and are read with type/range checks; ice holes capped at `MOST` 256; wash-up capped at `WASH_MOST` 12 a chunk
  and taken back by `until`; tea effects clamped on load; knowledge events filtered by `EVENTS`; clock weather
  saved by id. Thin ice, snowdrifts, flowers by season, lilies and music moments add nothing to the save.
- **Server world.json cache (#1097):** keyed by the hash of each part's data and of each thing (+ the
  Inventory `stamp`, bumped on every `changed` and on spoil; no code writes `slots` from outside), so it cannot go
  stale through a missed dirty mark; 3 ms cached vs 13 ms whole on 600 chests.
- Save/read of chunks: 0.57 ms pack+write, 0.08 ms read per chunk on desktop (289 chunks, median of 5).

## Not covered
- Phone timings (only desktop ×10); memory per pinned chunk measured by arithmetic only.
- `land_*` generator per-row budgets, `grass.gd` and `currents.gd` internals; content YAML numbers file by file
  (left to `validate`/`content_report`, run by the lead).
- A real crash between frames of single player's save (DATA-104) and a downgrade (an older game opening a save
  with the 5-element wash-up drops, `FORMAT` unchanged).
- Whether a hosted server and single player's `SaveGame` can ever write the same folder at once (traced only
  that `save.enabled` is off when joined).
