# The beasts of the mountains

Part of [Beasts](../wildlife.md). The snow leopard, the ibex, the yak, the marmot, the pika, the golden eagle and the ptarmigan of
the rocks, the alpine meadow and the plateau (backlog 2ав.13, decision 375).

**Purpose.** The heights are worth the climb for what lives there: a whistle over the slope, horns clashing in autumn, a shadow
circling over the grass, and one big beast to bring home. All of them live by the rules every beast lives by; a kind is a bundle
`content/animals/<beast>/`, and each `joins` worlds already begun.

| Beast | What is its own | By |
|---|---|---|
| Snow leopard | Walks off from people; hunts goats, ibexes and marmots at dusk and at night; hungry, it goes for a person who is alone, and it warns whoever comes right up to it | `aloof`, `active: night`, `strike: leap` ([strikes.md](strikes.md)) |
| Ibex, he-goat and nanny | Goes up ledges three cells high, which a goat does not, and strolls where it is highest; the he-goats clash horns in autumn and neither is hurt; not tamed | `step_cells: 3`, `spars`, `clash`, `breeds` |
| Yak and its calf | Lets people be, butts whoever hit it; a mother keeps people off her calf. Tamed from the hand, kept as a cow is; bears packs with no saddle and gives wool | `patient`, `strike: rush`, `packs`, `tack`, `wool`, `young` ([yard.md](yard.md), [riding.md](riding.md)) |
| Marmot | A family round one burrow: the first to see somebody stands up and whistles, all hide; sleeps the winter | `sentry`, `den`, `winters` |
| Pika | Carries grass to its haystack by the mouthful; some of the hay may be taken | `hoards`, `lays`, `clutch` |
| Golden eagle | Circles over its land, comes down on hares, marmots, pikas, ptarmigans; leaves people and yards alone, but strikes whoever comes up to its nest while feathers lie in it | `soars`, `guards_den`, `strike: lunge` |
| Ptarmigan | Mottled in summer, white in winter | `winter_breed` |

**Rules.** `src/shared/game/beasts/wildlife_heights.gd`:
- *Keeping aside* (`_keeps_aside`): within `ASIDE` of its sight it walks off from the nearest person. A person with another within
  `ALONE` of them is never gone for (`_strong_enough`).
- *Circling* (`_soars`, `_fly`): now and then for `SOARS` seconds, round a ring of `SOAR_RING`, `SOAR_HIGH` over what is under it.
- *A nest kept by a flyer* (`_kept_home`, `_fights`): from as far as `NEST_SEES` it flies to one who is within `NEST_NEARS` of the
  nest, lands by them, warns and strikes as any other. It flies home to sleep (`_goes_home`).
- *The whistle* (`_takes_cover`, the state `whistle`): one of the family whistles for `WHISTLES`, unless the threat is nearer than
  `NO_TIME`; then they run home (`_to_ground`) and stay in for `HIDES`, longer while somebody stands within `HIDES_FROM`.
- *The haystack* (`_gathers`, the state `carry`): a mouthful picked within `GATHER_REACH` of the home, up to the `clutch`, never in winter.
- *A bout* (`_spars`, the state `spar`): two males of the breed `spars` within `SPAR_NEAR` stand up to each other, west and east,
  for `SPAR_TIME`, then rest for `SPAR_RESTS`.

**On the screen.** `creatures.gd`: the blows of a bout go by the clock (`SPAR_ROUND`), so both meet at one moment, and `voices.gd`
plays the clash once a round; a sentry that is wary shows the first frame of its cry; one that carries shows its `fetching` frames;
`winter_breed` is the look all winter (`_wear_season`). A home whose family lays things is drawn by how full it is, anew when its turn comes (`Props._on_held`, `_follow_renewed`: the bats' heap took 7 to 15 ms of the frame it was told of in) (`Props._held_look`,
`AiRules.most_laid`), under snow by the `_snow` models.

**Pictures.** `tools/art/animals/write_beasts.py`: the parts in `beasts_high.py`, the movements in `high_moves.py`; the burrow, the lay,
the haystack and the nest in `tools/art/voxels/voxel_high_art.gd` and `icon_high_art.gd`. **Voices**: `tools/make_sounds.gd`, out of the calls
of near beasts in `tools/sound/animal_voices.py`; the whistle and the horns are built from nothing ([audio.md](../audio.md)).

**Test.** `tests/unit/beasts/wildlife_mountains_test.gd`.
