# The music box

Part of [Crafting](../crafting.md). A box for a table or a shelf that plays a melody by itself, once each time it is wound up (decision 403).

- **The thing** (bundle `tools/music_box`, item field `music_box`: the bundles' melody a new box has in it, the lullaby). It stands on any table or
  shelf (`on_table`, `Placed.tap_top`); `Placed.is_music_box(e, slot)` tells where one is. Its notes are `box_sound` (moved `instrument.octave` octaves),
  not `instrument.sound`: held in the hand it is no instrument.
- **What it keeps** is in its table's record, `tunes`: a list with one for each place of the top, `{}` for no box or one with the melody it is
  made with, else `t` the melody as text, and while it plays `at` the server's second it was wound up at and `run` the program's run. So it
  is saved, goes with a table that is moved, and is told to everyone near like the rest of the table. Off the table, by a tap or with the
  table taken up, the box carries `t` as its slot's words (`Placed.top_text`), so a melody is given away with its box. A signed box
  keeps its maker's name after the melody (`Marks.join`), but for a melody so long that the name has no room.
- **A melody as text** (`src/shared/game/people/melody_pack.gd`): its numbers laid out one kind after another, deflated, base64, at most as long as a
  slot's words (`Inventory.TEXT_MOST`); one that does not fit is refused (`[music_box_too_long]`). Only the server packs one, of the player's own
  melodies; what a save holds is unpacked within bounds and cleaned (`Melody.clean`).
- **The server** (`src/shared/game/placed/music_boxes.gd`, `session.music_boxes`): `wind` (also stops it), `put_in`, `join`, each by a request of its own
  (`music_box_wind`, `music_box_put`, `music_box_join`: version 56, SPARING). Anyone in the hand's reach winds it up, on anyone's land; only who may
  build there puts a melody in or takes the box. `step` shuts it `RINGS` after its melody's end (the user's pick 2026-12-30: once, not over and
  over), and one that played as the server went down. Every change sets the table anew (`Placed.set_tune`).
- **As music.** `Music.boxes` has where they play: by a burning fire one rests as with any music. A player with an instrument within
  `Music.JOIN_REACH` plays along (`Music.join_box`) on their instrument's part, from where the melody is.
- **Heard** (`Instruments.box_heard`): from its place, by the server's clock, for who is within `Music.HEARD`; all the tracks but the drum's on its one
  comb, what goes with the tune quieter (`box_tune`). The game's own music hushes and dancers keep its time, as with a player's.
- **Seen** (`src/client/game/music_boxes.gd`, owned by `Props`): shut it is a part of its table's model; playing, the table's model has its
  `_open` form (`Props._top_look`) and a bird, the `_turns` form, turns over it a quarter each `QUARTER` second, a node of its own, so the table is
  made anew only as it opens and shuts. The models: `tools/art/voxels/voxel_music_box_art.gd`.
- **The window** (`src/client/ui/things/music_box_window.gd`, `Hud.open_music_box`, a tap on the box): the melody in it on a staff, «Wind up» or «Stop»;
  for who may build there the player's own melodies, each heard here in the box's voice or put in, and the box taken into the bag.
- **The sound** is built from numbers measured in a recording of a music box (`tools/sound/instrument_notes.py`, `tools/make_sounds.gd`).
- **Tests**: `tests/unit/people/music_boxes_test.gd`, `security_test` `_test_requests_music_box`, `request_fuzz_test`. Shots `music-box`,
  `music-box-evening`, `music-box-window`.
