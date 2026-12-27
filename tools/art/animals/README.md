# The animals drawn from references and by hand: the drawings as data

The frames of the redrawn animals, kept as Python data modules (rows of letters per state, direction and frame), and
the writers that turn them into the art tables the game's creature sheets are made from (`tools/art/<animal>_art.gd`,
then `tools/make_sprites.gd -- <sprite>.png`). The data modules are the source: a frame is changed in its module, the
writer is run, then the sheet is made again. How an animal is drawn from a reference, the user's rules and the
review tools (cutting a reference, palettes, review GIFs) are in the library: `cloeverden-builds/animals/anim/HANDOFF.md`
and its `src/`.

Run from this folder (`python3 -I -B`: the writers find their modules beside them):

| Animal | Writes | Command | Data |
|---|---|---|---|
| boar | `tools/art/boar_art.gd` | `python3 -I -B write_art07.py ../boar_art.gd` | `boar_07.py` (×0.7 of `boar_frames.py`, which picks frames of `boar_a.py`…`boar_n.py`) |
| fox | `tools/art/fox_art.gd` | `python3 -I -B write_fox_art.py ../fox_art.gd` | `fox_a.py` |
| deer | `tools/art/deer_art.gd` | `python3 -I -B write_deer_art.py ../deer_art.gd` | `deer_a.py` |
| hare | `tools/art/rabbit_art.gd` | `python3 -I -B write_hare_art.py ../rabbit_art.gd` | `hare_b.py` |
| black grouse | `tools/art/grouse_art.gd` | `python3 -I -B write_grouse_art.py ../grouse_art.gd` | `grouse_a.py` |
| bear | `tools/art/bear_art.gd` | `python3 -I -B write_bear_art.py ../bear_art.gd` | `bear_x1.py` |
| salmon on their run (three kinds, the male and the female with roe of each) | `content/animals/fish/sprites/creatures/{spawning,roe}_{sockeye,atlantic,pink}.png` themselves | `python3 -I -B salmon_run.py` | in it: a fish from the side and from above, bent for its tail and its leap |
| the splashes of the fish on the water | `assets/fish_splashes.png` itself | `python3 -I -B splashes.py` | in it: drops thrown up, rings running out and waves drifting apart, each worked out picture by picture, no outline |
| the float of a fishing line | `assets/fishing_float.png` itself | `python3 -I -B fishing_float.py` | in it: the four floats as letters, each leaned, lowered and cut at the water's line cell by cell; the numbers of the sheet are in `src/client/view/fishing_float.gd` too |
| hen, rooster, chick | the sheets themselves, `content/animals/chicken/sprites/creatures/` | `python3 -I -B write_hens.py` | `hen.py`, `rooster.py`, `chick.py`, `breeds.py` (the inks of the five breeds) |
| sheep, ram, lamb | the sheets themselves, `content/animals/sheep/sprites/creatures/` | `python3 -I -B write_sheep.py` | `sheep.py` (the ewe and the ram in the three looks of their wool), `lamb.py`, `sheep_colours.py` (the inks of the five breeds, darker than they look: the game's sun) |
| cow, bull, calf | the sheets themselves, `content/animals/cow/sprites/creatures/` | `python3 -I -B write_cattle.py` | `cattle.py` (how the parts are laid, shaded and outlined, the inks of the five coats), `cattle_side.py`, `cattle_front.py`, `cattle_back.py` (the cow with her udder full and milked, and the bull), `cattle_spots.py` (the patches of each coat), `calf.py` |
| horse, foal, the horse's saddle and bags | the sheets themselves, `content/animals/horse/sprites/creatures/` | `python3 -I -B write_horse.py` | `horse.py` (how the parts are laid, shaded and outlined, the inks of the six coats, the saddle and the bags), `horse_side.py`, `horse_front.py`, `horse_back.py` (with the columns under a rider), `foal.py` |
| goose, crane, swan of the flocks | the sheets themselves, `content/animals/flocks/sprites/creatures/`: `<bird>.png` on the ground, `<bird>_flight.png` in the air with its shadow from above | `python3 -I -B write_flocks.py` | on the ground `goose.py`, `crane.py`, `swan.py` (letters, laid by `flock_kit.py`); in the air `flight_birds.py` (the bodies and the wings by the phase of a beat, in numbers) as `flight_view.py` sees them (numpy) |
| wolf | the sheet itself, `content/animals/wolf/sprites/creatures/wolf.png` | `python3 -I -B write_wolf.py` | `wolf_side.py`, `wolf_front.py`, `wolf_back.py` (drawn by hand, no reference, in parts moved a pixel or two from frame to frame), `wolf.py` (how the parts are laid, shaded and outlined; the inks of the four coats) |
| sparrow, crow, owl, duck, squirrel | `tools/art/<animal>_art.gd` | `python3 -I -B write_wild_art.py <sp, cr, ow, dk, sq> ../<animal>_art.gd` | `sp.py`, `cr.py`, `ow.py`, `dk.py`, `sq.py` (drawn by hand, no reference; `bird.py`, `eng.py` their parts) |

Each writes its table again byte for byte from the modules as they are here (checked when they were moved here from
the library, 2026-11-27). `proto.py` reads a module's letters (the boar's chain uses it). The cat, the frog,
the fish and the hedgehog of the older style are drawn by `tools/make_cat.py`, `make_frog.py`,
`make_fish.py` and `make_hedgehog.py`; the other animals by `tools/make_creatures.py`.
