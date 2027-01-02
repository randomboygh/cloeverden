# Whales

Decision 401, backlog 2аг item 10: the rarest meeting of the game. Out on the deep open sea a whale of true size (a humpback, now and
then with its calf, or a sperm whale) comes up to a boat, goes by, looks at it from right beneath and leaves with a dive, seldom with a leap.
Nothing announces it, no map marks it. It hurts nobody and nobody can hurt it, so it is no creature of `Wildlife`.

## The rule: `src/shared/game/nature/whales.gd`

`Whales` (`Session.whales`, stepped in `Session.step_storms`) runs on the server.

- **When:** for a player in a boat on the deep sea (`out_at_sea`: at least `DEEP_CELLS` of water on a window of 40 by 40 cells, no ice, nothing built),
  after `SOON` of a game day out there on the average; the next in the whole world no sooner than `REST` seasons (16, four game years) after
  the last. A traveller's camp has 4, an eclipse 12.
- **The passes** (`meeting.legs`): `pass` (it breathes beside the boat), `under` (only beneath a boat that lies still), `leave` (a dive, or a leap by
  `LEAPS`). For each a way is looked for over deep sea alone, a window a step (`lay_out_apart`), `TRIES` ways at the most; no first way, no
  whale and no rest begun.
- **A boat rowed at it** (nearer than `SHY_OFF` and coming on faster than `SHY`) scares it: the course is cut short (`till`), it sinks and does not come back.
- **Ambergris:** where a sperm whale dived a lump comes up `AMBERGRIS` of the times and floats for `FLOATS` days, the item with `left_by_whale`. With no such
  item (the bundle `animals/whale` off) no whale comes at all.
- **Saved** is only the day and the kind of the last one (`to_saved`, `world.json` `whales`). A meeting is over when the game is left.
- The knowledge book's article opens (`opens: whale`) and the card is won (event `whale`) by whoever is within `MET_OFF` of it while it is up.

## The movement: `src/shared/game/nature/whale_moves.gd`

`WhaleMoves.state(course, seconds)` gives the seventeen points of the spine and the turn of the flukes out of a course and the time alone. So the
server sends a course once (`Protocol.WHALE`, ten fields, checked by `Whales.from_record`), again only when it changed, and every client sees the same.
A course: where from, which way, how bent, the size, the pace, `acts` (`BREATH`, `DIVE`, `LEAP`, `UNDER`, each at a length along it) and `till`.

## Solid: `src/shared/game/nature/whale_body.gd`

Nobody in the water goes through a whale. `WhaleBody.edges` lays the outline over the sea of all of its body (`RINGS` and `relief`, which the model is drawn by too) that is
between two heights over the water, and `off(courses, at, radius, low, high)` tells how far one must go aside to be out of it, or off its flukes. `Body._off_whales` (a boat by its bow,
middle and stern, a swimmer, a diver) puts the body aside by it, `WHALE_PUSH` at the most, and takes away what it rowed straight in with. It stays `WHALE_GAP` off, so that the gunwale,
the oars and a swimmer's head, drawn over what lies north of them, do not seem to be in the whale. What is deeper than `HULL_DEEP` is in no boat's way, though it shows through the
water, nor are flukes held up over one. `Body.whales` is the list: `Whales.courses` on the server, `WhaleView.solid` in the client. A moored boat with nobody in it is not moved.

## The drawing

- `src/client/view/models/whale_model.gd` builds the body (rings round the spine, fins, flukes) a few milliseconds a frame once a whale is told of;
  `shaders/whale.gdshader` bends it along the spine, lights it in steps, draws the outline and the glints and tints what is under water. The skins:
  `tools/art/whales/`.
- `src/client/view/effects/whale_view.gd` (`Effects.whales`) moves it, starts the foam, the blow and the spray (`whale_fx.gd`), the sounds and the wave that
  rocks the boats (`Boats.rock`; it only tilts them).
- **Felt in the phone** as the thunder is (`src/client/view/effects/whale_feel.gd`, `WhaleFeel`): the song a low quiet tremble by the shape of the variant heard
  (`SONGS`; measure again if the sound is made anew), the clicks faint knocks, the blow a breath, the leap a push and a heavy fall; all by how far the whale is.
  A browser gives no strength, so there quiet is short pulses. The song and the leap from «usual» on, the breaths and the clicks at «all».
- **The froth** is one flat sheet over the water about a whale (`shaders/whale_foam.gdshader`), told each frame where the body cuts the surface and
  up to 48 spots of froth (`WhaleFx.lay`: the ring and the middle of a splash, the wake). Thick froth stands in lumps with a lit top and a blue foot, thin
  froth opens into a lace; the tile it is laid by is made by `tools/art/whales/make_foam.py`. Water runs off the flukes' hind edge (`WhaleModel.fluke_at`).
- **The camera** draws back by itself while some of one is seen in the picture as it is drawn back (`CameraRig.half_drawn_back`; not too deep, `WhaleView.FAINT`) and leans
  towards it (`lean`); it comes home `BACK_WAIT` seconds after the last of it has gone out of the picture or out of sight, and draws back anew for the next pass. What the player
  set stays as it is.

## What ambergris is for

- **Incense** (`scents`: cells): a light set down; who sleeps so near while it burns has `Vitals.scented`, and the rested morning lasts `Vitals.SCENTED` times as long
  (with a cat on the bed too, the longer of the two).
- **Perfume** (`masks`: game days): rubbed on through `Protocol.EAT`, `Vitals.masked` counts it down; `WildlifeStrikes` does not choose one so hidden as prey. A mother
  still keeps one off her young, and a beast that was struck fights back.

## Seeing one

«Settings → Testing → World → Call a whale» (cheat `whale`: true, or the kind) or «Effects and phenomena → Rare phenomena», of the kind asked for, in a boat on the deep sea. Shot key `whale`: `[kind, size, act, seconds into it, way, east, south]`; the
benchmark's part «a whale going by» (`WhaleView.hold`). Tests: `tests/unit/nature/whale_test.gd`.
