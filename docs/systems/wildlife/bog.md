# The beasts of the swamps

Part of [Beasts](../wildlife.md). The moose, the beaver, the pond turtle, the grass snake, the viper and the heron of the swamp and
the peat bog, the crocodile of the mangrove (backlog 2ав.13, decision 375).

**Purpose.** The swamps have a life of their own, and most of it is at the water's edge: something to watch, something to step back
from, one big prey. All of them live by the rules every beast lives by; a kind is a bundle `content/animals/<beast>/`, and each
`joins` worlds already begun.

| Beast | What is its own | By |
|---|---|---|
| Crocodile | Lies in the water with its eyes and its back out, gives no warning, throws itself at whoever comes in or stands right at the edge; goes after nobody on land | `sinks`, `ambush`, `strike: lunge` ([strikes.md](strikes.md)) |
| Viper | Hisses at whoever comes near, bites one who does not step back, once: a little health, and for two minutes wounds do not close | `warns`, `bite_ill`; the illness's `heals: false` ([bag-vitals.md](../character/bag-vitals.md)) |
| Moose, bull and cow, their calf | Too big for wolves, much meat; lets people be, warns whoever comes right up and strikes; the cow keeps people off her calf; walks through water two cells deep | `breeds`, `wades`, `young`, `mother`, `den` ([homes.md](homes.md)) |
| Beaver | A family's lodge by the water, winters in it; gnaws twigs, touches neither trees nor what people built | `den`, `winters`, `call_beat` |
| Heron | Stands in the shallows, goes up to fish and frogs step by step; flies off from people | `wades`, `fishes` |
| Pond turtle | Basks on the bank; frightened there it draws into its shell, where a blow takes one health at most | `basks`, `freezes: shell` |
| Grass snake | Harmless, swims, eats frogs; one come right up to it finds it playing dead | `basks`, `freezes: dead` |

The turtle, the snakes and the heron are away in winter (`winter: false`).

**Rules.** `src/shared/game/beasts/wildlife_shore.gd`: freezing (the state `freeze`, for `SHELL_STAYS` or `DEAD_LIES` seconds; no beast hunts a
frozen one; in the water both swim off instead) and the fishing bird (it goes only for prey nearer than `FISHES_FROM`, on the bank or in water no
deeper than its `wades`, at `FISHING_PACE`; its prey does not see it while it is on foot). The floor under a wader and one that lies low, and the
water round a point (`shallows`, `by_water`): `wildlife_base.gd`. Those that `basks` or `wades` get over a bank a cell higher than any
other step (`_bank_step`, `wildlife_move.gd`). A swimmer's home is laid only by the water (`HOME_SHORE`, `wildlife_homes.gd`).

**On the screen.** `creatures.gd`: one playing dead holds the last frame of its death, one in its shell the lying one; a cry with
`call_beat` goes round and round (the beaver at its twig). `voices.gd`: one with cry frames is silent while it swims.

**Pictures.** `tools/art/animals/write_beasts.py`: the parts in `beasts_bog.py`, the movements in `bog_moves.py`; the lodge, the bed and
the body in `tools/art/voxels/voxel_bog_art.gd` and `icon_bog_art.gd`. **Voices**: `tools/make_sounds.gd` out of
`tools/sound/animal_voices.py` ([audio.md](../audio.md)).

**Test.** `tests/unit/beasts/wildlife_bog_test.gd`.
