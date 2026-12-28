# Mod "Core"

A Russian copy: [README_RU.md](README_RU.md).

What the engine does not work without: five cells (air, grass, earth, stone, water), the human, the campfire, the start
of a new world with the skills of the hands, and the eras of progress. Core is always on; the other mods lie beside it in the same
format and refer to its records (`core:stone`, `core:campfire`). The engine names by id only core's records,
everything else it looks up by roles and classes.

## What is in the folder

```
content/core/
  mod.yaml               id: core, title, version, api
  README.md              this file
  data/materials.yaml    the engine's five cells; the order sets the cell numbers, air first
  data/items.yaml        the campfire (prop: campfire, fire: true), rot, the graves in place of a vanished death bag
                         (grave: true: wooden and stone crosses, a headstone, a cairn); the header here describes the main item
                         fields (the full list: SCHEMAS.items in src/shared/content/content_schema.gd)
  data/creatures.yaml    the human (the player)
  data/starts.yaml       the start of a new world: the skills of the hands, the bag, the camp at the spawn point
  data/terrain.yaml      the world generator's numbers: noises, mountains, rivers, lakes, shores, climate (a mod patches them)
  data/eras.yaml         the seven eras of progress 0–6: foraging, primitive, bone and leather, bronze, alloy, iron, steel
  data/skills.yaml       the character's twelve skills (decision 164 and later): gathering, chopping, digging, crafting,
                         building, cooking, hunting, fishing, swimming, farming, hardiness, strength
  data/guide.yaml        the knowledge book's articles on how the world works (decision 200): night, hunger, thirst,
                         cold, wet clothes, rain, snow, wounds, tiredness, death, campfire, stations, autumn, winter;
                         each opens on its event (`opens`, Knowledge.EVENTS), its text is the description;
                         one needed at an event says so on the screen (`hint_at`, `hint`, `advice`; BookHint);
                         one that explains states of the character is named by their hints (`states`; PersonHints);
                         the loading screen's tips by topics (section `tips`, the topic's `tips`);
                         and a newcomer's milestones of the first day (`steps`, `finds`; decision 242)
  sprites/               the character (player.yaml: layout of the sheets, the hands' work), the bundle in the hand
  icons/, textures/      icons of the campfire, rot and graves, textures of core's cells
  models/                the graves' models (grave.png painted by hand; grave_*.png by tools/art/make_models.gd -- <model>)
  lang/                  the phrases of the code and of core's records, a file per language (en.yaml, ru.yaml...)
  test_world.yaml        the plan of the test world (seed -1): what stands, lies, grows and lives on its grounds,
                         by the ids of every mod; no kind of record, read by TestGround.plan (audit DATA-10)
  demo_world.yaml        the plan of the demo world (seed -2): the island's seed, its walled town and castle, the
                         fields, trees and animals round them; no kind of record, read by DemoLand.plan
  bench_world.yaml       the plan of the benchmark's world (seed -3): its seed and settings, the places the
                         benchmark times its cases at, its campfires; no kind of record, read by BenchLand.plan
```

Core has no bundle folders: it is a single entry in the world's set (`core`).

## The start and the hands

Each new world begins by the record `core:default` (`data/starts.yaml`), and the content check (the graph)
starts from the same one, so the game and the check begin alike:

- `bag` is what lies in the bag (none in `core:default`: a new character starts empty-handed; `{resources:branch: 3}`
  would give three branches), `camp` is what stands at the spawn point
  (`[{item: campfire, at: [-4, 4]}]`, that many cells east and south; the thing takes 2×2 cells);
- `hand_power`, `hand_area`, `hand_swing`, `hand_reach`, `hand_mows`, `hand_slow` are what empty hands can do:
  the power (what hardness they take), how many cells per swing, seconds per swing, how many cells they reach, which
  grass they cut and how many times slower they dig soft ground. The hands are a tool with no item
  (`Tools.HAND`), the other tools are items with `tool`.

A bundle changes the start by a patch, without touching core: `- {id: core:default, patch: true, camp+: [{item: mod:item,
at: [x, z]}]}` (this is how the chest of "Tools" gets into the camp), `bag+: {mod:item: 2}`, `hand_reach: 10`.

## How to add an era

An era is a step of progress, a label that the content graph checks: in the game it forbids nothing
(there are no technologies, decision 2В). An entry in the `data/eras.yaml` of any mod:

```yaml
- id: steam
  title: "[mymod.eras.steam]"         # a key; the text is in lang/<code>.yaml beside data/
  description: "[mymod.eras.steam.about]"
  order: 7        # the step's place: 0, 1, 2… without repeats (core's eras take 0–6)
  depth: 18       # how many crafting steps from the start to expect for the era's things (0 — do not check)
  provisional: [depth]
```

Then `era: mymod:steam` on the items that open the step: a station, the first tool of a new material, a new
material. The graph derives the era of the other things itself: a recipe by the latest of what it requires, a yield by the
tool, a thing by the earliest path to it, but not earlier than the recorded one. It is an error if a thing is recorded in an
earlier era than it can be reached; a warning if the chain is longer than `depth`. The map of eras is `docs/generated/content-graph.md`.

## The check

`godot --headless --path . --script res://tools/validate.gd` (fields, links, each bundle alone, the graph),
`godot --headless --path . --script res://tools/content_report.gd` (reports in `docs/generated/`). What else
is added by data alone: `docs/specifications/BUNDLE_SYSTEM.md`, section 15.
