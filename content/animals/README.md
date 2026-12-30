# The "Animals" mod

A Russian copy: [README_RU.md](README_RU.md).

Rabbit, squirrel, wildcat, deer, wolf, sparrow, fox, boar, bear, hedgehog, crow, owl, duck, black grouse,
butterfly, perch and frog, the insects caught with a net and the cases they are pinned in (the "Insects" bundle), fish for the fishing rod (the "Fish" bundle: roach, pike, salmon, cod, parrotfish, catfish) and
the spoils of carcasses (the "Game" bundle: meat, hides, bones and butchering recipes). Each beast is its own bundle: a folder with everything it needs (the kind's entry,
the picture, the voices), which can be switched off on the "New world" screen separately from the others ("Mods" →
"Animals"). The behaviour is not described by a single line: the cat (4 kg, meat) hunts the rabbit, squirrel and
sparrow and fears the wolf, the wolf (40 kg) looks for prey at night, the deer and rabbit graze and run from people,
the crow (flies, omnivorous) catches sparrows and frogs, and the sparrows scatter from it, the perch in the water is
out of the cat's reach, but not the owl's — all this is rules of `src/shared/game/beasts/wildlife.gd` and
`src/shared/content/ai_rules.gd` by the mass, diet, sight, speed, `human_wariness` and
environment (`flies`, `swims`) of each kind. From a burning campfire and a torch in the hand the beasts keep away
(`fire_wariness`, 0 for fish).

## What is in the folder

```
content/animals/
  mod.yaml                        id: animals, title, version, api
  README.md                       this file
  rabbit/                         the "Rabbit" bundle; likewise squirrel/, cat/, deer/, wolf/
    bundle.yaml                   title: "[animals.rabbit.bundle]"
    lang/en.yaml, ru.yaml ...     the texts of the bundle's keys in each language
    data/creatures.yaml           the kind animals:rabbit and its properties
    data/sounds.yaml              its voices: sound entries
    sprites/creatures/rabbit.png  the picture: three rows (side, front, back) of frames (see `frames` below)
    sounds/rabbit_1.wav ...       the voice files
  sparrow/                        the "Sparrow" bundle with a README on how to make a creature (the former "Birds" mod)
  fox/, boar/, bear/, hedgehog/   likewise; the boar and the fox are drawn by tools/art/make_sprites.gd from the user's references
                                  the bear leaves a body of its own (`bear_carcass`), its hide goes into the bear cloak of "Tools"
  crow/, owl/, duck/, butterfly/  flyers (flies); how many frames of sitting, flapping, rest, hops (steps with `walks`) and death each has
                                  is in its data/creatures.yaml; the duck also swims
  grouse/                         the black grouse, a flyer drawn by tools/art/make_sprites.gd from the user's reference: it walks on the ground (`walks`: its four `hop` frames are steps), flies off low, roosts in crowns
  lion/, gazelle/, zebra/, ostrich/, fennec/, monitor/, scorpion/, camel/   the beasts of the dry lands (docs/systems/wildlife/dry-lands.md);
                                  the ostrich's nest and egg, the scorpion's sting that slows, the camel ridden and laden
  dens/                           the "Dens" bundle: the homes the world lays for its beasts (`lair`; a species' `den` names its own)
  insects/                        the "Insects" bundle: a cord net, the insects caught with it, a frame and a case they are pinned in
  manure/                         the "Manure" bundle: what kept animals leave by night, put on a bed or into the compost bin
  perch/, frog/                   swimmers (swims): live in open water; the frames are tail or paw strokes
  game/                           the "Game" bundle: small carcass, carcass, raw, roast and dried meat, hide, bone, fat, tooth, butchering, roasting and drying
  wool/                           the "Wool" bundle: the tame rabbit's down, the sheep's wool and the billy goat's down, yarn spun of any by hand or, more of it,
                                  on the spinning wheel of "Tools", cloth at the loom, a poncho; a sweater, a hat, a scarf and a down shawl (the two
                                  warm things for the neck) and felt boots (separate, so that the beasts do not depend on the stations of "Tools")
  fish/                           the "Fish" bundle: roach, pike, salmon, cod, parrotfish, catfish — swim in the water of their biomes
                                  and are caught with the fishing rod of "Tools" (the catch field: which item the fish is in the bag), roast fish
                                  (at a campfire); the perch of the perch bundle is caught too (its item is here); the salmon run: once a year
                                  sockeye (the mountains), Atlantic (the taiga, the pines) and pink salmon (the tundra, the peat bogs, the birch groves), males in
                                  their spawning dress and females full of roe, go up the northern rivers (`data/phenomena.yaml`,
                                  docs/systems/phenomena.md), caught with a rod, a fish trap and a fish spear of "Tools", their red roe cut out with a knife
  yard/                           the "Yard" bundle: the feeder (`feeder`, a store the kept animals eat out of), the haystack (a big feeder
                                  for the winter) and the waterer (`rain_water`, `waterer`: it fills with rain or from a vessel);
                                  docs/systems/wildlife/yard.md
  chicken/                        the "Hens" bundle: the hen, the rooster and the chick of five breeds (`breeds`), wild ones in the jungle and
                                  now and then on a meadow (`strays_to`); the egg and what is cooked of it, the nest and the two coops;
                                  `joins: true`: it comes into the worlds already begun too
  sheep/                          the "Sheep" bundle: the ewe, the ram and the lamb of five breeds, wild flocks on alpine meadows and plateaus,
                                  now and then on a meadow; sheared with a knife or with the shears of "Tools" (`wool_most`), the picture has
                                  three looks of the fleece (`wool_looks`); lambs are born alive (`bears_days`); `joins: true`
  goat/                           the "Goats" bundle: the goat, the billy goat and the kid of five breeds, wild flocks in the rocks and on alpine meadows,
                                  now and then on a plateau, up and down ledges of two cells (`step_cells`); she is milked (`milk`), half a cow's,
                                  he gives down (`wool`); the billy goat butts only when hit (`patient`); `joins: true`
  raven/                          the "Raven" bundle: a rare bird in pairs, won over with meat, fish or grain; tame it keeps near its owner,
                                  brings trifles (`brings`), warns of beasts (`watches`) and heals instead of dying (`heals_days`); `joins: true`
  dog/                            the "Dogs" bundle: a wolf's pup taken from its lair (`raised` of the wolf's pup) grows up into a dog of one of
                                  three looks in its coat; it guards (`guards`, `dares`), barks at beasts (`watches`), leads along a trail
                                  (`searches`), brings the kill (`fetches`) and heals instead of dying (`heals_days`); `joins: true`
  house_cat/                      the "House cat" bundle: a wild cat won over (`tames_to` of the wild cat) is a house cat of one of six coats; it lives
                                  at home by itself (`homely`), hunts the mice that come to the food (`mouses`, `nibbles`), brings them, purrs (`purrs`)
                                  and runs off for a day instead of dying (`heals_days`); `joins: true`
  whale/                          the "Whales" bundle: what a sperm whale leaves (`left_by_whale`) and what is made of it, an incense (`scents`) and
                                  a perfume (`masks`), the article and the voices; the whales themselves: docs/systems/whales.md; `joins: true`
  songbirds/                      the "Garden birds" bundle: the tit, the robin, the goldfinch and the bullfinch settle in gardens people plant
                                  (`garden_needs`, as do the butterfly and the hedgehog) and live nowhere else, sing at dawn (`sings`); the article
                                  "Garden"; `joins: true`
  pig/                            the "Pigs" bundle: a boar's young one (`raised` of the "Boar" bundle) grows into a sow or a hog; two to four
                                  piglets at once (`bears`) of any coat (`mixes`), rooting (`roots`, `roots_days`, `root`), the truffle and the
                                  roast with it, the pig's carcass, lard fresh, salted and smoked; `joins: true`
  cow/                            the "Cows" bundle: the cow, the bull and the calf of five breeds, wild herds of the brown one in the forest-steppe,
                                  now and then in the steppe; milked once a day with the bucket of "Tools" in the hand (`milk`, `milk_most`), the
                                  picture shows the udder full or not; the wild bull butts only when hit (`patient`); `joins: true`
  horse/                          the "Horses" bundle: the horse and the foal of six coats, wild herds of the wild one in the steppe, now and then in the
                                  forest-steppe; ridden under a saddle (`rides`, docs/systems/wildlife/riding.md), the saddle and the saddlebags;
                                  `joins: true`
  donkey/                         the "Donkeys" bundle: the donkey and its foal of four coats, small wild herds in the savanna, the rocky desert and
                                  the red rocks; not ridden, it bears packs without a saddle (`packs`) and draws a cart as the horse does (`draws`);
                                  the packs and the cart; `joins: true`
  milk/                           the "Milk and cheese" bundle: milk that turns sour, the churn and the cheese press (made at the workbench),
                                  butter, cottage cheese, cheese ripening in the press (`ferments_in`) into an aged one that never spoils,
                                  milk porridge, pancakes, syrniki, a cheese flatbread and cocoa with milk
  flocks/                         the "Migrating birds" bundle: the goose, the crane and the swan, which live nowhere here (`count: 0`) and pass overhead
                                  in wedges in spring and autumn (`data/phenomena.yaml`, docs/systems/phenomena.md), a part of them down to rest; two
                                  pictures each, on the ground and in the air (`aloft`); goose down, the bird call that calls a flock down,
                                  the down jacket, goose with apples for four; `joins: true`
  roe/                            the "Red roe" bundle: the roe of the run's salmon salted (cooking level 1; it keeps forty days), spread on a
                                  flatbread of "Plants" and made into bait for the rod of "Tools"
  salting/                        the "Salting" bundle: salted meat and salted fish, rubbed with the salt of "Resources" by hand (cooking
                                  level 1); they keep two months and forty days instead of a couple of days
  stew/                           the "Meat stew and fish soup" bundle: raw meat with a turnip (or an onion) and a carrot, or two fish with a carrot,
                                  boiled with a full waterskin in a pot of "Tools" on the campfire (cooking level 2); a bowl fills more than
                                  the meat or fish roasted and warms like a tea (`warms`); the vegetable and mushroom stews are in "Plants"
  shellfish/                      the "Shellfish and pearls" bundle: a sea clam by the sea and a pearl mussel by lakes and rivers live
                                  in the wet sand a few cells off the water, where a cell breathes bubbles on a day (`burrows`,
                                  `burrows_by`; src/shared/game/nature/shellfish.gd): dug with a shovel it gives 2–3 of its shellfish with the sand;
                                  baked on a campfire, a chowder in a pot (cooking level 2), bait for the rod from a mussel; now and
                                  then a mussel holds a pearl (`also`): a pearl necklace (crafting 3), a pearl ring at the anvil (8)
  smoking/                        the "Smoking" bundle: a smokehouse (a board hut on a stone firebox, made at the workbench, cooking level 3)
                                  burns any fuel like a kiln; while it burns two pieces of raw meat or two fish of a kind are smoked in it
                                  (the same level opens it); smoked meat and fish never spoil and feed more than jerky; smoke out of its ridge (`smoke`)
```

## How it works

- Taming: a rabbit is fed from the hand with a carrot or a turnip (`tame_food`; it does not run
  from the one holding food), after `tame_feeds` feedings it is tame and follows its owner; with the action button and an empty hand
  it is left in place or called again, with a knife once every `wool_days` days its down is sheared (`wool`). Two
  tame ones, left side by side and fed within a day, bring a young rabbit once every `breed_days` days, while there are
  fewer than `herd` of them. Tame ones are saved with the world.
- Keeping: a tame one of a kind that `eats` lives off a feeder and water within a few steps of where it was told to stay,
  and gives by itself for good keeping: an egg into a nest (`lays`), a feather (`sheds`), young out of a clutch
  (`clutch`, `mate`, `young`, `grows_to`), young born alive (`bears_days`), wool (`wool_most`); one with `roost: coop` wants a coop or a
  roof for the night, one with `roost: fold` walks under a roof near by itself, or a beast that `raids` may come. All of it is data:
  docs/systems/wildlife/yard.md.

- Hunting: `health: 26` — how many strikes of power 1 a beast withstands (a sword, a knife and other tools strike with their
  `power`, the Hunting skill adds up to half to it, hands strike with power 1; small game 2–5, big beasts 22–50, so that
  weapons from stone to steel differ: `docs/balance/GAME_BALANCE_DESIGN.md`); without `health` a beast cannot be
  struck (the butterfly, the sparrow). A wounded beast runs from the place
  of the strike, a killed one leaves on the ground what is named in `carcass`: `small_carcass` (a small carcass, butchered by hand)
  or `carcass` (a carcass, a knife is needed in the bag). The reference is soft: without the "Game" bundle the beast falls and leaves
  nothing.

- The namespace is the mod's: `rabbit` in any bundle of "Animals" is `animals:rabbit`. A reference to an
  entry of another mod is written in full (`plants:ears`).
- What a bundle does not require, the game does not require: beasts have no references to others' entries, so each loads
  with one base. Dependencies are generally read from references: a hard reference (a recipe, an item of a material)
  to a bundle that is not in the set switches the bundle off with a reason; a soft one (`likes`, `seed`, `fruit`) is simply
  dropped — a sparrow without "Plants" lives, but looks for nothing. The field schema (`SCHEMAS` in
  `src/shared/content/content_schema.gd`) says which references are soft (`soft`).
- The pictures are pixel PNGs with a transparent background, frames of one size: a row for each side
  (`views`: 1 — side only, 3 — side, front and back; from the side the beast looks right, the game mirrors it to the left
  by itself, and picks the side by where the beast goes on the screen), in a row `frames` frames:
  the first is standing, the next `walk` are a step (for a walker and a swimmer they go by the distance covered, two
  steps per cycle), for a flyer — wing flaps in the air; the remaining ones are rest frames (tail, head to
  the grass, pecking), the game shows them now and then while the beast stands (with `idle_anim: true` they are one
  animation played through); for a flyer with `hop` the last `hop` frames are hops on the ground (crouched, in the air), or with `walks: true` steps of a walk (the black grouse, the crow, the duck);
  after them `attack` frames of its attack, then `run` frames of a gallop (as it flees, hunts or charges), `hurt` frames of
  its flinch at a blow and `death` frames: a beast with them, killed, lies where it fell on its last frame of death until
  its carcass is taken (5 frames: the wolf, bear, boar, deer, fox, rabbit, squirrel, wildcat and hedgehog; 4: the black grouse; 1: the crow, duck, owl
  and sparrow); with one frame the beast is not animated.
  A fish's `leap` frames, out of the water, are the last of all (the run's salmon).
  A bird of the flocks has a second picture for the air (`aloft`: goose, crane, swan).
  They can be redrawn in any editor; any size. All of them are drawn by two programs from parts written as letters, with one dark
  outline around the whole beast: the bear, the deer, the boar, the fox, the hare (rabbit), the squirrel, the wildcat, the hedgehog and
  the frog by `tools/art/animals/write_beasts.py`, the wolf, the livestock, the birds, the fish and the butterfly by
  `tools/art/animals/write_small.py`.
  What the bundle's folder lacks, the game looks for in the mod's `common/`.
- Environment: `flies: true` — flies (lands on the ground and, with `roost: trees`, on crowns), `swims: true` —
  lives in open water a little below the surface (the perch); with `ashore: true` it also comes out on the shore by its
  water (the duck, the frog). A flyer and a swimmer (the duck) swims away from a threat, takes off only if it is
  close, and flies low and not far: `flight` — how far at a time, in cells (28 by default).
  `hops: true` — moves over the ground in hops with rests (the frog: in a hop the second frame, at take-off and
  landing the third). `after_rain: true` — comes out only after rain, while puddles stand, and the
  more of them, the more it does (none in winter). `tints: ["#ffffff", "#f6d64a"]` — each beast of the kind is drawn
  in one of these colours (the picture is multiplied by it; draw such a one light). Beasts speed up and
  slow down smoothly, stand a while where they arrived, and push each other and the player apart by mass:
  the bear pushes the player aside, the player pushes the rabbit. A walker with `roost: trees` climbs (the squirrel):
  from a threat it runs to the nearest tree and climbs its trunk, sleeps in the crown, where it cannot be reached, and
  climbs down a few seconds after it is safe. A walker cannot reach a swimmer and vice versa, a flyer reaches all — this is how from masses and
  diets comes who catches whom.
- Where it lives: `biomes: [biomes:taiga, biomes:forest]` — the beast comes only onto the land of these biomes
  (soft references to the "Biomes" mod: without it or without the biome's bundle — everywhere). `flock: [3, 5]` — in a herd
  behind a leader (deer, boars, wolves in pairs), `likes: [plants:tuft]` — looks for places where this grows; `loves: [plants:clover]` — goes for these first, oftener and farther, and grazes there long (a rabbit on clover).
- Voices (`calls`, `alarm`) are entries of the bundle's `data/sounds.yaml` and files `sounds/<name>_N.wav` beside it
  (made by `tools/make_sounds.gd`, your own can be recorded too); the code asks for a sound by name without a prefix.
  The hoot "owl" lies with the owl: the night forest calls it by name, and without the owl's bundle it is silent.
- A new beast: a folder `content/animals/<name>/` with `bundle.yaml` (`title`), `data/creatures.yaml` and
  a picture `sprites/creatures/<sprite>.png`. For it to walk in a herd or sleep in trees, the fields
  `flock` and `roost` are enough (see the sparrow's README).
- Check: `godot --headless --path . --script res://tools/validate.gd` checks the fields, the references to
  sounds and that each kind has a picture; the validator also loads each bundle alone, with only
  what it cannot do without.
