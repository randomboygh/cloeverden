# Data of the kind creatures

Part of [Beasts](../wildlife.md). The kind `creatures` and its fields.

**Data.** The kind `creatures` (`health`, `carcass`, `bite`, `stamina` (seconds of a hard run before it tires, see the rules' page; a wolf 60, a fox 30), `mass`, `diet`, `speed`, `sight`,
`human_wariness`, `patient` (it does not fear people and yet lets them come up to it: only a blow rouses it, a wild bull), `fire_wariness`, `active`, its day ([day.md](day.md)): `hunger_days` (from fed to ravenous, 1), `waters` (it goes to the water at dawn and at dusk, true), `naps` (the share of a day a plant eater of the day lies at noon, 0.12), `count`, `brood` (young a year for each grown one: how fast a district hunted short fills again in spring; a rabbit 4, a bear 0.5, default 1), `sprite`, `frames`, `walk`, `hop`, `attack`, `call` (frames of its cry; with `call_aside` drawn from the side alone, it turns so to cry), `sit` (of it lying down and asleep), `run`, `hurt`,
`death`, `idle_anim`, `graze` ([the first, how many]: which of its idle frames have its head down at the ground, shown as it drinks), `views`, `shade` (how much darker the picture is drawn than it looks: a white fleece would be one white blot in the sun; the book and its card make it lighter by so much),
`flies`, `swims`, `ashore`, `hops`, `walks`, `after_rain`, `winter` (false: not about in winter, `wanted` 0 then, those about leave out of sight: butterflies, ducks), `seasons` (the seasons it is about in, none: all; out of them `wanted` 0 the same way: the salmon in summer and autumn, the burbot in autumn and winter, `Wildlife.in_season`), `bites` (a fish's parts of the day for biting, `Clock.day_part`: dawn, day, dusk, night; none: any) and `off_hours` (how often it comes out of them, 0.2 by default: a slack bite), `eager` (how many times more readily it comes to a float and into a fish trap, 1 by default), `speared` (the chance a leister takes it in the shallows or in a leap, 0.4 by default; [rules.md](rules.md) «A leister»), `flight`, `tints`, `flock`, `wild_young` (the share of its `young` among a wild flock, 0 by default: calves), `roost`, `likes`, `loves` (of those, the ones it goes for first, oftener (`LOVE_CHANCE`) and farther (`LOVE_REACH`), standing on them `LOVE_LINGER` times longer: a rabbit on clover), `biomes`, `strays_to` (biomes a few of it live in too: the share `strays` of its `count`, 0.1 by default),
a bird of the flocks a rare phenomenon brings ([rules.md](rules.md) «The flight of the flocks»): `aloft` (its picture in the air), `beats`, `brakes` (its frames there: of a wing beat, of coming down), `flap` (frames a second), `glides` (the share of the time it glides), `rank` (how far apart they keep in the wedge),
`calls`, `alarm`, `crows` (it calls seldom and loud, most of all at daybreak: a rooster), `track` (the prints of the trail a wild one leaves for a hunter to read: `hoof`, `boar`, `paw`, `small_paw`, `bear`, `hare`, `bird`; none by default, [trails.md](trails.md)), taming: `tame_food`, `tame_feeds` (the most feedings it takes), `sex` (the names it is given, [bonds.md](bonds.md)), `tend_swing`, `wool`, `wool_days`, `wool_most` (pieces a shearing gives with shears, a knife gives half), `milk`, `milk_days`, `milk_most` (jugs a milking gives: once in so many days, into an item that `milks`), `wool_looks` (looks of the wool or the udder in the picture, from the whole fleece, the full udder, to just shorn, milked), `breed_days` (0: never by pairs), `herd`, `trapped` — a
live item from a live trap; keeping it in a yard ([yard.md](yard.md)): `eats` (0: it needs no care), `grazes`, `drinks`, `starves_days` (0: it never dies of hunger), `lays`, `lays_days`, `sheds` (a bird of a flock leaves it where the flock rested), `sheds_days`, `dung`, `dung_days` (its droppings, a piece in so many days), `whistle_reach` (cells it hears its owner's whistle from, 40 by default), `clutch`, `broods_days`, `mate`, `bears_days` (young born alive every so many well kept days with a `mate` in the yard), ridden ([riding.md](riding.md)): `rides`, `ride_walk`, `ride_run`, `ride_wind`, `ridden`, `tack`, `seat_up`, `seat_back`, `seat_walk`, `seat_run`,
`young`, `grows_to`, `grows_days`, `breeds` (the looks of a kind that are told apart and inherited, the first the wild one's: the picture has the views' rows once for each, one under another, and with `wool_looks` all of them once for each look of the wool), `wild_breeds` (the wild ones of another breed: a list of `breed`, the `share` of them, 1 by default, and the `biome` it holds in, none: any; one roll goes through those that fit the land it comes to, `Wildlife._wild_look`: a wolf is white in the tundra, elsewhere one in ten black, one in ten brown, the others grey), `roost`: `coop` or `fold` (a roof for the night, by its own feet); `raids` — comes by night for a tame one asleep in the open: the fox, the wolf (`raid_days` how seldom, `raid_least` the lightest it takes, `raid_fenced`: only by a gap in the fence or an open gate)) in the bundles `content/animals/<beast>/`; the picture is the bundle's
`sprites/creatures/<sprite>.png`: a row per side (`views`: 1 — from the side; 3 — side, front, back), in a
row `frames` frames — standing, `walk` frames of a step or wing strokes, the last `hop` of a flyer — hops on
the ground (crouched, in the air; a flyer without `hop` is a butterfly, `Wildlife.sits_still` — does not walk
on the ground and is not pushed: it either flies or sits in place with folded wings and now and then, each at
its own time, flaps them (`SIT_GAP`, `SIT_FLUTTER`, `SIT_FLAP_RATE`)), after them `attack` — an attack (a
dash to a bite, the first — while the beast warns; with `warns` the first so many, over and over, `WARN_FRAME` each: a bull pawing the ground), then `call`, `sit`, `run`, `hurt` and `death`, the others (after the step) — of
rest (drawn by `tools/make_creatures.py`
with `tools/creature_kit.py`, the frog — `tools/make_frog.py`, fish — `tools/make_fish.py` (the salmon of the run — `tools/art/animals/salmon_run.py`), the boar,
the fox, the black grouse, the deer and the hare — `tools/make_sprites.gd` from `tools/art/boar_art.gd`, `tools/art/fox_art.gd`,
`tools/art/grouse_art.gd`, `tools/art/deer_art.gd` and `tools/art/rabbit_art.gd` (the user's references,
the way the player is drawn), the sparrow, the crow, the owl, the duck and the squirrel — also `tools/make_sprites.gd`,
from `tools/art/sparrow_art.gd`, `tools/art/crow_art.gd`, `tools/art/owl_art.gd`, `tools/art/duck_art.gd` and
`tools/art/squirrel_art.gd` (drawn by hand in the same style), the bear — also `tools/make_sprites.gd`, from `tools/art/bear_art.gd`
(the user's reference at x1), the wolf — `tools/art/animals/write_wolf.py` (drawn by hand, four coats), the hens, the
sheep and the cattle — `tools/art/animals/write_hens.py`, `write_sheep.py` and `write_cattle.py` from frames as letters, the goose, the
crane and the swan — `tools/art/animals/write_flocks.py` (on the ground from letters, in the air from bodies worked out in numbers), the wild cat —
`tools/make_cat.py`, the hedgehog — `tools/make_hedgehog.py`).
`creatures.gd` chooses the side by the movement on screen (`TURN_BIAS`), a step — by the path walked (a
flyer's hops — `HOP_STEP`; a flyer with `walks`, the black grouse, steps on the ground through its `hop` frames by the
path walked as a walker does, with no sitting frame between), the frames of rest — now and then (`IDLE_GAP`, `IDLE_HOLD`, the last —
`IDLE_LONG`; with `idle_anim` they play through in order, `IDLE_FRAME` each). After the attack frames come, for a
kind drawn with them (the boar, the fox, the deer; the fox and the deer have no attack frames), `run` frames of a gallop, by the path walked (a round of them is `RUN_ROUND` rounds
of the walk) while it flees, hunts or charges (`RUNS`), `hurt` frames played as a blow lands (`HURT_FRAME` each,
with the flinch) and `death` frames; the last of all are a fish's `leap` frames, out of the water (rising, level, falling: the
salmon of the run). A killed one (its carcass naming it, see Hunting) is a `Body`: `Props.show_drops`
hands the chunk's drops to `show_bodies`, which draws each body instead of its item's model; the carcass comes
before the beast's going (the drops are sent first), so a new body waits for the nearest beast of its kind within
`BODY_REACH` to go (`BODY_WAIT` at most, the beast gone first waits as long for its body in `_fallen`), takes its
sprite, holds its frame till the blow that killed it lands (a blow still in `_blows`; else it waits `BLOW_WAIT`
for the reply naming the blow, which comes after the going: `felled`, from `Controls._did`) and plays its death
(`DEATH_FRAME` each), flashed red as that blow lands as a flinch is (`flash_step`); then it lies on the last frame, turned to the camera by the way it went, till the carcass is
taken. One in a chunk coming in view (`came`) lay there before: dead at once. The sun's shadow is cast by the sprite with its own frame as it is drawn, skewed
by the sun (`sprite.gdshader`: a lying body's shadow lies along it, lit along it the width turns, `side_spread`, shots `sprite-shadow-*`); for a flying one (the frames of a flyer's strokes) the shadow is the frame of the same
stroke from the row «from the front», laid flat at mid-height, with the wings across the path (`flat_shadow`,
`shadow_uv`): the bird from above, not a profile stretched by the sun. The check is the shot `animal-shadows`.
An example of a beast by data and a picture alone: `content/animals/sparrow/README.md`.

A carcass item may name `gnawed`: what its body lies as once beasts ate past half of it (`Wildlife.GNAWED`; the
deer's `carcass` is gnawed into a `small_carcass`).
