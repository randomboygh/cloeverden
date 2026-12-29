# Camps a traveller left

Decision 226, item 10: once in a long while, very far from the world's start, a walker comes upon a small abandoned
camp: a cold fire, a shelter, a chest with a few simple things and a note by Abel, the traveller whose bottles the sea
brings. Nothing announces it and no map marks it. The rule is `src/shared/game/placed/camps.gd` (`Session.camps`, stepped in
`Session.step_storms`), the records are the content kind `camps` (`src/shared/content/camps.gd`, its fields in
`content_schema.gd`), the three camps there are lie in `content/tools/camps/data/camps.yaml`.

## When and where

- Only for a player on the move farther than the record's `far` from the world's start (5000 cells, 2.5 km), and no
  sooner than `rest` seasons after the last one in this world (4, one game year: about 37 hours of play at the default
  pace). The day the last one was laid is one for the whole world, not for each player.
- Every `LOOK_EVERY` seconds the players' ways are looked at; one is laid after `SOON` of a day out there on the
  average. A search that found no place is taken up again with the next step of the way (`_owed`).
- The place is looked for ahead of the walker, a place a step, `TRIES` in all: past the edge of every player's screen, on
  land already made, in a biome of the record, level, dry, under open sky, with nothing built, claimed or set down by
  anybody within `UNTOUCHED` cells. It may be land somebody once walked through: only changed land is passed by.

## What is laid

`lay()` sets ordinary things and blocks, nobody's own: anybody takes them, and blocks nobody tends decay as any other
(`Decay`); they are laid `OLD` days old. The fire has no fuel. `loot` with `loot_count` fills the chest. The note is one
of `notes`, put on the post `note_at`, else on a trunk near by, else into the chest; its text is a key, said in the
reader's own language (`Notes.shown`).

Cells reach the clients' copies by `actions.cells_set`; one's own world is drawn anew by `actions.cell_changed`, once a
column. Both are needed: without the second the blocks are there but not seen.

`world.json` keeps `camps`: the day of the last one and its record. Old worlds get the bundle (`Mods.ADDITIVE`).

## Sunken boats

A record with `water` (`sea`, `lake`) is a boat on the bed instead of a camp: `src/shared/game/placed/wrecks.gd`
(`Session.wrecks`, a child of `camps.gd` with its own search), the bundle `content/tools/sunken_boats/`. The user's picks of
2026-12-29: three boats (a rowing boat, a longboat, bare ribs; a lake has only the rowing boat), as rare and as far out as a
camp, found by the shape through the water and a few bubbles, nothing else tells of it.

- **When** is the camps' rule, with a day of its own (`wrecks` in `world.json`): a camp does not put off a boat.
- **Where** (`fits`): the bed under every cell of the boat and the chest is level, natural and not dug, the water over it
  `deep` cells ([least, most]), open, not frozen, a sea's or a lake's, never a river's. `lay` clears what grows on that bed.
- **The boat** is an item with `wreck` (`Placed.is_wreck`): nobody takes, moves, breaks or copies it, and it does not rot.
- **The chest** is an ordinary one that is filled once by its own `loot` (`Treasure.fill_into`); what the first diver took is
  gone, and the empty chest may be taken home. Under water a tap on it opens it (`Controls`).
- **The bubbles**: `WreckBubbles` (`src/client/view/effects/wreck_bubbles.gd`), part «effects: bubbles over sunken boats».

Test: `tests/unit/people/wrecks_test.gd`.

## A new camp

A record in a bundle's `data/camps.yaml`: `biomes`, `size`, `things`, `cells`, `lies`, `loot`, `notes`. A roof that
slopes north is seen edge-on at 3/4: keep it flat or sloping south, open to the south. Test: `tests/unit/people/camps_test.gd`
lays every record.
