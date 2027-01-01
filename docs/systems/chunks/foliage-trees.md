# Foliage, trees, edge haze

Part of [Chunks on screen](../chunks.md). Grass, plants and crowns, standing trees, the fog at the edge, buffers.

- `src/client/world/foliage.gd` — the chunk's grass, plants and crowns as a MultiMesh, also by column. A job copies
  the column masks round its columns once as it starts (`Job.near`, `Grass.around`: water, leaves, logs, biome, as far
  as the plants look) and `Grass.kinds` reads them as arrays, the same plants as from the world's own lookups
  (optimization row 11, WORLD-3A; the server's `plants_on` asks without them; the mods' rules for a top of grass
  are listed apart in the open and in the shade, beside water and away from it, `_rules_grass`; the copy also knows
  the columns beside a trunk, `by_logs`, the job's fairy rings and the veins of ore of each chunk asked, `_veins`, so a
  cell does not look for them itself: 2026-12-25, ~14 → ~9 ms a chunk on a PC). A column of `WorldData.low_grass` has its tall grass
  drawn low (true) or no grass at all (false; `Grass.lower`): round and under the stones of a server's peaceful circle
  (`PeaceView._lower_grass`), else a meadow hides them. Only what this game draws, never saved nor sent; the dictionary is
  replaced whole and never written to, as the workers' snapshots share it. Along
  the foot of a grown tree, a stump or a broken trunk standing on grass (`_foot_grass`) a ring of tufts covers where it
  meets the ground: `FOOT_OUT` out of its bark (its ring at the ground, `WorldData.trunk_look`, grown its own height)
  and up to `FOOT_SPREAD` further, `FOOT_STEP` pixels apart round it, each at its own place in the world, so a camera
  turning round the tree turns round them as round the tree (the user, 2026-12-04: the row that stood in front of the
  foot at every turn went round with the camera); the trunk hides the ones behind it. Each carries `FOOT_MARK` in its
  4th custom float, and `grass.gdshader` takes its fog `FOG_AHEAD` in front of the tree, as the tree's own
  (`fog_root`): on the trunk's column `fog_at` takes the trunk's top for ground, and the ring stood bright over a fog.
  The mushrooms at a trunk are real ones (the user, 2026-12-04: the ones the row drew were only a picture): the ground
  cells beside a trunk grow them on the mushrooms' `trunks` share (`Grass.at_trunk`, the cell's last kind), picked as
  the others, and `_trunk_mushroom` stands them against the bark (`FOOT_MUSHROOM_OUT` out of it, `FOOT_MUSHROOM_LEAST`
  from the axis at least, so in the cell that grows them). A custom plant with `trunks` or `stumps` (honey fungus, in autumn) comes up so too (`Plants.AT_TRUNKS`, `Grass._by_trunk`: its own share by a standing trunk or by a one-cell stump or lying trunk, `Grass.trunk_way`; in its biomes), after the mushrooms among the cell's last kinds, each a little aside. A thick stump (holding more than `Grass.THICK_STUMP` cells) grows them two cells off too, its bark covering the cells beside it (user 2026-12-17), and honey fungus stands up to a cell past the bark. A custom plant with `over_ore` (copperwort over copper, rustwort over iron, in the ores' own bundles) grows only on grass with a cell of one of its ores at most `ore_depth` cells under the top, on its `cover` of such cells by the cell's own hash, not the cell's `rng` (`Plants.OVER_ORE`, `Grass._over_ore`; kept out of the other custom plants' rules, so loading them moves no other plant): the cells as they are now, so a dug-out vein stops showing. A custom plant with `phenomenon` (the tulips of the steppe in bloom) grows only while its rare phenomenon runs (`WorldData.phenomena`, `Grass._bloom`), rolled by a hash of its own too ([phenomena.md](../phenomena.md)). On still water with air above, what floats there (`Grass.on_water`, water lilies,
  `_float`): its cards side by side as a wide plant's; `grass.gdshader` lays a plant whose third looks texel is red
  (`PixelTextures.build_plants`, `grows: water`) flat on the water (`lying`: the lower `FLAT_ROWS` rows of its
  picture as deep, a hair over the surface, a texel's drift, yellowing with `wither`; `winter: false` thins it out).
  About half the ground plants are drawn mirrored left to right (`grass.gdshader` `mirrored`: a hash of the root's
  place in 1/16 of a unit, so the same for every player and the plants of one bed apart; a wide plant's cards swap
  sides, `aside`; the UV flipped at the end of `vertex()`), for variety: the engine's tufts, flowers, reeds, moss and
  mushrooms and the mods' plants but those with `mirror: false` (the third looks texel's green), whose pictures have
  the light drawn on one side (the autumn mushrooms, morels, puffballs, cacti, pumpkins, turnips, the giant crops,
  water lilies; user 2026-12-17: only the flowers and what has no plain light on one side). A crop (Plants kind
  `crop`, the third looks texel's blue) sinks under snow only as a reed does and is never hidden by it: a ripe one
  waits out the winter on its bed for the harvest (backlog 2и item 5). No two plants of a crop are quite alike (how tall, a
  stage behind, laid over; [marks.md](../rendering/marks.md), «Beds and fields»).
- Stumps and the fall (trees PR 5): a felled tree always leaves its foot's log and only that, wherever on the trunk it was struck
  (`Felling.fell`: a taller stump is neither a stump nor a tree to `Growth.stump_look`/`standing_look`, so it never fell
  on screen; struck again,
  `Felling.uproot` takes it for one log in half the blows), drawn in 3D as its stump (`Growth.stump_look`, below);
  the chunk mesher leaves its log cell undrawn, and so the pieces of wood lying in the woods (`Growth.piece_look`).
  A standing tree that is a stump after a chunk's rebuild falls: `ChunkStreamer._apply_trees` keeps each chunk's
  standing trees (`TreeVolumes.standing`: a column's look and foot) and hands the ones gone to `TreeHits.fall`
  (below); its light is worked out anew as it turns over (a lying conifer's fronds by the crown's tilt up again over
  their way round, else the whole crown went dark). The wood it leaves (`Props.show_drops`) waits until it lands (`TreeHits.landing`, `DROPS_HOLD_MS` at
  most). A struck tree sheds leaves of its own shape and colours (`TreeHits.LEAF_SHAPES`, `particle.gdshader`
  `frames`/`rows`). Until step 6 of the pseudo-3D trees (2026-11-30) the trees, their stumps and the pieces were
  drawn as pictures from 8 sides (`tree_sprites.gd`, `tree.gdshader`, `tree_shadow.gdshader`,
  `tree_pictures.gdshaderinc` and the atlases of frames, bare trees and snow, about 113 MB of video memory: removed
  with them; their rules are in git's history and the library's `plan/design/trees-requirements.md`).
- `src/client/world/tree_volumes.gd`, `shaders/tree_volume.gdshader` — the trees drawn in 3D (the pseudo-3D trees, steps
  2 and 4 of their port; what they hold to: the library's `plan/design/trees-requirements.md`), the only way the game draws its trees since step 6:
  a species whose `look.yaml` names a `volume` file (`volume.yaml`, written by `tools/art/trees/src/export_p3d.py` from its approved mockup: the
  oak, the spruce, the fir, the larch, the pine, the broadleaf species from the linden to the mangrove, the dead tree,
  wood alone, the willow and the two palms; every species must have one, `Trees.check`) is drawn as its tree laid
  out in 3D (its stumps, pieces and fall too, below). The files are read
  at the game's start (`use_materials`); the build keeps them parsed with their base64 bytes decoded
  (`TreeVolumes.baked`, `tools/content_cache.gd`: setup ~600 → ~210 ms on a PC), each squeezed apart and unpacked for
  its reader alone ([content.md](../content.md), «What it costs»). Each look's mesh comes ready (its corners in the tree's
  own frame, 4 a quad, its crown's quads before its wood's): a chunk's trees are those turned by their turn and moved to
  their feet, appended into one mesh of two surfaces, the crowns' and the wood's, with no loop over the corners in
  GDScript (`build`), as a step of its own after the chunk's other parts (the paint queue's item 3,
  `ChunkStreamer._apply_volumes`: the trees laid `VOLUME_STEP_US` a paint, `TreeVolumes.start_pair`/`step_pair`, the
  meshes made at the next, `finish_pair`; a chunk asked again starts over; `refresh_trees("leaves")`, the leaves'
  stage changed, draws again only the chunks with something going bare, `changes_with_leaves`, and
  `refresh_trees("fruit")` those with a tree picked, `has_picked_fruit`; a chunk a step, REND-103). The species' colours are its ramp row (`RAMP_W`: its leaves' 7 steps, its bark's 4, its dry leaves'
  from `DRY_AT`, its blossom's from `BLOSSOM_AT`, its cut wood's from `WOOD_AT`; look.yaml's colours) in the drawings'
  atlas under the drawings and the tops (`codes`, `ramps_y`, a row a species, `ramp_rows`), the bushes' after them. Keep a step no
  lighter than about `#c6c6c6`: the day's light takes it 1.2 times brighter and a tree's own tone (`bark_life`) up to 1.08, past which it
  clips to white and the trunk seems to glow (the birch's did, #1811). A corner
  is 68 bytes: its kind and own values (CUSTOM0), the crown's spheroid and the look's leaves (CUSTOM1; floats, see
  [pitfalls](../rendering/pitfalls.md)), the foot in UV2, the species' ramp row, drawing and bark map and the tree's
  turn in COLOR (one of `TreeLooks.TURNS` 64 ways, 5.6° apart, since 2026-11-30, eighths before: its low 3 bits in
  alpha beside the own height's step, its high 3 in blue over the bark map, `TURN_HIGH`; a species has 2 variants a
  size, `TreeLooks.VARIANTS`, its young tree and sapling 2, `YOUNG_VARIANTS`: 4 were tried on 2026-11-30 and dropped,
  the data file 80 → 121 MB and the memory +61 MB). The shader keeps each quad by its kind: a clump of leaves (a broadleaf's card of a leaf module, facing
  the camera, `LIFT` x the species' `lift` nearer than its place on the crown's body, lit leaf by leaf by the body's
  normal, its `light` steps off the oak's: the acacia's leaves a step darker, its flat crown at the oak's light a pale
  plate; both packed in the spheroid's 4th float, `TreeVolumes.leaf_word`; the oak turns its clump's normal by the
  body's curvature toward the leaf, a broadleaf looks the leaf's true normal up in its lump's normal map, `map_cells`:
  each crown lump's outward normal by the way from its middle in the lump's own frame (its height over the middle and
  under it as parts of its radius, `map_heights`: by the world's way a flat acacia's clumps all lay within a few texels
  of the middle's level), 64 texels square, octahedral, its nearest texel, the tree's turn undone; the curvature left
  a fifth of the acacia's leaves and an eighth of the maple's and the ceiba's a step darker than the mockup, with the
  maps the one-lump crowns' leaves are within half a step of it and 94 % of the maple's and the ceiba's (the rest where
  two lumps meet); the modules are a leaf style's, dots, round, blades, maple or
  the oak's own, one set shared by the species of the style, up to `DRAWINGS` sets, `BARKS` bark maps of species and
  `BUSH_BARKS` of bushes behind them in the codes atlas, its drawings side by side in rows at most `ATLAS_W` wide, the tallest first: in the species' order it passed
  a phone's 2048), a frond (a conifer's one frond
  drawing laid along its branch, `FROND_LIFT` nearer the camera along the view's ray than its place, as the mockup's
  fronds hide the wood up to 2 px of height + depth behind them, or a thin trunk's top and a pine's twigs peep through;
  a pine's fronds in tufts at its twigs' ends, a tuft lit as its umbrella's ball), a willow's hanging bunch (a card of
  one of its 72 bunch drawings at its anchor on the bell, 24 more of small bunches for its sprouts, `WILLOW_SMALL`;
  lit by the mockup's strands' rule; under its sector's void line it has no backing and a far bunch shows its inner
  side there, the voids of the mockup), a palm's leaf (a strip of
  quads along its blade at the mockup's surface, as wide as the mockup's raster covers it, `PALM_MARGIN` of the export,
  the frond's teeth cut by the shader; lit by the mockup's rule, `palm_tone`: a fan's lit rim, inner ribs and core, a
  frond's fall from its rachis, read at the pixel's corner nearest the camera as the mockup's raster keeps the nearest
  sample: 89–91 % of the mockup's pixels within half a step), the dark core inside the crown (the export leaves out the
  stretch of a cone's trunk inside it, which the core hides in the mockup; the willow's dark mass one flat step down to
  the void lines, a palm's heart a flat dark ball that keeps its colour through the seasons), a tube (the trunk, a
  limb, a root, its bark read from the species' bark map round and along it, with the moss, lichens, knots and hollows of the
  tree's own over it (`bark_life`, [marks.md](../rendering/marks.md)) and its light last (`wood_light`: a warm strip toward the sun, a
  half-tone, a cool far edge; darker and greyer at the foot, darker in the crown; a bough lit from over; never darker than
  the bark's darkest step), its rim and halftones as the pictures'
  bark; lit and laid as the round tube under each pixel, not as its faces (`round_normal`: the vertex hands over its
  normal times its corner's distance from the middle line and that distance, `nrm` and `src.x`, so a pixel's place
  across the tube is exact however a face tapers), its bark (`round_bark`, from the tree's own random) a strip round
  the tube a screen pixel to a cell, of n cells (the power of 2 nearest the round's length in pixels: an oak's trunk
  64; a species' map holds one drawn for each of 64, 32 and 16 cells, `BARK_WIDE`, `bark_maps.py`), moved a cell for each n-th of a round the camera turns about the tube, so it turns with the camera a whole
  pixel at once and stands still between; an upright tube (a trunk) on the plumb line, so all its bark steps
  together (its faces' own ways part by degrees); its rows the round wood's under the pixel (held still and stepped a
  column of its map at a time, it redrew half a trunk's pixels each step, a column being narrower than a pixel; the
  light trees' six faces showed each pixel another place of the wood each frame; held still on the screen, the bark
  did not turn with the tree); a palm's trunk and a ribbon keep their faces'; a pine's wood a band darker where its own crown stands between it and the sun, as the mockup shades it: the
  export finds it for 16 suns round the tree, `CROWN_SHADE_AZ`, since the casters sunk to the spheroid's far side leave
  the wood inside the crown lit; the willow's and the palms' wood the same; a palm's trunk, a tube's bit 16, is its
  scales' map at any thickness, lit 0 or a band darker with no halftones, its spikes and root nubs short tubes drawn
  wholly in the outline's tone off the trunk, left out of the wood's own pass; the dead tree's twigs, a tube's bit 4,
  keep an outline down to `TWIG_OUTLINE_R` of
  radius instead of `OUTLINE_R`, or they read as a haze, as in the mockup; its tubes are exported as wide as the
  mockup draws them, `export_p3d.wide_r`: a twig a pixel wider, so that it keeps a pale middle within its outline, and
  a prism of 3 faces as wide on average as a round tube). The wood is drawn by the shader's `TUBES` copy a pixel
  thinner, marking 4 in the
  stencil (over 2, as a crown's 3, for the player's silhouette), and its outline by its `TUBES` + `OUTLINE` copy as the
  next pass (`TreeVolumes.variant`), transparent so that it comes after everything opaque: the whole tubes' rim, only
  where no wood marked the stencil, so the line goes round the trunk, limbs and roots together and never across them
  where one meets another (a tube's own outline drew lines inside), and where its side is turned down on the screen (the
  wood's bottom, on the ground) it is bark instead (the user, 2026-11-28). The line is in the bark's colour (the near
  black of the darkest steps was too stark, the user 2026-11-29): half a step under a lit plate's rim (`OUTLINE_TONE`),
  darker by the light's bands of the bark beside it, so it never rings a dark side with a lighter line; a cast shadow
  does not darken it (a transparent pass gets no sun shadow in Compatibility, see [pitfalls](../rendering/pitfalls.md)).
  All by the sun where it stands in the world; the foot on the middle of a pixel (its level rounded to the cells'); the
  cards sway whole by whole pixels; a blow leans the tree and a falling one is left out (`shakes`, `falls`, as
  the pictures had them); the window round the player (`see_through`: three of four texels (`SEE_OPEN`) over the figure, closing evenly by dither to `SEE_THROUGH`; the wood by `trunk_through`: its first cell over the foot stays whole, the `TRUNK_RISE` cells above it clear more and more upwards), the cut and the fog are as the pictures' were. Most of what a
  crown's cards cover is empty: `fragment()` throws an empty texel away first, by the test its kind's own branch makes
  later (a clump's leaf bits, a frond's or a bunch's code, a palm's teeth, the spruce core's near side), before the
  window, the season and the light (SHADERS-3A, the same picture); where a cap of snow may lie on an empty texel (a dry
  crown's, a dry willow's, an evergreen's frond, while snow lies) that kind keeps the late test. The cards come in the
order `tools/art/trees/src/order_crowns.py` lays them, run after the exports (SHADERS-3B): from the highest down, the
core after them, since a crown is seen from above at any turn and a GPU that tests depth before the fragment (the
phones' Mali, a PC's) then shades few of the pixels the cards drawn first hide (the benchmark's pine wood on llvmpipe
with depth tested first: the trees' cost 56 → 39 ms a frame, 2026-12-13); and each leaf clump's card is cut to its
module's leaves (UV the box's corners: a quarter to two fifths of a tree's card was empty, nine tenths of a bush's),
with room over them for a dry crown's cap of snow. The shadow's casters keep those cards whole
(`TreeVolumes._whole_cards`): a caster's corners each sink by their own place, so a cut card moved its leaves' shadow
edge by a pixel. The same picture. A crown's shade (ambient occlusion, the user's pick 2026-12-26) is
baked: `tools/art/trees/src/crown_shade.py`, run last of all, sends rays to the sky from each card through the rest of
the crown and writes a level a corner (0 open .. 15, a look's `ao` in volume.yaml; a frond's root and tip apart, a
clump one level); `TreeVolumes.ranked` packs it into the leaf word (CUSTOM1.w, `AO_UNIT`: no more bytes a corner),
the shader multiplies the leaves' lit and shaded tones by it (`AO_DARK` the darkest). Saplings, bushes and wood have
none.

**Every tree, palm and bush is grown by `tools/art/trees/src/grow.py` and `grow_bush.py`** (2026-12-28,
[README](../../../tools/art/trees/README.md); where this page tells of a mockup's crown, it is the former trees'): a
leafy crown, the willow's and the pine's too, is sprays of leaves (clumps) on the ends of its own twigs, so the limbs in a
gap are the tree's (its wood keeps them all year, twigs as ribbons, bits 64 and 4); the spruce, the fir and the larch are
fronds; a palm's leaf is a strip the shader cuts into leaflets or a fan's fingers (`palm_cut`). No look has the lumps'
normal maps now (`map_cells` 0): a leaf is lit by its spray's own normal. Bushes of one leaf `style` share a set of drawings,
as the trees do: `DRAWINGS` holds 16 sets. **No black on a tree** (the user, 2026-12-28): a tone in the shade is raised to
`SHADE_FLOOR` and more by its own light, its hue the leaf's, not the shadow's blue, and what lies in another's shadow keeps
to the same; `leaves.gdshader` (the crowns drawn by cells) has the same floor.

**A broadleaf's crown is open** (2026-12-28): whole clumps are left out where a smooth field in the tree's own space is
over `GAP_OVER` (`crown_gap` of the shader, each tree its own gaps, the same at any turn of the camera and in its
shadow), a tenth of a conifer's fronds too (`FROND_GAPS`). `TreeVolumes._opened` takes the dark core out of what is
drawn (the look keeps it as `core`, for `tools/tree_fit.gd`: the server's crown cells are as before; the shadow's copy
keeps its own) and lays the thickest limbs of the look's winter in its place (`limbs`, no more quads than the core
had), all year. The crown's far side, seen through a gap, takes less of the baked shade and its darkest tones are
lifted, else a gap is a black hole.
**Colours**: each tree's leaves are a little warmer or cooler, lighter or darker than its neighbours' (`LEAF_COOL`,
`LEAF_WARM`, `LEAF_DIM`, by its foot). **Light through the leaves** (`LEAF_GLOW`): the rim of a crown turned a little
away from the sun glows, a quarter as much on red leaves and pink blossom (more burns like neon), none in a shadow.
**Spots of sun** in the trees' shade: the `CASTER` copy lets the sun through where the ground has a spot
(`spot_hole`; `TreeVolumes.spot`, a row of the `codes` atlas), so they lie still in the world while the shadow goes over
them; how large they are is the global `sun_spots`, set by `Sky._update_rays` with the sun rays (one setting).

A torch, a lantern or a fire
  lights each leaf, frond and tube by its own normal by where it stands in the world (the shear undone, as
  `world.gdshader` does), in its rings by the distance in the world; the leaves let `LEAF_THROUGH` (0.3) of it through
  to what of the crown is turned away from it (by the pictures' rule the whole crown in reach was lit as if it faced
  the light, a flat disc over the wood; by its normals alone only the bits turned to the light, a dark wood round a
  fire). The normal goes to `light()` in `lamp_gain` (view space, its z's sign in the gain's), so the shader keeps
  its 11 varyings. What comes down from a 3D crown (the rain's drops, falling leaves, an eclipse's suns) goes by its rings (`TreeVolumes.crown_rings`: how far it
  reaches round the trunk at each `RING_STEP` of height, from its clumps, fronds and core, a willow's bunches as they
  hang from their anchors and a palm's leaves, made the first time asked for): a 3D crown is not where its cells are (the oak's a unit
  lower, the maple's wider and higher). Its shadows are a lighter mesh (`TreeVolumes.build_pair`: one surface of the looks' `shade`, which
  `tools/art/trees/src/export_shade.py` adds to each look of a `volume.yaml` after `export_p3d.py` and `export_bush.py`:
  the crown's cards kept for the leafy edge, its dark core laid again as a coarse star of 8 x 5 quads a piece (4 x 2 a lump of a crown of more than four, 6 x 4
  for a small lump) reaching as far as the core and the cards do, the wood's tubes of 6 sides or more with half as
  many, every two stretches of a tube one, and the tubes inside the star or under the ground left out: about half the
  quads, 2026-12-02; a palm's crown and the pine's tufts kept whole, stumps and pieces cast their own mesh) on
  a second node (`LAYER_SUN_CASTER`) drawn by the `CASTER` copy (`TreeVolumes.caster`), its corners sunk along the light
  to the far side of the crown's spheroid (at most `SINK_SHARE` of their height, and never under `DRIFT_KEEP` over the
  foot while snowdrifts lie), so a crown takes the other trees' shadows but not its own (in one the shaded side's tone, its blue, as much darker than the lit tone as half way, `SHADOW_SHARE`, from how much darker it is by itself to how much darker the grass is in a shadow, `ground_share`: the shaded tone alone drew the shadows on crowns twice as dark as the ground's, 0.33 of the lit brightness against 0.6; user 2026-12-13); the wood a pixel thinner
  (`SHADE_THIN`, at most half its radius), as the map's filter widens a shadow's edge about that much. A third node on `LAYER_TREE_CASTER` alone holds the same copy cut to the quads that reach
  under `TreeVolumes.LOW_CUT` (2.5) over the foot (a look's `low`, about a third of them): a fire's, a torch's or a lamp's real shadow falls
  from it («mixed» and «real», `Effects.pick_shadow_fires`; `Sky.SUN_CASTERS` leaves the layer out). The whole crown
  shaded six times, once a face of the cube, was ~145k of a fire's ~320k primitives on a Mali-G76 phone (2026-12-10). There the copy takes the light's way from where the light
  stands (a perspective face of its cube map, `toward_light`), sinks nothing (that shadow lights only the ground, the snowdrifts and the
  things, `PixelView.real_shadow`) and lays what stands higher than the light at its height (`OMNI_ROOF`): its shadow
  goes up, onto nothing, so by a campfire only the trunk, the roots, the low boughs and the bushes throw one. «Деревья: лёгкие» (Settings `light_trees`,
  on by default and in every preset, «высокое» too (user 2026-12-11; «подробные» only by hand), `TreeVolumes.set_light`): a tree in leaf draws its
  wood from that `shade` copy's wood, the crown hiding the coarser limbs (a bare tree keeps its whole wood), and no tree has
  the outline pass (the wood's material's next pass, kept aside for when the setting goes back): the wood is drawn whole,
  as wide as with its outline (`whole_wood`, user 2026-12-11), and its own pass draws a palm's spikes and a ball of
  snow's edge, which the outline pass alone drew. A forest's trees on a phone screen
  133k → 66k primitives (xvfb, 2026-12-11: the wood and its outline were two thirds of them; a Mali-G76 pays about 0.1 ms
  per 1k); the chunks' trees are drawn again a chunk a frame on a change (`refresh_trees`). The spheroid (a look's `reach`) must hold the whole crown: a spruce's lowest tiers left
  outside one about the cone's middle took their own crown's shadow and went dark, so a cone's has its middle at the
  lowest fronds' level, and a pine's reaches every tuft. The export lays a cone's tiers (the spruce's, the fir's, the
  larch's) evenly (`_even_tiers`: gaps within 12 % of the even one, radii narrowing evenly by the height within 4 %,
  each narrower than the one under it): the spruce mockup's 2nd and 3rd tiers widened to the lowest one's width over a
  narrow 4th read as a missing tier, its place in shade. A dense wood's chunk is ~10–13 thousand corners of oaks and
  spruces, up to ~22 thousand in a pine wood (a thick pine is 1163 quads, a thick spruce 658, a thick maple ~1100, a
  thick ceiba ~1200–1280, the other broadleaf species 370–670, a thick willow 865, a thick feather palm 986, a thick fan
  palm 462), 1–3.4 ms to build on a PC (the pictures' ~0.2 ms); a pine wood or a taiga in view is ~1.15 million
  corners, ~80 MB. The 21 species' `volume.yaml` are ~35 MB of text (~7 MB of it their winters); an exported game
  takes them parsed from `content_cache.bin` by their paths without reading the text (`Content.built_parsed`).
  The young tree (`Growth.place_young`, a sapling grown) of every species but the dead tree has 3D looks too, one a
  variant (`volume.yaml`'s last block `young`, `export_p3d.py --young`: the species' recipe at size 0.16, its crown
  higher over the ground than the grown tree's scaled down, so its stem shows, the stem kept down to 0.3 px of radius
  and its trunk and roots `YOUNG_STEM` (2) times as wide as the mockup draws them (the user's ask of 2026-11-29: only
  their corners, the radius the shader lights and outlines them by kept, so a thin stem shows no outline or rim);
  the willow's bell raised on its stem the same way, `willow_up`; a palm at 0.25, its own trunk and leaves whole: at
  0.16 it came out smaller than its sapling's shoot, the user's pick 1А; its trunk not widened, a thick tube lit and
  outlined by its own radius already, the user's pick);
  `TreeVolumes.young` draws one where `Growth.young_look` finds it, and the trunk
  mesher and Foliage leave its stem and crown out (`Trunks.young_3d`, `young_drawn`; they draw a young tree of a
  species without young looks, a mod's, in leaf clusters). So has its sapling (the
  sprout, the shoot and, since decision 451, two small trees between it and the young one, `Plants.stage`; `volume.yaml`'s block `sapling`, `export_p3d.py --sapling`, the approved
  `p3d_sapling.py` mockup, the willow's and the palms' `p3d_young_willow_palms.py`): a stem and twigs as tubes, a
  broadleaf's leaves one by one (each a clump card of a module
  holding one leaf, the leaf rows under the style's 8 modules in the codes, the clump's bits `LEAF_BIT` 256 x (1 + its
  row) + its place, past every flag a clump takes; the shader turns the leaf's way, packed in its word, with the tree
  and mirrors the drawing where the way has turned to the other side of the screen, and lifts no leaf nor curves its
  light), a conifer's leader and whorls of short fronds (the pine's caps lit as balls), the willow's twig arches hung
  with bunches of one strand (its small drawings, `WILLOW_SMALL`, the top one capped: the user's pick 2А; their backing
  all down), a palm's young leaves from the ground as strips of its grown leaves' kind, with no wood (`TreeVolumes._look`
  takes a look with no tubes); `TreeVolumes.build` lays one
  on each bed of the chunk holding a sapling not grown a young tree yet (`TreeVolumes.sapling_look`, the species
  `Growth.sapling_tree`), through the year as its tree but with no winter's wood and no cap of snow on its dry leaves,
  and Foliage leaves its picture out (`Trunks.sapling_3d`, `sapling_drawn`). The two small trees (stages 2 and 3) are
  grown as the young tree is, lower and thinner, and have its shade and winter wood. The great tree (`Growth.GREAT_SIZE`,
  1.45 of the thick one, 20 logs high at most) has one look a species, which `TreeLooks.twins` lays for the other
  variant too (`twin`, no surfaces of its own); all three sizes are written by `tools/art/trees/src/grow_sizes.py`. The
  contact shadow takes no trunk thicker than `WoodShade.MOST_R`. Each tree grows its own
  height (`Growth.own_scale`: its look x 0.85 .. 1.15 by its column in 15 steps, the user's pick 3Б, 2026-11-29): `build` lays its
  corners that much farther from its foot (its normals only turned) and tells the shader the step beside the turn in
  COLOR's alpha, and the shader grows with it what CUSTOM keeps in the look's sizes (a corner's height over the foot,
  a tube's radius and its bark's rows along it, an oak clump's curvature and a broadleaf clump's distance from its
  lump's middle, a frond's scale, a pine tuft's ellipse and its umbrella's middle, a willow bunch's void depth, the
  spheroid, never smaller), while
  a leaf keeps its pixels; `crown_rings` gives the look's rings grown as much. The crown's cells
  and the trunk's rings the server grows and holds a body off by are the 3D look's (look.yaml, fitted by
  `tools/tree_fit.gd`) grown as much (`Growth._offsets`, `rings_at`), its stump's too. The shots that set the 3D trees against their mockups (`young-`,
  `young-…-p<stage>` for the saplings, `pics-`, `wood-…-x`) leave the own heights out (`TreeVolumes.own_heights`).
  The 3D trees go through the year as their pictures (`shaders/tree_seasons.gdshaderinc`, approved by the
  user 2026-11-29; the library's `plan/design/trees-requirements.md`, «Сезоны»): a tree does what the pictures'
  `Foliage.year_kind` picks for its column (`TreeVolumes.year_of`: evergreen, going bare, keeping dry leaves, dead, of
  the hot zones), told the shader in COLOR's green (the drawing + 16 x it). In autumn the leaves turn (a species with
  an `autumn` colour in its look.yaml, a bush with one in its ramp, `export_bush.AUTUMN`: its leaves' middle step
  turns that colour, the other steps as much, `AUTUMN_AT` / `BUSH_AUTUMN_AT` in its ramp row, as far as the season's
  `foliage_tint` has gone from summer's to autumn's; the others the shared tint) and a tree going
  bare loses its crown's cards (clumps, fronds, a willow's bunches) from the outside in, by their quarter of the crown
  (`TreeVolumes.ranked`: `RANK_UNIT` x it in the leaf word) and their own random, the pictures' share to the power 1.5
  (the cards lie several deep; a willow's, one deep, keep the pictures' share, each by its own random over most of its
  rank), the dark core shrinking ahead of them. While the leaves go (`Sky.leaf_amount` under `BARE_UNDER`, 0.995:
  `TreeVolumes.set_leaves` sets `stage`, and the chunks' trees are drawn again on a change) a tree going bare
  draws its look's winter with the wood (`volume.yaml`'s `winter_*` from `tools/art/trees/src/p3d_seasons.py`:
  the wood the crown hid, twigs grown toward its clumps as many as the picture's as camera-facing ribbons, a willow's
  hanging twigs, the larch's drooping branches); once they are gone (under
  `GONE_UNDER`, 0.551) its crown is left out and it has no `crown_rings`. A tree keeping its dry
  leaves turns them to its dry ramp's steps, a step darker, under caps of snow on each module's or bunch's top (a
  module's columns' first leaf row and its leaf width in the atlas row `tops_at`; the caps 0.6 as deep as the pictures':
  the 3D crown shows the top of every clump). The evergreens' fronds take snow from their upper edge, a pine's tufts on
  their needle groups; the wood on what of it faces up, a bare tree's limbs a pixel thicker there
  (`LIMB_LIFT`). A bare tree's twigs stand under rime near the snow's own tones (`RIME`), and over them lies snow in big
  soft patches, one field in the whole crown (`twig_snow`, about 11 px a patch, up to 3 px over a twig) and not a line
  on each twig: a dark and a white stripe a twig rippled in a dense wood (user 2026-12-26; till then balls of snow lay
  on the twigs, as the pictures had). It grows with the snow cover and costs no geometry. A bare bush's twigs lie
  under smaller patches of the same field (`BUSH_PATCH`, about 4 px) and stay dark between them: under rime a bush was
  lost on the white ground. (The winter's wood is a tube of bit 128, a twig drawn as a ribbon facing the camera bit 64.)
  A falling tree's own copy is of its year and stage too
  (`TreeVolumes.falling_mesh`: `crown_now`, `winter_now`, as `build`). The hot zones' trees and the palms take no snow and keep their colours. In
  spring the blossom comes as the pictures' (its ramp's steps, crosses of flowers) and goes by `Sky.BLOSSOM_END` of
  it. A fruit tree (look.yaml's `fruit` colours, up to `FRUIT_SHADES`, from `FRUIT_AT`; `fruit_size` 2–4 px, 4 a
  ball with a lit rim and a shaded one; `fruit_share` how thick it hangs; `fruit_pairs` for cherries) hangs its fruit
  on the crown's clumps: `TreeVolumes._fruits` lays a card for each (a pair: one) at places in the clumps' planes at
  least `FRUIT_APART / sqrt(fruit_share)` px apart (tried `FRUIT_TRIES` times a clump in a random order, one layout a
  look), its corners at its clump's root, so it sways, turns and falls with the clump; the shader draws it
  `FRUIT_LIFT` px nearer the camera than the clump's leaves where its place (`fruit_off`) comes on the screen, whole
  pixels off the clump card's middle, so it stays put on the crown as the camera turns, lies whole on the leaves round
  it and goes behind them bit by bit as the crown turns it away (out past `FRUIT_HIDDEN`). Until 2026-12-15 fruit
  was a pattern on the screen round the tree's foot, drawn on whichever leaf card was nearest: it slid over the
  turning crown and flickered. One with `fruit_unripe` colours (the apple) sets them green as the blossom goes and ripens them to its colours by the
  end of summer (`Trees.fruit_ripeness`, `Sky.fruit_ripe`: x how ripe, each fruit `FRUIT_SPREAD` ahead or behind, in
  `FRUIT_STAGES`; y how much hangs); others show theirs as the berries (`berry_amount`). Once hands (or its own
  fall, `Storms`) have taken as many as its season gives (`TreeVolumes.fruit_picked`, the server's `tree_fruits`) it
  is drawn with none (`TreeVolumes._fruit_quads`: no fruit cards on a tree marked `PICKED`). A species with
  `winter_fruit` (the rowan, backlog 2д.4) keeps that share of its fruit cards on its bare crown in winter
  (`TreeVolumes._winter_fruit`: the cards whose own random is under it, laid as `winter_berries` with year
  `YEAR_BERRIES` while the crown is not drawn; the shader shows them all till picked); `fruit_picked` counts by
  `Bushes.ripe_share` of the season Sky gives (`set_fruit`). On a PC a bare winter tree is
  1.3–1.9 times its summer's quads (a larch 2.4), one in autumn up to ~2 (its cards and its winter's wood together).
  Stumps, pieces of wood and the fall in 3D: `export_p3d.py` cuts each look's tubes where `look.yaml`'s stumps of its
  size stand (`p3d_wood.py`: `stump`, its top at the picture's `top`; a palm's trunk by `palm_stump`), so
  `volume.yaml` has a stump a look (`stumps`, its `cut` over the foot) and three pieces (`pieces`: `log`, `fallen`
  with its limbs laid on the ground, `broken` with sprouts on its stump: a willow's its own small bunches, a palm's a
  seedling of young leaves on the ground by its foot), each a look with its own `box`; a palm's wood keeps its scales
  (bit 16) and its fibres and stalks are spikes in the outline's tone. A cut, a log's end and a break are a face (kind 5): one quad over its disc with its drawing under
  the bark maps in `codes` (rings, sapwood, rim; the caster casts only the disc). A piece's wood (tube bit 32) has no
  darker rim, which along a lying trunk's top read as a black stripe beside the outline (the user, 2026-11-29); its
  twigs keep an outline as the dead tree's (bit 4); a root is bit 8. In winter (`snow_amount` from `STUMP_WINTER`, 0.3,
  all at once, as the pictures' winter row; none in the hot zones) a stump's cut and a broken trunk's break hold a
  cushion of snow and a log's and a fallen trunk's wood a layer of it, by the pictures' rules
  (`tree_seasons.gdshaderinc`): a cushion is a card a face of the wood's cuts facing up (`TreeVolumes._cushions`: a
  clump of bit 32, 64 more on a break, its corners at the face's middle, its normal the face's, after the wood) drawn
  with the wood, the shader finding over each pixel the nearest of `stump23.snow_layer`'s columns (`cushion_hit`: its
  thickness 0.14 x the cut's radius, its edge rounded, its outline wobbling, up to three bumps, its foot reaching 0.7 px
  over the near rim and rising with a break), its rim the soft outline; a piece's tube is thickened where its normal is
  up (`layer_t`, `logs23.snow_pass`), its edge against the bark the soft outline too. On a PC a cushion's pixel takes up
  to ~150 samples of its thickness (a few hundred pixels a stump). `TreeVolumes.look_at` gives a column its standing
  tree, young tree, stump or piece; a stump grows its tree's own height, a piece lies as its look is. A felled 3D tree
  falls as its own copy (`TreeHits.fall`, `TreeVolumes.falling_mesh`: COLOR's alpha + `FALLING` 128, over the turn
  and the own step) that the shader turns over the stump's cut (`falls` y, the cut grown as the tree) on one clock with
  its crown (`fall_angle`, `fall_q` undoing it for a clump's map and a face's facing); its wood over the cut but its
  roots, its chunk keeping the part under it until rebuilt with the stump (`CUT_ROOM`); the crown crushed on the ground
  (`CRUSH_LOW`, `CRUSH_HEAP`, `CRUSH_SPREAD`: what falls under the foot's level + 0.7 is pressed into a heap and pushed
  aside from the trunk); it fades out lying, its shadow going once half faded. At most 16 fall at once
  (`TreeHits.FALLS`, a wood in a meteorite's blow; of those only the ones on the picture); more simply vanish. Shots: `stumps-g<n>[-f<frames>-v<way>-a<first>-n<rows>]`,
  `pieces-g<n>-k<kind>` (`tools/shot.gd`).
  The bushes in 3D (the mockup the user approved, answer 2А; the library's `plan/design/trees-requirements.md`):
  a bush whose `bushes.yaml` record names a `volume` (`content/plants/<bush>/bush/volume.yaml`, written by
  `tools/art/trees/src/export_bush.py`) is drawn by `TreeVolumes` as a small tree, and Foliage
  leaves its leaf cards and shadow disc out (`Foliage.bushes_3d`). `TreeVolumes._bushes` reads its two looks (one a
  variant, `Growth.variant_of`) into `bush_looks`, its drawings into the codes atlas as a species' (a leafy bush's clump
  drawings a set of modules of its own, the juniper's frond a frond drawing) and its colours as a row under the tops
  (`bush_ramps_y`, after the species' ramps: its leaves' 7 steps, its bark's 4, its berries'; COLOR.r 128 + the row); `build` lays each bush of
  the chunk on the ground under its middle (`Foliage.bush_foot`), turned as its column (`Growth.turn_of`), a picked
  one's year + `PICKED` (COLOR.g + 128). A leafy bush's clump (raspberry, currant, rosehip, blueberry, shrub) is one of
  16 drawings cut from its tree leaf style (LEAF_BIT x (1 + its row) + its place), lit as a broadleaf's by its lump's
  map, lifted as the mockup's; one of `BERRY_BIT` shows the same drawing with berries (16 modules on) while they are
  ripe (`berry_amount`, by its own random) and the bush is not picked, a berry's pixel role 3 in the drawing (shine,
  middle, shade, a step darker on the bush's shaded side, not tinted by the season). A bush with `winter_fruit` (rose
  hip, guelder rose: backlog 2д.4) keeps that share of its berried clumps on its bare twigs in winter
  (`TreeVolumes._winter_clumps`, laid as `winter_berries` with year `YEAR_BERRIES` while its crown is gone): the
  shader draws such a clump's berry pixels alone (the rest discarded) till the bush is picked. The guelder rose's
  berries hang in bunches (`p3d_bush.BUNCH`, a bush's `bunch`). The juniper's fronds are tufts lit
  by one ball over the whole bush (as the pine's), its own light a step up (its ramp keeps none under step 2), one
  berry of 2 x 2 px on a frond of `BERRY_BIT` on its rachis, a dark dome behind by the fronds' bands. A bush going bare
  loses its clumps in autumn as a tree its cards; its wood once the leaves go is the mockup's bare twigs: outlined down
  to `BUSH_THICK` (0.45 px), thinner twigs dark lines a step lighter on the edge toward the sun on the screen
  (`p3d_bush.bare_twigs`), and once the snow comes patches of it (`BUSH_SNOW`, up to `BUSH_LIFT` px thicker there), no geometry; the evergreen juniper keeps its fronds, small caps of snow on its top
  (`BUSH_TUFT_DEEP`, `BUSH_TUFT_REACH`; the mockup has none). A bush's leaf steps under `BUSH_FILL_TOP` (its clumps', fronds', dark
  dome's) come up by `BUSH_FILL` half a step, and by `BUSH_FILL_OVERCAST` more as `overcast()` closes the sky (`bush_fill`;
  user 2026-12-08: bushes read as black blots on the grass under clouds). A bush takes no shadow of its own, as a crown, though
  it is too low for its casters to sink to its spheroid's far side (`SINK_SHARE`): by day its leaves read the sun's
  shadow where they would stand on the plane touching the spheroid on the side toward the sun (read at `VERTEX`,
  drawn at `POSITION`, as the pictures' `CROWN_LEAN` was), so a tree over it still shades it. The codes atlas
  is laid out 2048 wide (`ATLAS_W`) to stay under 2048 high with the bushes. A leafy bush's lumps stand on the ground
  (`p3d_bush.grounded`: let down by half the lowest one's gap, each one's lower half reaching under the ground), so no
  stems show under its leaves with the camera tilted low (the user, 2026-12-05); its stems show only once it is bare.
  A bush clears round the player as a low thing (`low_through` in common.gdshaderinc: only over the player's figure and
  just in front of them), not in a crown's wide window. Walked through, it sways and sheds a leaf, drops or snow
  (`BushBrush`, [camera-effects](../rendering/camera-effects.md)). Shot:
  `bushes[-v<variant>][-t<turn>][-c<camera>][-h<time>][-s<season>][-w<snow>][-p][-n][-e][-l<low>][-k<steep>][-y<step>]`
  (the row of all bushes, `FOOT` lines for setting them against `p3d_bush.py`'s frames; `-y` puts the player at the
  shrub, (n - 20) / 10 units south of its foot, with the window on; `-m<n>` walks north through it, n frames, `-d<n>`
  puts the player (n - 20) / 10 units west of it walking east, `-r` rain).
- **Crowns do not stand in one another** (decision 455, 2027-01-02; how three rules share the work): the woods of new
  land are planted a quarter thinner ([world-generation.md](../world-generation.md), `WorldGen._crowded`); each crown
  makes room for its neighbours (`src/client/world/crown_room.gd`); what still overlaps on the screen is one tree
  wholly before the other. *Making room*: `TreeVolumes.limits_at` asks the crowns within twice `CrownRoom.REACH` (10 cells), and
  where two would meet at a height each is drawn in to the plane between them, `GAP` apart, a wider one taking more of the
  way (`WIDER`), no side under `LEAST` of its own reach. `CrownRoom.press` moves a clump or a bunch whole, shortens a frond, and moves
  the wood's corners; palms are left as they are. Only what is drawn in colour changes, in every world: the shadow, the crown's cells, its rings and its
  trunk stay whole, a falling tree keeps the shape it stood in (`falling_mesh`'s `limits`), and a tree that came or went has the trees
  of the chunks beside it drawn again (`ChunkStreamer._apply_trees`). *One before the other*: the vertex shader takes a
  tree's depth most of the way (`FLAT`, behind the trunk `FLAT_BEHIND`) along the view's ray to the upright plane through its
  trunk, less near its ground (`FLAT_FROM`, `FLAT_KEEP`), else its roots and low boughs go under the land; nothing moves on the
  screen. A perspective view, bushes, a falling tree and lying wood keep their depth. Behind the trunk it is less, or
  the far boughs come over whoever stands behind the tree. Test `crown_room_test`.
- `src/client/world/edge_haze.gd`, `shaders/edge_fog.gdshader` — the fog above unbuilt chunks (see above). The fog marks 4
  in the stencil, as the wood does, so the wood's outline (drawn after everything opaque, over the fog's plane) is not
  drawn over it: the trees' contours showed through it (the user, 2026-12-04).
- `src/client/world/mesh_buffers.gd` — growing vertex buffers; `drifts.gd` — snowdrifts drawn (on `LAYER_GROUND`, so a
  fire's real shadow lights them as the ground; their height by the snow, `drift_size` in common.gdshaderinc; where they
  lie is `src/shared/world/drifts.gd`'s, which the bodies stand on too, `docs/systems/character/body.md`; this one makes
  the mound's mesh and snaps the mounds to the pixel grid), built with a chunk's
  plants a band of rows a part (`Foliage.finish_part` 1..`Drifts.BANDS`, `build_band`) only while snow lies or falls
  (`ChunkStreamer.drifts_on`); a chunk built without them (`_no_drifts`) gets them when snow comes, a band a paint
  (the paint queue's item 4, `_paint_drifts`, REND-101): mounds on open level ground; banks along the open foot of a full block a level or
  more high (`_walls`: a wall, a cliff, a step; one column in `WALL_SPARSITY`, half sunk in the wall, as long as the
  wall runs, the biggest on its lee east of it, the prevailing wind being from the west, `WALL_SIZE`); a collar round
  each tree's trunk on level open ground, drawn out to its lee (`_trunks`); `tracks.gd` —
  footprints, kept in a map of the ground round the player (`print_map`, repeating every `Tracks.MAP` texels) that
  the ground's shaders read through `footprint()` before the light and the fog, so a fog hides a print as it hides
  the ground; prints on a floor under a built roof (not a cave's, `Tracks.CAVE_ROOF`) are dry and short, about two seconds whatever their kind (b `Tracks.SHORT`, `SHORT_LIFE`; `PRINT_SHORT` in ground.gdshaderinc); prints in snow and on ice age on a clock of their own (`snow_elapsed`, `print_snow_now`) that runs
  `1 + Tracks.FILL × Clock.snowing` times faster, so falling snow fills them in; a print in snow has a rim of
  snow round it (`Tracks._rim`, b of its texels: a soft blue line, lit on its south side, `PRINT_RIM`); a print in the
  sand of a beach the surf runs up carries how far up from the waterline it lies (b `Tracks.WASH` + `WASH_STEP` a cell,
  from the surf sheet's corners, `WaterMesher.swash_map` of its column, kept in `Tracks._beach`), and `print_washed`
  in ground.gdshaderinc fades it by the waves of `surf_wave` that ran past it since it was made, each taking
  `PRINT_WASH_BITE` of what was left as its front goes over (gone in two to four waves); a jump leaves both its ends
  (`Tracks.land`, whose feet are where: `footfalls.gd`, [body.md](../character/body.md)): one who stood pushes off with
  both feet, a runner with the one they ran on, and both come down in a shallow bowl with clods flung round it, the wider the
  higher the fall, up to one that hurts (`landing_mark.gd`, the user's pick of 2026-12-25; its edge and clods go by the
  place). What a texel of that mark is stands in its b (`Tracks.LAND` + a part, `PRINT_LAND` in ground.gdshaderinc: a
  hollow's far wall in the dark, its near lip in the light, the line, the bowl's floor), in snow a rim's codes; on turf only
  a soft tone; where nothing gives (ice, a cave's dust, a house's floor, the surf's sand) the soles alone, as ordinary
  prints there; it stops at the edge of stone, planks and open water, whose bed takes no prints at all; the grass is laid
  aside all round (`Trample.press`); wood chips
  lie in the same map (`Tracks.chips`: b 1..5 sixteenths, 1 a bare texel of their patch, 2..5 a chip's tone,
  `CHIP_TONES` in ground.gdshaderinc), stamped on a clock of the game's days (`print_chip_now`, `Tracks.CHIP_STEPS` a
  day): `ground_print` in world.gdshader draws them in the ground's place, darkening over `CHIP_DAYS` until they
  fade out, `grass.gdshader` drops the tufts rooted on them (`chipped`), and a foot leaves them as they lie; they are
  kept in `Tracks._chips` apart from the map, so a patch the window comes back to is laid again (lost with the
  game's restart, the client's alone); every stride that leaves a print (the player's, the other players', the beasts') also treads the grass
  in `trample.gd` (`trample_map`, a quarter-unit texel: when, which way, how hard, the level), which `grass.gdshader`
  reads through `trodden()` to lay the tufts and the mods' plants over and lower; they stand up again over
  `Trample.LIFE` seconds. On the water (swimming or in a vessel) `MainFrame._part_water` stamps the same map with
  `Trample.part` every `PART_STEP` moved, a lane pushed straight aside: the water lilies drift apart before the player
  (up to `PART_TEXELS` in `trample.gdshaderinc`), gliding out over `PART_IN` and back by `LIFE`, easing at both ends (`Trample.parted`); a pad passed again goes on from where it is (its stamp set back, the clock counts `TICKS` a second). A floating lantern reads the same map at its place (`Trample.parted_at`, the CPU twin of `trodden(p, true)`) and glides aside with its flame as far as a lily (`GardenDecor.FLOAT_PART`). Under this map the same picture holds the ways parted through the fog (`fog_ways.gd`, [camera-effects.md](../rendering/camera-effects.md)). Both maps go to the renderer the frame a new print or trodden patch is laid (at most every
  `Tracks.SOON` seconds), so a print never lags the foot; clearing old ones waits for `FLUSH`; the trails a hunter reads lie
  in both maps too, on no clock ([wildlife/trails.md](../wildlife/trails.md)); `roof_map.gd` — the roof map for shaders (wrapped through `RoofMap.WRAP`; g is `CROWN` under a crown plus `NO_PUDDLE` on a top that drains or slopes and `SLOPED` on a sloping top, `top_bits`) and beside it the map of
  the columns' biomes (`biome_map`: r the biome, g the column's `Chunk.frost`, the snow of the heights it lets lie) with the multipliers of the materials' colour by biomes (the last layers of `land_layers`,
  from the biomes' `tints`; its alpha at grass the kind of the land's marks), and a coarse map of the land's height for the ground fog (`ground_low`: a texel per
  `RoofMap.LOW`² columns, the top three quarters of the way up their tops, so a pit or a trunk does not move it;
  `fog_at` in `common.gdshaderinc` measures low places by it and lays the fog's layer over the higher of it and the
  ground, so pits fill with fog and a hill's edge draws no straight seams). The same texture's g, b, a hold the colour
  of the water there (`RoofMap._water_tints`, read by `water_tint` in `water.gdshader`): the mean over the block's water
  columns of their biome's water tint times their body's (`SEA_TINT` for `WorldData.SEA_WATER`, `RIVER_TINT` for
  `WorldData.RIVER_WATER`, which the generator sets on rivers and canyon floors, `LAKE_TINT` else) and a slow noise
  (`VARY_*`) that shades one lake from the next; filtered between texels, so a river's mouth runs into the sea's colour
  over a few cells.
