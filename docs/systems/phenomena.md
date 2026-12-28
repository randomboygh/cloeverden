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
player a day; all of them may be hunted). The fourth is the meteorite (2х item 8): once a year, each time in another season, a stone
falls from the sky into the taiga («A stone from the sky» below). The fifth is the eclipse of the sun (backlog 2я item 16): once in
three years, everywhere («An eclipse of the sun» below).

**Files**
- `content/*/data/phenomena.yaml` — the records, in the bundle of what they concern (the blooms in
  `content/biomes/steppe/`, the salmon run in `content/animals/fish/`, the two flights in `content/animals/flocks/`, the meteorite in
  `content/biomes/taiga/`, the eclipse in `content/core/data/`); the fields are told in `src/shared/content/content_schema.gd` (`phenomena`). An additive kind: a
  world saved before a phenomenon gets it.
- `src/shared/content/phenomena.gd` — the registry (`ALL`, `BY_ID`, `GROUPS`, `LANDS`: the biomes some phenomenon comes to,
  `BROUGHT`: the animals some phenomenon brings → the ids of those that do; `kinds_of(record)`, `bringing(kind, clock)`: by which
  of them it is here now)
  and the year's plan: `plan(seed, year, season)` works out from the world's seed and the year (`Clock.springs`) alone
  what comes in a season and when, so nothing of it is saved and every machine would find the same. `turn_of` — whose
  year it is in a group; `wave(r, start, part)` — how far one has come, 0..1; `check()` — what the validator says.
- `src/shared/game/nature/calendar.gd` — `Clock.calendar`: the phenomena that run (`running`: [id, the share of its season it
  began at]), looked at with each step of the server's clock (`Clock.look_at_calendar`); the signal `changed`; `wave(id, clock)`,
  `going(id, clock)` (on its last days), `bloom(clock)` (the furthest wave of those with plants), `planted()` (those with plants, as
  places in `ALL`); `pin` — one the playtest page holds; `take(list)` — the client's copy, a checked list.
- The way to the clients: `Session._on_phenomena` gives the world `WorldData.phenomena`; `PlayerLink` sends the event
  `phenomena` [[[id, start], …]] to one who comes in and at each change (protocol version 18); each client counts the
  wave by its own copy of the clock. An entry of one that fell from the sky is [id, the day it did, x, z of the middle of its
  circle].
- `src/shared/game/nature/eclipses.gd` — `Session.eclipses`: when an eclipse comes; `Calendar.eclipse` names the one going on.

**When one comes.** `season`, `from`..`to` — the shares of the season its beginning is rolled between; `days`, `rise`,
`fall` — how long it lasts, comes and goes, in days of a season of 14 (a world's longer or shorter seasons stretch them);
`every` — one year in so many; `chance` — the chance in its year. Those of one `group` take turns in their `order`, a year
each, each world from another one of them. A new world's first summer is as natural as any: it may begin with the
poppies. `season: any` is another season each year, the one before the last year's (`Phenomena.season_of`). One that `waits` so many
days only has its time to come opened by the plan (`Calendar.waiting`): the hour is picked by its own rules (`Phenomena.falls`: those of
`Meteorites`; `Phenomena.darkens`: those of `Eclipses`).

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

**A stone from the sky** (the meteorite, 2х item 8; the user's picks 2026-12-26: once a year of the game, each time in another season;
some 500–1200 cells off, now and then right before one's eyes and without harm; no place on the map but a circle; a crater 20 cells wide
with the wood down as far as 34; its look in the game's own flat pixels). `Meteorites` (`src/shared/game/nature/meteorites.gd`,
`Session.meteorites`, a step of `Session.step_storms`) says when and where, `Meteor` (`meteor.gd`) what it does to the land, `MeteorView`
(`src/client/view/effects/meteor_view.gd`) shows it.
- When: from the share of its season rolled for the year it `waits` 9 days for a clear dark night with somebody awake under the open
  sky (`clear_night`, on the average `SOON` of such a night); past `LATE` of that time any hour and weather will do, past `LAST` anybody.
  A year it missed (nobody played) is gone.
- Where (`look_for`, a try a tick, so no frame does much): level dry land of its `biomes` `falls` cells from the one it flies over,
  that nobody has changed, claimed or set anything on (`UNTOUCHED`), laid out without being made (`LandLayout.lay_out_apart`), with little
  of the sea on the way there. In `before_eyes` of the years, if that player stands in such a land, 14–17 cells north or south of them
  instead (`_place_near`): nobody within `HARMLESS`, no building, no tame animal. It hurts nobody: the earth thrown out lies at most
  `PILES` 2 levels over the land it fell on, so who stands in a hollow beside the crater is not buried (a body gets up onto two), no
  trunk lies on anybody (`Felling.CLEAR_OF`), nor does the stone, a fall with the ground that is dug away is forgiven (`forget_fall`)
  and the beasts are put on the new ground (`Wildlife.set_down`), for one more than a step off it walks no more.
- It flies over everyone at once: `flew` → the event `meteor` [where, whether that is the place itself]. The place is told only to those
  who see it strike (`WITNESS` cells); the others get the side it goes down on, the middle of its circle, so no client has a crater to give
  away. As the thunder is over (`TOLD_AFTER`) the calendar tells of it (`Calendar.fallen`): for 5 days its news («on which side») go
  to everyone, been there or not, and both maps show a dashed circle of 110 cells it lies somewhere in (`PlaceMarks.circles`, `Minimap._draw_circle`).
  One searches there by the smoke and by the wood that lies away from it.
- The crater (`Meteor.shape`: a bowl of `CREST` 10 cells, `DEEP` 4.6 levels, a rim, rays of earth, the middle burnt; `_ease` so that
  its sides can be walked everywhere) and the wood (all of it within `DOWN` 34 cells, ever less as far as `SPARED` 46), each tree away from the
  middle, whole on gentle slopes too (`rough` of `Felling.blow_over`; where even so it has no room it falls to logs and branches). Struck before one's eyes it goes outwards as a wave (`strike`, `step`, `WAVE` cells a second, at most `WAVE_US` a tick); struck
  far off it is laid bit by bit as its land is made (`lay`, `LAY_US` a tick), before anybody comes in sight, and only once the land's last
  stage is done. The ground is dug in squares of 8 by 8 cells: `WorldData.refresh_shapes` works out anew all the ground within the bounds of
  what was changed, so rings round the middle cost five times as much. A chunk whose trees went down is told of whole
  (`WorldActions.chunk_changed`: `ChunkStreamer.on_chunk_changed` builds and paints it once, `PlayerLink` sends it once).
- The stone: six cells of the materials with the roles `meteorite_hot`, `meteorite` (`content/resources/stone`; two pieces of
  `resources:meteoric_iron` a cell, an iron pickaxe). Hot it glows, smokes and ticks till the next sunrise, or till a bucket of water is
  poured over it (`ActionsPond.hot_ahead`): it hisses and is dark at once. Digging it hot does no harm.
- Its iron (`content/tools/meteorite`) is for joy, nothing asks for it: a knife as sharp as steel that lasts twice as long, a lamp that
  never burns down, a singing bowl a touch on a table rings (`bell_reach`, `bell_sound`), a shard on a stand whose plate says the day
  it fell (`day_plate`, [furniture-openings.md](crafting/furniture-openings.md)). The content graph finds the iron through
  `Phenomena.FALLEN`: what falls `lives` in the biomes of the record that `waits` (`ContentWays`).
- What is seen: the view shows no sky, so the stone passes between the eye and the ground. `Sky.bolide` is its light: while it outshines
  the moon it is the one light that casts, so the shadows run round the trees. Far off it goes over the edge of the picture, lights the
  land once more from beyond it and its thunder comes seconds later; near by it comes from behind the player over the whole picture,
  flashes, throws up earth, its blow bends the grass and the crowns (`Sky.blow`) and the wood goes down behind the ring of dust
  (`ChunkStreamer.fell_trees`, `TreeHits.blown_from`). One shader draws the flight, the blast and the smoke (`shaders/meteor.gdshader`,
  the stone's turning pictures `assets/meteor.png` of `tools/art/meteor/meteor.py`), all of it flat tones on the game's own pixels: the user
  sent a soft, blurred one back. From the player's own eyes (the test views) the flight is only light and sound.
- Saved in `world.json` (`meteorites`: what fell in the last year, so that a crater whose land is not made yet is laid later; the year each
  came last; the day of the last fall). A flight saved in the middle has come down.
- Its article opens, and a card's part comes, for who was awake as it flew over or stood by a crater (`Meteorites.met`).

**An eclipse of the sun** (backlog 2я item 16; the user's picks 2026-12-26: once in three years, no black sun on the screen, the full
influence on the world; four minutes in all at the default pace of the day, a minute and a half of them dark).
- When: `Eclipses` (a step of `Session.step_storms`) waits 10 days of its season for a clear day with somebody awake and enough of it
  left (`HOURS`: the sun is up and not low all the while, in winter too), on the average `SOON` of such hours; past `LATE` of its
  time the weather clears for it, past `LAST` it comes under any sky. `WARNS` 1.2 hours of the game (two minutes) before the moon
  touches the sun it is put into the calendar, so its news are told to everyone; the weather holds till it is over. A year it missed is gone.
- How far it is: `darkens` [2.4, 0.9] of the record, the hours in all and the dark ones of them. The server sets `Clock.eclipse_at`,
  `eclipse_days`, `eclipse_dark` (in the clock's snapshot, protocol version 33) and every clock counts `Clock.eclipse`, the share of
  the sun covered, 0..1; `eclipse_passing()`: past its middle.
- What it does follows from that share alone. `Clock.daylight()` falls (`eclipse_left`: little at first, to `ECLIPSE_LIGHT` 0.1 at the
  whole of it), and with it all that asks the daylight: the hens and the beasts of the day lie down, the owls, wolves and hedgehogs get up,
  the birds fall silent, crickets and fireflies come out, players are harder to see (`Sight`). `Warmth.daily` is colder by
  `ECLIPSE_CHILL` (some 8° in all), `Clock.day_part()` is dusk for the fish. As the light comes back the cocks crow and the birds sing as at
  dawn (`Voices`, `Nature`). It is no night for the book, the cards, a newcomer's steps and the meteorite (they look at `eclipse`).
- What is seen: the view shows no sky. `Sky` makes the sun's light whiter and weaker (`eclipse_sun`, never quite none, so that no
  other shaders are asked for by day). In the shade of the trees the flecks turn into crescents (`EclipseSuns`,
  `src/client/view/light/eclipse_suns.gd`, `SunRays`: a pinhole's picture of the sun, on spots of the ground that a tree shades; the way there is
  the drawn shadows' way, `shadow_way`, not the light's; `eclipse_suns.gdshader` asks the sun's own shadow and draws nothing of them on a
  place the sun lights). The moon's shadow runs over the land as the last of the sun goes and off it
  as the first comes back (`Sky._run_umbra`, `umbra` of `grade.gdshader`); behind its edge the land is as dark at once as in the middle, and as the light
  itself goes that shadow gives way by just as much (`umbra_strength`), so the land darkens once and lights up once.
- Saved in `world.json` (`eclipses`: the year it came last, the one going on).

**To add one**: a record in the bundle of what it concerns, its `title` and `news` in en and ru, a `mark` (a picture of
`PlaceMarks`), an article. What it brings that no phenomenon brought yet asks `Clock.calendar` by the record's id or a field of its own
in the schema: on the server a step of the session (`calendar.runs`, `calendar.wave`), on the client the same copy
(`game.clock.calendar`, its signal `changed`). A thing of a far land is something special, never what progress asks for.

**To see one**: «Testing → World → Rare phenomenon» holds any of them at its height (the cheat `phenomenon`), a meteorite comes down at
once, before the one asking if they stand in the taiga (shot key `meteor`: seconds after it is first seen; shots `meteor-*`), an eclipse begins at once, by day and under a clear sky (shot key
`eclipse`: the share of the sun covered, held; shots `eclipse-*`; the cheat `eclipse` the same); the shot key
`phenomenon` (with `comes`: so many of its animals are waited for by the player; `wedge` [kind, how many, how many cells past the
player its leader is drawn]: a flock over the player); shots `steppe-*`, `salmon-run*`, `flight-*`. While the playtest page holds a flight a
flock comes every `FLOCK_PINNED` 20 seconds. The benchmark's run «New» times the steppe plain and in bloom, a river plain and in the
run, a lake shore with a wedge overhead, the crescents of an eclipse, a meteorite coming down again and again by night ([logs.md](logs.md)).

**Tests**: `phenomena_test.gd` (the plan, the wave, the calendar, the plants, the lands, the notice, what is brought), `wildlife_run_test.gd`
(the run), `wildlife_flight_test.gd` (the flight), `meteor_test.gd` (the hour, the place, the crater, the save, the view), `eclipse_test.gd` (the years, the hour, the share covered, what follows from it, the news,
the save, the test page), `shader_pairs_test.gd`,
`chunk_job_test.gd`, `view_test.gd` (the texture), `net_requests_test.gd`; `progress_test` gathers feather grass in a held bloom.
