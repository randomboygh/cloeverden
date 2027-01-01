# Trails: what a hunter reads

Part of [Beasts](../wildlife.md). The way a wild beast came by, shown to a hunter the farther back the higher their skill.

**Purpose.** Everybody sees the small prints a beast leaves as it steps, for a minute or so. One with the Hunting skill
also reads its trail: the prints of its own shape and the grass lying over along the way it came by, plainest by the beast
and paler the farther back, so one who comes upon a trail knows whose it is and which way to follow it. How far back it
shows grows with the skill: `trail_first` (30) cells at level `trail_from` (1), evenly up to `trail_reach` (150) at the
last one (`SkillSet.trail_cells`, `core/data/skills.yaml`); the skill's lines and its card tell the length. Only the wild
ones leave a trail, and only the species with a `track` ([data.md](data.md)); none of what flies or swims.

**Files.** `src/shared/game/beasts/beast_way.gd` (one way: its points, its loops, a past made up), `beast_ways.gd` (the ways of
the session's beasts, `Session.ways`), `src/server/player_link.gd` (`_trail_events`, the event `trail`),
`src/client/net/remote_wildlife.gd` (`take_trail`, `Animal.way`), `src/client/world/trails.gd` (the drawing, a child of
`Tracks`), `trample.gd` (`lay`, `lift`: the grass), `src/client/ui/bench/bench_trails.gd` (the benchmark's case).

## The way

- **A way** (`BeastWay`) is a point every `STRIDE` 0.8 units along where the beast set its feet (`Wildlife.stepped`), at
  most `MOST` 100 of them: 160 cells. Each point has a number of its own, one more than the one before it, so a change is
  told by the number it begins from. Where the beast comes back within `LOOP` of its own way the loop between is cut out:
  a beast grazing on one spot does not tread a tangle, and a trail always leads to the beast.
- **A way is kept only for those somebody reads**: `BeastWays.of` starts it when the first hunter near is to be told of
  the beast. A beast comes into the world some 80 cells from the player, so by itself its trail would begin nowhere: its
  past is made up at once (`BeastWay.Past`), `MADE` 8 points a tick over ground it could walk (`Wildlife._floor`, no step
  over `MAX_STEP`), winding in two waves, from about the side the people are on, so that the trail passes them by. The
  mates of a flock came beside its first one (`Past.with`). The chance is the ways' own (`Dice.fresh`, taken at the first
  one made up), so the beasts live the same whether anyone reads trails or not.
- The way of a beast that limps is shown to everybody from where it was lamed on ([day.md](day.md)).
- Nothing of it is saved: after a load the ways are made up anew.

## What the client is told

`PlayerLink` holds for each player how many points of a way their skill shows (`_trail_points`) and which beasts' ways
changed since they were told and from which point on (`_trails`); every `TRAILS_EVERY` 0.25 s it sends those of beasts in
the player's zone: `trail` [id, the number of the first point told, the points]. One without the skill
is told nothing, so no client can show more than its player's skill does. A level gained tells them all anew.

## The drawing

`Trails` lays the ways into the two maps that are there already, so a trail costs no draw call and no texture of its own:

- **The prints** go into the footprints' map (`Tracks`, `print_map`) with b `Tracks.KEPT` and up: such a texel keeps no
  clock, its g is how plain it is (`print_tint` in `ground.gdshaderinc`). A print has the shape of its `track`
  (`Trails.SHAPES`, letters a texel, for eight ways: a deer's cloven hoof, a paw, a hare's four feet), left and right of the
  way in turn.
- **A print is a shallow hollow**, like a person's print in snow but on any ground, and not much darker than the ground:
  its floor (`FLOOR`), the far wall, darker, as the sun goes by the south (`WALL`), a lit lip south of it (`LIP`) and, in
  snow alone, the soft line round the rest that a person's print has too (`LINE`); b is `KEPT` and the number of the part.
  On ice it is a flat scuff. A rim lies over nobody's print; the lip lights the ground alone, never a tuft standing on it.
- **The grass** lies over along the way in the trodden grass's map (`Trample.lay`, alpha `Trample.LANE`, under a half): bent
  the way the beast went and a little darker (`LANE_BENT` in `trample.gdshaderinc`, `LANE_SHADE` in `grass.gdshader`), as
  long as the trail shows. In tall grass this is what one sees of a trail.
- **Others' feet leave a trail as it is** (`Tracks._stays`, `Trample._in_lane`), and a beast whose trail shows leaves no
  ordinary print besides. What is no part of a trail any more, a loop cut out or a beast killed, tamed or gone far off, turns into
  ordinary prints that fade as those do, and the grass there stands up (`Tracks.let_go`, `Trample.lift`).
- **Work by portions:** a trail is looked over only when something changed for it (a point told, the player `WALKED`
  2 units on, snow come or gone, a level), and at most `WORK` 10 prints are laid or shaded a frame, those within the screen
  and `AHEAD` 5 units more. A dozen beasts walking round a walking player cost some 0.08 ms a frame on a PC. A trail told
  for the first time comes up over `RISE` 1 s.

**A new species** gets a trail by one field, `track`; a new shape of prints is an entry of `Trails.SHAPES` and a value of the
field in `creatures_schema.gd` (`trails_test` holds the two together).

**Tests.** `tests/unit/world/trails_test.gd` (ways, loops, the past, flocks, the drawing, walking over it, a beast gone, the
benchmark's case), `skills_test.gd` (`_test_trail_reach`), `net_requests_test.gd` (`_test_requests_trail`), `far_world_test.gd`
(`_test_trails`: over a socket), `shader_pairs_test.gd` (the numbers held in the shaders too).
