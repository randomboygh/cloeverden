# The beasts of the caves

Part of [Beasts](../wildlife.md). The bat, the fire salamander, the mole, the crayfish, the blind fish, the cave spider and the centipede
(backlog 2ав.13, decision 375).

**Purpose.** A cave is somebody's home: a flock asleep under the vault, a nose out of the earth, a web across the way, and
something that keeps off while the torch burns. A kind is a bundle `content/animals/<beast>/`, and each `joins` worlds already begun.

| Beast | Where | What is its own | By |
|---|---|---|---|
| Bat | All caves, always behind a mouth | Hangs under the vault by day; at dusk the flock flies out by a way through the air and hunts midges over the land, by dawn it is back (with no way out it hunts in the hall). A light or a noise under it, and it circles over the head of whoever made it, biting nobody. Droppings gather under it: `guano`, a strong fertiliser | `hangs`, `den`, `lays` |
| Fire salamander | The caves near the surface | Peaceful; whoever hits it with a bare hand is poisoned for a while | `touch_ill` |
| Mole | Mushroom caves | Lives in the earth under its heap, looks out near it and is back when somebody comes; its heap may hold worms, now and then a pebble, rarely a crystal | `digs_up`, `lair_inside` |
| Crayfish | Flooded caves | Walks on the bed and on the bank; caught on a rod or by hand, which it may nip | `sinks`, `ashore`, `pinches` |
| Blind fish | Flooded caves | Pale, with no eyes; bites on a rod at any hour | `swims`, `catch` |
| Cave spider | Deep caves | Sits at its web, goes for whoever is caught in it or comes right up, follows nobody far, fears fire | `webs`, `strike: lunge` |
| Centipede | Deep and lava caves | Goes for one with no light in the hands, one bite; keeps off a light. Its venom keeps wounds open for 2 minutes | `lurks`, `bite_ill` |

**The ground under the ground.** `AiRules.CAVERS`: the kinds whose `biomes` are all kinds of cave. While one of them has its step
(`WildlifeCaves._go_under` … `_come_up`) every question about the ground, the water and the people is asked from its own height
(`_hall_y`): `ground` is the nearest floor of a hall within `CAVE_LEVELS`, `water_top` the water of the hall, `people` only those with
natural ground over them (`in_cave`). A rule of `wildlife_*.gd` so works in a hall with no word about it, as long as it asks through
these. The beasts of the land and of the caves are nobody to each other (`_sees`). There is no rain, frost or noon down there.

**How many.** `count` is per a square all of halls; a chunk has the share of its columns (every `CAVE_SAMPLE`-th) that are halls of the
kind's caves (`_caves_of`, `_biome_share`). A mouth (`_opens`) always has a flock of bats behind it, but not two within `FLOCKS_APART`.
In a world of the usual kind halls lie under about a fifth of the land.

**Rules.** `src/shared/game/beasts/wildlife_caves.gd`:
- *The flock* (`_flutters`, `_fly`): asleep it is `perched` in the state `rest` at its `roost`. The way out is looked for once, a few
  places a frame, only with somebody within `WAY_NEAR` (`cave_way.gd`, a search through the air on a grid of 2 cells); the lead keeps it
  (`trail`), the next lead inherits it. With nobody looking they are out, or back, at once.
- *Roused* (`_rouses`, `_swirls`): a light within `ROUSED_LIGHT`, a blow within `ROUSED_NOISE`, a loud step; for `SWIRLS` seconds, then
  they mind nobody for `SWIRL_REST`.
- *The mole* (`_stays_in`, `_digs_in`, the state `peek`): up for `PEEK_TIME` within `PEEK_REACH` of its heap; `_lay_in` rolls a find.
- *The spider* (`_keeps_web`, `_fights`): goes for who is in its web (`Placed.web_at`), gives up `WEB_FOLLOWS` from it. Its spring ends `WEB_SPRING_PAST` beyond its prey, so it is not thrown out of the web.
- *The lurker* (`_strong_enough`, `_fire_near`): a match for anyone with nothing lit, keeps `LIGHT_KEEPS` from a light.

**The web** is a thing of the spider's (`animals:spider_web`, a `lair` with `web`: the share of the pace left in it,
`character_hazards.gd` `web_pace`). «Clear the web away»: a knife in hand cuts it into `web.gives`, a burning light burns it, with
neither it stays (`placed_build.gd` `_clear_web`). Two threads of silk are spun into one of linen's.

**On the screen.** `creatures.gd` shows the frames of the cry over the `peek`; a bat flies by its walk frames; `voices.gd` lets nobody
hear a beast of the caves through the rock (`ROCK_BETWEEN`).

**Pictures.** `tools/art/animals/write_beasts.py`: the parts in `beasts_cave.py`, the movements in `cave_moves.py`, the fish in
`small_fish.py`; the heaps in `tools/art/voxels/voxel_cave_art.gd` and `icon_cave_art.gd`; the web, a see-through picture (`picture`, drawn by
`sprite_soft.gdshader`) like the dewy ones on the bushes, in `tools/art/things/web_sprite.py`. **Voices**: `tools/make_sounds.gd`, out
of near voices in `tools/sound/animal_voices.py`; the centipede's feet are built from nothing ([audio.md](../audio.md)).

**Test.** `tests/unit/beasts/wildlife_caves_test.gd`.
