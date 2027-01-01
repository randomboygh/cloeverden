# Drawings in chalk, charcoal and ochre

Part of [Crafting, stations and things on cells](../crafting.md). With chalk, charcoal or ochre in the hand a player draws on
walls and floors: signs, arrows, pictures (decision 401, line 8).

## Rules (`src/shared/game/placed/drawings.gd`, the server)

- A drawing lies on faces of cells: `Vector4i(cell, way)`, the ways of `WAYS` (four walls and the top). A face is 8 by 8 points
  of two bits: empty or one of three inks. The ink is an item's `ink` (1..3) with its `ink_tones`; `ink_points` points use a
  piece up, what is gone of the one begun is kept with the player (`Character.inks`).
- A material takes drawings when its record has `draws: true` (stone and its ores, basalt, brick, cut stone, whitewash, boards,
  logs, paving). The block is whole (no slope, no cut corner, no form) and the cell before it is air (`takes`).
- `draw(who, way, faces, points)` lays the faces as they shall be, all or nothing: in reach (`REACH`), by the land's «build»
  right, up to `MOST` faces a request, `CHUNK_MOST` a chunk, `WORLD_MOST` a world. Only points that are new cost ink, rubbing
  out is free; a washed drawing that gets anything new is gone over whole and is fresh again (`cost`).
- Rain: a rain that has lasted `WASH_AFTER` seconds counts (`rains`), no drizzle. Each makes what lies under the open sky a stage
  paler, the third takes it off. Under a roof, in a cave and in a desert it stays. A chunk not in memory is washed when it is
  back (`seen`). A drawing goes with its wall, or when a block is set against it.
- Saved as `drawings` of `world.json`: {`rains`, `chunks`: [x, z, rains seen, the faces as `pack` gives them in base64]}.
- Network: `sketch` asks (paced), `sketched` tells a chunk's faces with the chunk and as they change; the client's copy is
  `Main.drawings`, the same script.

## On the client

- `src/client/game/drawings_view.gd` (owned by Props): a mesh a chunk made `BUDGET` microseconds a frame, points a hair off the
  wall in the world's own material, runs of one tone joined. `tone` gives a point its shade and, as a drawing is washed, takes
  points away. What lies on open ground is not drawn while snow lies.
- `src/client/ui/things/sketch_desk.gd`, opened by a tap or the action button (`Controls.sketch`, a far wall is walked up to
  first): no window, the surface itself. The camera faces it and comes near (`CameraRig.look_close`, `free_at`), what stands
  before it in a cave is thinned out (`ChunkStreamer.desk_base`), the HUD and the player are hidden. The frame is 1 to 12 blocks
  each way; arrows move it along the surface. `sketch_grid.gd` holds a board of 37 by 37 faces round the one tapped, so what is
  drawn stays when the frame moves or shrinks; its tools are those of the canvas (`picture_grid.gd`, `paint_tools.gd`). Nothing is sent before «Draw».

Tests: `drawings_test.gd`, `sketch_test.gd`, `security_test.gd`. The benchmark draws a square over in «what lies on the ground held».
