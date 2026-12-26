# Mod "Music"

A Russian copy: [README_RU.md](README_RU.md).

Notes of the first octave: a pluck (`note_pluck`), a bell (`note_bell`), a flute (`note_flute`), a kalimba
(`note_kalimba`), a choir (`note_choir`), a long tone (`pad`) and a low drone for dark places (`drone`); and the
themes (`data/music.yaml`, kind `music`), one for each moment the music plays at: an evening by the campfire, a
starry night, the first snow, after a storm, a cave, coming home, each season, a summit, a boat, falling asleep,
dawn, a new place, day and night. No piece is recorded: `src/client/audio/music_score.gd` composes one from a
theme each time (its motif comes back varied between phrases made up anew) and `src/client/audio/music.gd`
plays it with these notes at other pitches. A mod changes a theme by a record with the same bare id loaded
later; hear the themes without the game with `tools/music_preview.gd`. Turn the mod off on the "New world" screen, and the game keeps its sounds but has no music.

## What is in the folder

```
content/music/
  mod.yaml            id: music, title, version, api
  data/sounds.yaml    records of the notes (id, title, loop for the long tones, `pitches` of a note's files)
  data/music.yaml     the themes: scale, keys, beat, chords, motif and the notes that play it
  sounds/<id>.wav     the notes themselves, built by tools/make_sounds.gd; the plucked, struck and blown ones are
  sounds/<id>_N.wav   several files an octave apart, made from measured recordings
  README.md           this file
```

Your own instruments are sounds with the same names (records of your own, one file is enough) in another mod loaded later: the code asks for a note by
name (`note_pluck`), and the last one is taken. Before, the notes lay in the "Sounds" mod together with all
the sounds of the game; now each sound lives with its owner (a hit on a trunk with the wood of "Plants", a swing with the sword,
voices with the animals), "Sounds" is nature, the player and the interface as three bundles, and "Sounds" in old worlds means
both them and "Music" (`Mods.RENAMED`).
