# Rare phenomena

Status: ACTIVE (decision 239, backlog 2х item 5, 2026-12-22).

**Purpose.** What comes to the world once a year or more rarely and lasts several days, the same for every
player: a kind of the mods' data (`phenomena`), a calendar the server keeps of it, and what a phenomenon brings.
A game year is 56 days (about 37 hours of play at the default 40 minutes a day), so one lasts days, for a player
to be there while it does. The game sets no goal by it: a line tells of it, a mark stands on the map, and that is all.
The first of them is the steppe in bloom: for five days a year its grass is solid with flowers, wild tulips, poppies
with flax, or feather grass with sage and adonis, another of the three each year. The second is the salmon run (2х item 6):
for five days at the start of every autumn salmon go up the northern rivers to spawn, leaping at the rapids and the falls:
the red sockeye in the mountains, the spotted Atlantic salmon in the taiga and the pines, the pink salmon in the tundra, the peat bogs
and the birch groves (the user's pick, all three of them, 2026-12-22). The third is the flight of the birds (2х item 7): for five days
in spring wedges of geese, cranes and swans pass overhead to the north, for five in autumn back to the south, and some come down to
rest (the user's picks 2026-12-23: all three birds, each over its own lands; five to nine geese in a wedge; none to two flocks over a
player a day; all of them may be hunted).

**Files**
- `content/*/data/phenomena.yaml` — the records, in the bundle of what they concern (the blooms in
  `content/biomes/steppe/`, the salmon run in `content/animals/fish/`, the two flights in `content/animals/flocks/`); the fields are told in `src/shared/content/content_schema.gd` (`phenomena`). An additive kind: a
  world saved before a phenomenon gets it.
- `src/shared/content/phenomena.gd` — the registry (`ALL`, `BY_ID`, `GROUPS`, `LANDS`: the biomes some phenomenon comes to,
  `BROUGHT`: the animals some phenomenon brings → the ids of those that do; `kinds_of(record)`, `bringing(kind, clock)`: by which
  of them it is here now)
  and the year's plan: `plan(seed, year, season)` works out from the world's seed and the year (`Clock.springs`) alone
  what comes in a season and when, so nothing of it is saved and every machine would find the same. `turn_of` — whose
  year it is in a group; `wave(r, start, part)` — how far one has come, 0..1; `check()` — what the validator says.
- `src/shared/game/calendar.gd` — `Clock.calendar`: the phenomena that run (`running`: [id, the share of its season it
  began at]), looked at with each step of the server's clock (`Clock.look_at_calendar`); the signal `changed`; `wave(id, clock)`,
  `going(id, clock)` (on its last days), `bloom(clock)` (the furthest wave of those with plants), `planted()` (those with plants, as
  places in `ALL`); `pin` — one the playtest page holds; `take(list)` — the client's copy, a checked list.
- The way to the clients: `Session._on_phenomena` gives the world `WorldData.phenomena`; `PlayerLink` sends the event
  `phenomena` [[[id, start], …]] to one who comes in and at each change (protocol version 18); each client counts the
  wave by its own copy of the clock.

**When one comes.** `season`, `from`..`to` — the shares of the season its beginning is rolled between; `days`, `rise`,
`fall` — how long it lasts, comes and goes, in days of a season of 14 (a world's longer or shorter seasons stretch them);
`every` — one year in so many; `chance` — the chance in its year. Those of one `group` take turns in their `order`, a year
each, each world from another one of them. A new world's first summer is as natural as any: it may begin with the
poppies.

**What it brings**
- Plants (`drifts`, `cover`, `twos`, `tall`, `biomes`): `Grass._bloom` adds custom plants marked `phenomenon: true` to the open
  grass of its biomes while it runs. They are rolled by a hash of their own, so no other plant moves, and stand in drifts: of
  the record's `drifts` the first whose noise (`size`: wide, middle, small) lies between `over` and `under` there takes the cell, `pure`
  of it its `plant`, the rest `mixed`. None grow under crowns, on bare or trodden ground, on what was mown. They come up and go
  place by place with the wave: `Clock.bloom_place(x, z)` is a column's turn, an integer hash (an even sequence stood in
  slanting rows), the same sum in `grass.gdshader` (`shader_pairs_test`), whose global `phenomenon_bloom` `Sky` sets;
  only one that has come up is picked (`ActionsDig.in_season`). The chunks round the player get only their plants built
  anew when one begins or ends (`ChunkStreamer.grow_again`, `regrow`: a chunk at a time, after everything else to build).
- Things: what its plants give and hide (`gives`, `finds`), as of any plant; its flowers feed bees (`nectar`). The steppe's
  keepsakes: feather grass, six of it a dry bouquet that never wilts; tulip bulbs, planted on a bed and doubled there; poppy
  seeds, baked into rolls (`content/plants/poppy_baking`).
- Animals up the rivers (`runs`: their kinds, whose own `count` is 0, each going up the rivers of its own `biomes`; `run_most`: how
  many near one player at its height; `shoal`: how many come at once): `wildlife_run.gd`, [wildlife/rules.md](wildlife/rules.md)
  «Runs up a river». They are beside the numbers of the land: however many are caught, the river's own fish stay as many. The
  salmon run gives of each kind a male in his spawning dress (for a trophy board, the Atlantic one up to 20 kg) and a female whose roe
  is taken out with a knife and salted, spread on a flatbread or made into bait (`content/animals/roe`). They come to a rod and a fish trap
  at any hour and oftener than others, and a leister takes them in the shallows ([wildlife/rules.md](wildlife/rules.md) «A leister»).
- Flocks overhead (`flocks`: their kinds, whose own `count` is 0, each over its own `biomes`, one with none over any land; `flies` north or
  south; `flocks_a_day`: how many come over a player a day, from 0 to 2; `flock_lands`: the share that comes down):
  `wildlife_flight.gd`, [wildlife/rules.md](wildlife/rules.md) «The flight of the flocks». The clock and the world's seed say at what
  hours, the same for everyone; the day it begins has one for certain. Beside the numbers of the land too. Geese leave down on
  the shore where they rested; a bird call turns a flock to come down (`content/animals/flocks`: the birds, the bird call, goose down, the
  down jacket, goose with apples).
- News and a mark (`news`, `mark`): only for a character who has been in a land it comes to, of one that names no lands (a flight) to
  everyone, with no mark. `Places.look` notes these lands
  untold (`Knowledge.lands`, `Phenomena.LANDS`); while the phenomenon runs the HUD tells its `news` once (`Hud._tell_phenomena`, not on
  its last days) and its mark stands on those lands on both maps (`PlaceMarks.running`).
- An article of the knowledge book: a `guide` record with `opens: phenomenon` and `phenomena: [ids]` opens when the character
  first stands in one of them under the open sky, once it has come far enough (`Notice.COME`); of one that brings animals,
  when the character first sees one of these. The page of a bird of the flights says over which lands it passes and in which
  seasons, and what it leaves (`KnowledgeBook._creature_card`).
- Parts of a collectible card ([cards.md](cards.md), a way with `event: phenomenon`): for being there while it runs, of one that
  brings animals for one of these near.

**To add one**: a record in the bundle of what it concerns, its `title` and `news` in en and ru, a `mark` (a picture of
`PlaceMarks`), an article. What it brings that no phenomenon brought yet asks `Clock.calendar` by the record's id or a field of its own
in the schema: on the server a step of the session (`calendar.runs`, `calendar.wave`), on the client the same copy
(`game.clock.calendar`, its signal `changed`). A thing of a far land is something special, never what progress asks for.

**To see one**: «Testing → World → Rare phenomenon» holds any of them at its height (the cheat `phenomenon`); the shot key
`phenomenon` (with `comes`: so many of its animals are waited for by the player; `wedge` [kind, how many, how many cells past the
player its leader is drawn]: a flock over the player); shots `steppe-*`, `salmon-run*`, `flight-*`. While the playtest page holds a flight a
flock comes every `FLOCK_PINNED` 20 seconds. The benchmark's run «New» times the steppe plain and in bloom, a river plain and in the
run, a lake shore with a wedge overhead ([logs.md](logs.md)).

**Tests**: `phenomena_test.gd` (the plan, the wave, the calendar, the plants, the lands, the notice, what is brought), `wildlife_run_test.gd`
(the run), `wildlife_flight_test.gd` (the flight), `shader_pairs_test.gd`,
`chunk_job_test.gd`, `view_test.gd` (the texture), `net_requests_test.gd`; `progress_test` gathers feather grass in a held bloom.
