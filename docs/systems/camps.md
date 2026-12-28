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

## A new camp

A record in a bundle's `data/camps.yaml`: `biomes`, `size`, `things`, `cells`, `lies`, `loot`, `notes`. A roof that
slopes north is seen edge-on at 3/4: keep it flat or sloping south, open to the south. Test: `tests/unit/people/camps_test.gd`
lays every record.
