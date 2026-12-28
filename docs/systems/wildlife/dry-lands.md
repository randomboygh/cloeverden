# The beasts of the dry lands

Part of [Beasts](../wildlife.md). The fennec, the monitor, the scorpion and the camel of the deserts, the gazelle, the zebra, the ostrich
and the lion of the savanna (backlog 2ав.13, decision 375).

**Purpose.** The deserts and the savanna have a life of their own: herds to watch and to hunt, a pride to keep away from, a camel to tame
for the long dry ways. All of them live by the rules every beast lives by; a kind is a bundle `content/animals/<beast>/`, and
each `joins` worlds already begun.

| Beast | What is its own | By |
|---|---|---|
| Lion, lioness | A pride of 2 to 4, about at dusk and at night. Growls at whoever comes near, goes for one who stays; hungry, for whoever it sees | `strike: leap`, `active: night`, two `breeds`; whom it eats is worked out from masses (`AiRules.is_food`, `is_pack_food`) |
| Gazelle | Herds of 5 to 8, the fastest of the grazers | `speed`, `stamina` |
| Zebra | Lets people come up and only turns on who hit it, with a kick | `patient`, `warns`, `strike` |
| Ostrich, cock and hen | Lays in a nest, keeps people off it; its body gives feathers and meat, an egg feeds four | `den`, `lays`, `lays_days`, `clutch`, `guards_den` ([homes.md](homes.md)) |
| Fennec | Sleeps the day in a burrow | `den`, `active: night` |
| Monitor | Basks, eats what lies killed, hisses | `diet`, `active: day` ([food.md](food.md)) |
| Scorpion | Stings who stays right by it, once: a little health and a slow step for a minute | `bite_ill` ([strikes.md](strikes.md)) |
| Camel, its calf | Tamed as a horse; a full drink lasts it five days; ridden, it runs three times as long | `dry_days` ([yard.md](yard.md)), `rides` ([riding.md](riding.md)) |

**Pictures.** `tools/art/animals/write_beasts.py`: the parts in `beasts_dry.py`, the movements in `dry_moves.py`, the camel's gear, its
frames under a rider and its calf in `dry_camel.py`; the burrow, the nest, the egg and the body in `tools/art/voxels/voxel_dry_art.gd` and
`icon_dry_art.gd`. **Voices**: `tools/make_sounds.gd` out of `tools/sound/animal_voices.py` ([audio.md](../audio.md)).

**Test.** `tests/unit/beasts/wildlife_dry_test.gd`, the camel in `riding_test.gd` and `yard_flock_test.gd`.
