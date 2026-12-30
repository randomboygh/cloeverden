# Beasts

Status: ACTIVE. A Russian copy: [wildlife_RU.md](wildlife_RU.md).

**Purpose.** The world's animals. A kind sets only properties; who is food and a threat to whom is derived by
shared rules. Beasts appear around people, roam, graze, rest outside their hours, flee from threats, hunt when
hungry (a pack together takes bigger prey, a chase tires, a kill leaves a body the hunters and scavengers eat; crows peck the ripe beds they see, off those a scarecrow keeps; bears, boars and foxes come to food from afar); how many live
is kept by districts (people's kills leave a district short and frightened, the young come in spring); packs follow a leader, flyers roost in crowns, climbing walkers climb trees, swimmers keep to open
water, a kind with `biomes` appears only on its own land.

**Where to look.** This page is the overview; the files and the detail are split by topic into `wildlife/`: read
only the page the change reaches.

| Topic | Page |
|---|---|
| `wildlife.gd` and its chain of parts. | [wildlife/rules.md](wildlife/rules.md) |
| A beast's day: hunger, water, rest, rain, looking up, limping. | [wildlife/day.md](wildlife/day.md) |
| Food left lying and ripe beds that draw beasts, what keeps them off. | [wildlife/food.md](wildlife/food.md) |
| The pit under a cover and the big snare: who is caught, how long, what it does there. | [wildlife/traps.md](wildlife/traps.md) |
| Homes, the winter sleep, the young in spring and the mother that keeps them. | [wildlife/homes.md](wildlife/homes.md) |
| How a beast strikes, the dash out of its way, the wolf pack in winter. | [wildlife/strikes.md](wildlife/strikes.md) |
| Rules by properties, the client's copy, drawing, voices. | [wildlife/client.md](wildlife/client.md) |
| The kind `creatures` and its fields. | [wildlife/data.md](wildlife/data.md) |
| The yard: how the kept tame animals eat, drink, give, breed and sleep. | [wildlife/yard.md](wildlife/yard.md) |
| How an animal comes to trust people, its name, its nature and its parents. | [wildlife/bonds.md](wildlife/bonds.md) |
| Dogs raised from a wolf's pup: taking the pup, guarding, fighting, the search, the kill, lying wounded. | [wildlife/dogs.md](wildlife/dogs.md) |
| The house cat: won over from the hand, its life at home, the mice at the food, running off. | [wildlife/cats.md](wildlife/cats.md) |
| Gardens: who settles by the flowers and the bushes people plant, and what they are good for. | [wildlife/gardens.md](wildlife/gardens.md) |
| Pigs raised from a boar's piglet: litters, rooting for mushrooms and truffles, lard. | [wildlife/pigs.md](wildlife/pigs.md) |
| Birds that keep their owner company (the raven): what they bring, warn of, how they heal. | [wildlife/companions.md](wildlife/companions.md) |
| Riding: the saddle, the bags, the pace and the strength of a horse and a camel; the donkey's packs and the cart. | [wildlife/riding.md](wildlife/riding.md) |
| The dry lands: the lion, the gazelle, the zebra, the ostrich, the fennec, the monitor, the scorpion, the camel. | [wildlife/dry-lands.md](wildlife/dry-lands.md) |
| The swamps: the moose, the beaver, the turtle, the grass snake, the viper, the heron, the crocodile. | [wildlife/bog.md](wildlife/bog.md) |
| The mountains: the snow leopard, the ibex, the yak, the marmot, the pika, the golden eagle, the ptarmigan. | [wildlife/mountains.md](wildlife/mountains.md) |
| The caves: the bat, the fire salamander, the mole, the crayfish, the blind fish, the spider and its web, the centipede. | [wildlife/caves.md](wildlife/caves.md) |
| Trails: the way a wild beast came by, as far back as the hunter's skill shows it. | [wildlife/trails.md](wildlife/trails.md) |

**Who uses it.** The world session (`session.gd`: creates, `start_wildlife` after the world is ready, the step
`step_wildlife` every frame from Main), `player_link.gd` (events for the client); the copy — `creatures.gd`,
`voices.gd`, tracks, `fire_shadows.gd` (the beasts' shadows by a fire); tests and `tools/shot.gd` write into
`main.session.wildlife`.

**Limits.** A walker does not reach a swimmer and the other way round, a flyer reaches both. The column's
biome is taken from `gen.lay_out`. Only fish dive (see Depth); the beast's side on the client is derived from its
movement, the server does not know it. The voices are brought by a bundle as ready `.wav` (the synthesis — a
table in `tools/make_sounds.gd`).

**Tests.** `tests/unit/beasts/wildlife_test.gd` (`ai_relations`, `wildlife`, `climbers`, `biomes`, `swimmers`,
`fishing`, `birds`, `shore`, `jostle`, `hunting`, `fire`, `taming`, `attacks`), `tests/unit/beasts/wildlife_day_test.gd` (the day), `tests/unit/beasts/wildlife_forage_test.gd` (coming to food), `tests/unit/beasts/wildlife_traps_test.gd` (the pit and the big snare), `tests/unit/beasts/wildlife_homes_test.gd` (homes and young), `tests/unit/beasts/wildlife_strikes_test.gd` (the blows, the spear, the pack), `tests/unit/beasts/wildlife_herds_test.gd` (numbers by districts: kills, catches, fear, spring, hunters leaving, saves), `tests/unit/beasts/wildlife_feed_test.gd` (packs, tiring, bodies, scavengers, rot, crows at the beds and the scarecrow; a pack waits for the ticks of
thinking, not for the order of random numbers), `tests/unit/beasts/yard_test.gd` and `tests/unit/beasts/yard_flock_test.gd` (the yard), `tests/unit/beasts/raven_test.gd` (the raven), `tests/unit/beasts/dog_test.gd` (the dog), `tests/unit/beasts/cat_test.gd` (the cat and the mice), `tests/unit/beasts/garden_test.gd` (the gardens), `tests/unit/beasts/pig_test.gd` (the pigs); the drawn ones: `tests/unit/view/view_creatures_test.gd` (`animal_flinch`,
`boar_states`: the boar's frames and its body, `drawn_states`: the others', the fox's first, `grouse_states`: the grouse's wing beats and steps).

**In more detail.** `plan/design/creatures-ai.md`; `plan/architecture/ai.md` — the idea of the behaviour
engine (the formulas are marked as a draft, in the code it is simpler).
