# The animals: their drawings as data

The animals as Python data modules (parts written as rows of letters, moved from frame to frame) and the writers that lay
them into the sheets the game reads. The modules are the source: a part or a movement is changed in its module and the writer
is run again. All the animals keep one style: small, one dark outline around the whole beast, far legs darker, few tones.
How the drawings were chosen, the user's rules and the review tools are in the library: `cloeverden-builds/animals/`.

Run from this folder (`python3 -I -B`: the writers find their modules beside them):

| Animal | Writes | Command | Data |
|---|---|---|---|
| wolf; horse, foal, the saddle, the bags and the harness; donkey, its foal, the packs and the harness; cow, bull, calf; sheep, ram, lamb; goat, billy goat (`buck`), kid; sow, hog, piglet (`pigling`, `small_pigs.py`); hen, rooster, chick; ostrich_chick; goose, crane, swan, on the ground and in the air with their shadows; duck (the drake, then the brown duck, `duck_hen`), duckling, black grouse, owl, crow, raven (and `raven_catch`, the thing in its beak), sparrow; the fish, the salmon of the run; butterfly | the sheets themselves, `content/animals/<bundle>/sprites/creatures/` | `python3 -I -B write_small.py [wolf horse ...]` | `inks.py` (the palettes, a coat or a breed each), `small_parts.py` and `small_goats.py` (the parts of each as letters, in three views), `small_moves.py` (the walk, the run, the idle, the attack, the cry, asleep, the blow, the death; the columns of each sheet), `small_rider.py` (what the horse wears, its columns under a rider), `small_donkey.py` (the donkey, its foal, what it wears), `small_birds.py` (the birds of the land), `small_fish.py` (the fish and the butterfly), `flight_birds.py` (bodies and wings in the air by the phase of a beat, in numbers) as `flight_view.py` sees them (numpy), `small_kit.py` (how the parts are laid and outlined) |
| the splashes of the fish on the water | `assets/fish_splashes.png` itself | `python3 -I -B splashes.py` | in it: drops thrown up, rings running out and waves drifting apart, each worked out picture by picture, no outline |
| the float of a fishing line | `assets/fishing_float.png` itself | `python3 -I -B fishing_float.py` | in it: the four floats as letters, each leaned, lowered and cut at the water's line cell by cell; the numbers of the sheet are in `src/client/view/models/fishing_float.gd` too |
| bear, deer, boar, fox, hare, squirrel, wildcat, hedgehog, frog; the dry lands' fennec, gazelle, camel (its calf, its gear), zebra, lion, ostrich, monitor, scorpion | the sheets themselves, `content/animals/<beast>/sprites/creatures/` | `python3 -I -B write_beasts.py [bear fox ...]` | `beasts.py` (each beast's palette and its parts as letters, in three views), `beast_moves.py` (the walk, the run, the idle, asleep, the attack, the limp, the blow and the death: one set of movements for those on four legs, one for those that hop), `beast_joints.py` (the bear reared up in its attack: a skeleton turned in its joints, a pose as the angles of each piece), `beast_kit.py` (how the parts are laid and outlined); of the dry lands `beasts_dry.py` (the parts), `dry_moves.py` (the attacks, the monitor, the scorpion, the ostrich), `dry_camel.py` (the camel's saddle and bags, its columns under a rider, its calf); `four_legged(…, hips=True)` swings the legs from the hip and the shoulder: take it for a new beast; of the swamps' beasts (moose, moose_calf, beaver, crocodile, turtle, grass_snake, viper, heron) `beasts_bog.py` (the parts), `bog_moves.py` (the attacks, the snakes, the heron, the gnawing); of the mountains' (snow_leopard, ibex, yak and yak_tack, yak_calf, marmot, pika, eagle, ptarmigan) `beasts_high.py` (the parts), `high_moves.py` (the attacks, the horns, the whistle, the birds, the packs); of the caves' (salamander, mole, crayfish, cave_spider, centipede, bat) `beasts_cave.py` (the parts), `cave_moves.py` (the attacks, the spider's legs, the centipede, the bat, the mole out of its heap); the young of the wild ones (leveret, fox_cub, fennec_cub, beaver_kit, marmot_pup, lion_cub, leopard_cub, gazelle_fawn, zebra_foal, ibex_kid) `beasts_litters.py` (parts, movements and whose bundle) |

How they move is shared: `gaits.py` gives where a foot, a back, a head and a tail are at a phase of the walk, of the gallop and of a
leap, and how many frames each has (`WALK` 12, `RUN` 10, `SHORT` 8). A new animal takes its movements from there (`small_moves.py`,
`beast_moves.py`), so it goes as smoothly as the others.

A sheet's columns and rows are what `creatures.yaml` of its bundle says (`frames`, `walk`, `breeds` and so on,
`docs/systems/wildlife/data.md`): a frame added here is added there. The horse's `seat_*` are measured from its back here.

An in-between of a head going down, a fall or a beast getting up is not drawn anew: `beast_kit.py` turns the parts drawn already
(`turned`, `raised` round the nape), cuts them at the ground (`clipped`), draws a neck in (`drawn_in`) or lowers a body (`squashed`).
A death is seven frames (`DEATH`), a bird's six, a wing beat twelve; a blow stays sharp on purpose.
