# Gardens and their guests

- `src/shared/game/beasts/gardens.gd` (`Gardens`, a step of the session): where a garden is, how many of whom live in it, the save;
  `src/shared/game/beasts/wildlife_garden.gd` (a part of the chain of `wildlife.gd`): how a guest lives (`Animal.garden`).
- `content/animals/songbirds/` (the tit, the robin, the goldfinch, the bullfinch, the article "Garden"; the bundle joins begun worlds), the
  `garden_*` fields of `content/animals/butterfly/` and `hedgehog/`; tests `tests/unit/beasts/garden_test.gd`.

Decision 401, line 14 of queue 2аг. Nothing is built for the guests and nobody is caught or fed: they come by themselves to what people planted.

- **A garden** begins at a ripe crop, or a bush planted by hand (`note_planted`), that some kind likes, near a player and `APART` cells from other
  gardens. All that the kinds like within `REACH` cells of its middle counts, wild bushes and trees too; under a roof nothing does. Wild bushes alone are no garden.
- **Who comes.** A kind with `garden_needs` likes its `garden_plants`, `garden_bushes`, `garden_trees`: one comes for each `garden_needs` of them, up to
  `garden_most`, in the kind's `seasons`. All together there are at most `PLAIN` guests and one more for each sort of plant, never more than `MOST`; the
  most numerous kind gives way first. One of a kind settles in `SETTLE_DAYS` on average, far from players too (the days since the last look are counted).
- **Colours.** A kind with `tints` (the butterfly) comes in the tint nearest to the `bloom` of a flower there and keeps to the flowers of that tint.
- **How they live.** A flyer goes from plant to plant and sits on it, on a crop at its `perch`; two do not take one plant. A walker goes about among the bushes in
  its hours and sleeps by one. They come out of sight, and leave when the plants are dug up or the season ends.
- **Nobody hurts them.** No beast hunts a guest or fears it. A blow makes a bird fly off and a hedgehog curl up. They let people nearer (`GUEST_NOTICE`). A
  butterfly can be taken with a net, another settles in its place.
- **Their use.** Flowers cross `1 + garden_crosses` times as likely in a garden where such a guest lives (`crossing`, `actions_farm.gd`); a walker that eats meat
  eats the mice in the garden (`_goes_for_mice`, [cats.md](cats.md)); a kind that `sings` calls `DAWN_SONG` times as often at dawn (`voices.gd`).
- **Told once.** The first guest of each kind in a garden is told of to those near (`[garden_new_guest]`).

A guest is none of the wild ones its land has a share of (`_count_near`, `_thin`). The save (`gardens` of `world.json`) keeps the planted bushes, each garden's middle, its
guests' looks and the kinds already told of; the beasts themselves are brought in again when somebody is near.

A new guest is data: the `garden_*` fields of its species. Its cost: every `LOOK` seconds one chunk is looked through and one garden measured.
