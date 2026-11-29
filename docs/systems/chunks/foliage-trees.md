# Foliage, tree sprites, edge haze

Part of [Chunks on screen](../chunks.md). Grass, plants and crowns, standing trees, the fog at the edge, buffers.

- `src/client/world/foliage.gd` — the chunk's grass, plants and crowns as a MultiMesh, also by column. Along
  the foot of a pictured tree or stump standing on grass (`_foot_grass`) a row of tufts, now and then a
  mushroom, covers the picture's lower edge: as wide as the roots drawn (look.yaml `foot`, `FOOT_SIDE` more),
  `FOOT_STEP` pixels apart; each stands on the tree's axis and carries its place in its 4th custom float
  (`FOOT_MARK`), and `grass.gdshader` puts it aside and a few pixels in front of the foot in the camera's
  view, so the row is in front from every side the camera turns to. Its fog is taken `FOG_AHEAD` in front of
  the tree, as the tree's own (`fog_root`): on the axis `fog_at` takes the trunk's column top for ground, and the
  row stood bright over a fog.
- Stumps and the fall (trees PR 5): a felled pictured tree always leaves its foot's log (`Felling.fell`; struck
  again, `Felling.uproot` takes it for one log in half the blows), drawn by `TreeSprites` as a picture too
  (`Growth.stump_look`; TreeLooks `stumps`, `stump_frames`, `wood`: the approved stump at 3 sizes, 8 turns, summer
  and winter with snow on the cut; instance colour alpha `STUMP` / `STUMP_SNOW`, `tree.gdshader` `stump_colour`:
  bark as the trees', cut wood, snow and its outline 3 bits a sun); the chunk mesher leaves its log cell undrawn.
  A standing tree that is a stump after a chunk's rebuild falls (`TreeHits.fall`, `tree.gdshader` `falls`): it
  turns over about the stump's top away from the last blow in a second, bounces and fades out, its own MultiMesh
  of `1 + 2 *` modules instances (colour blue + `FALL_MINE`; the chunk's copy at the same foot until rebuilt is
  left out). It is drawn by the falling trees' copy of `tree.gdshader` (`main.tree_fall_mat`,
  `TreeSprites.falling`: the code with `FALLING` defined, built ahead by `ShaderWarmup`); the felling's code
  below is under `#ifdef FALLING`, so the chunks' trees draw without it: in their shader too, the Adreno 840
  (Android, Vulkan) drew no tree at all, standing or falling, though the shadows were there (v0.5.912 to
  v0.5.919: the shader took 30 varying slots there, of 28), and the copy alone drew nothing either (v0.5.926 to
  v0.5.929) till its own varyings were packed into one (`fall_tile`) and its sway left out (`tools/lint.py`
  `MAX_VARYINGS`, [pitfalls](../rendering/pitfalls.md)). The crown's module search (576 steps a vertex) is one loop counted in whole
  numbers, its length from a uniform (`FALL_SEARCH`, `fall_count`), which a compiler does not unroll. Instance 0
  draws the trunk and limbs (not leaves) turned on the screen in whole pixels (`INSTANCE_ID > 0` are the modules:
  `(0 - 1) / 2` is 0 on a GPU, so no trunk fell from v0.5.912 to v0.5.929): each pixel
  finds its texel by three shears (Paeth) and whole quarters undone, then the rows' squash (`fall_turn`,
  `fall_shear`, `FALL_ROOM`). The leaves fall as modules (the user's ask): pieces `FALL_MODULE` apart (`FALL_SHAPE`:
  squares, bricks or clumps, the user's pick clumps of 24; `fall_owner` gives a texel's module, edges jagged by
  `FALL_JAG`), each a billboard
  never turned nor resized that hangs on at the middle of its own leaves (found in the vertex from the frames, so a
  module the crown's edge cuts does not hang off), that point turned with the tree and kept on the ground: in each
  row of modules the first down stays on the ground's line, the next rest on it (`FALL_PILE`); each module falls on
  its own clock, up to `FALL_LAG / 2` before or after the trunk (`fall_angle` is `TreeHits.fall_at` again: keep the
  two alike; the fall's seconds come in `fall_ways` z), so they do not land all at once; lying, a module reaches
  back toward the stump no further than its lowest leaves came down along their arc and clears the stump's side
  (`FALL_CLEAR`, the stump's half width from the picture's foot row): a billboard stands up, so it is carried on
  the way it falls as it comes down, and its ring draws nothing further back (the user's ask: the crown lies only
  the way it fell, from where its bottom comes down); empty modules are
  not drawn; each module's ring (`FALL_OVERLAP`, drawn `FALL_RING_BACK` behind) fills the gaps as they move apart;
  lower on the screen is in front (`FALL_ORDER`). Its shadow is its first instance drawn again into the shadow maps
  only (a child sharing its MultiMesh, `tree_shadow.gdshader` with the same `falls` uniforms): the tree's whole
  picture standing across the light as a standing tree's, turned over about the stump's top as the tree is, kept
  over the ground and fading as it fades; the modules and the rows under the cut cast none (the stump casts its
  own), nor does the chunk's copy at the same foot. The wood it leaves (`Props.show_drops`) waits until it lands
  (`TreeHits.landing`, `DROPS_HOLD_MS` at most). A struck tree sheds leaves of its own shape and colours (`TreeHits.LEAF_SHAPES`,
  `particle.gdshader` `frames`/`rows`).
- Pieces of wood lying in the woods (`Growth.piece_look`): drawn as the stumps, instance colour alpha
  `TreeSprites.PIECE`; each of a piece's 16 views (8 turns, summer and winter) is cropped to itself (a fallen trunk
  seen end on is narrow), so its instance's custom data points to its table of views in the frames atlas (two
  texels a view: place; w, h, anchor) that `tree.gdshader` and `tree_shadow.gdshader` read in the vertex; a sprout's
  leaves are alpha 7 (the leaves' ramp). Its shadow is the camera's view of it laid flat over where it lies (`PIECE_HIGH` over the ground, a row a texel deep), and it takes no sun's shadow itself. The kinds'
  rows of views are packed one by one under the stumps; the frames atlas is then 4064 x 3852 (under 4096).
- `src/client/world/tree_sprites.gd`, `shaders/tree.gdshader` — standing trees of species drawn as pictures
  (`Growth.standing_look`): one upright picture per tree in the chunk's `trees` MultiMesh (the last of the
  plant parts), the frame of the side the camera rests at plus the tree's own turn, from one atlas of all
  such species (`setup` at the start; frames RGBA8 hold the leaf's normal, angle and bits or the bark's
  step under 8 suns of the day, their alpha what the texel is (`frame_code`: the codes under 128 stored 64 higher,
  as the import's `fix_alpha_border` gives a texel under alpha 20 a leaf's colour), the bare tree LA8 for autumn
  and winter with its twigs; under the frames a ramp
  row a species from `ramps_at`, its colours and where its snow lies, one texture unit less); lit by the sun in the shader as the
  approved drawing (bundles by normal, leaves by facing), the sun where it stands in the world seen from the side
  shown (turning the camera turns the lit side; looking toward the sun, the crown is in its shade and the bark is
  drawn a step darker, `wood_colour`). The bark is drawn with halftones and an even outline, worked out from a texel's
  four neighbours (`bark_look`): a bark texel beside a darker step takes half a step darker; a texel on the
  picture's edge with bark inside it takes one tone all round (`OUTLINE_LOW`, half a step over the darkest),
  whatever the light; a bark texel low on the picture (`BASE_RISE` over the foot) with nothing under it is the
  drawn outline where the tree or stump meets the ground and is not drawn. A standing tree sways in the wind module by
  module (the global `wind`, `SWAY_*`, `sway_texel`: the leaves cut into the falling crown's clumps, `fall_owner`, each
  moving its leaves by whole pixels on its own clock, more the higher; the bark stays), the picture widened by `SWAY_ROOM`;
  shots `wind-trees-breeze`, `wind-trees-storm`). Each picture is drawn up to `DEPTH_TIE` nearer the camera by its
  foot's hash: trees in one row across the screen stand at one depth, and their overlapping crowns would otherwise
  take turns row by row (stripes). The bark also takes the sun's shadow (the shadow map, as the ground: other
  crowns, hills) a bark step darker, never two under its own crown's drawn shade (the bare frame holds the step
  without it, `in_shade`; `sun_as` gives the sun's pass the colour the shaded step would get); the leaves and fronds
  too, as on the crown's shaded side (`leaf_steps`, `frond_steps`; a palm's leaf as the darkest it is drawn at any
  sun; a step darker was hardly seen, 2026-11-27). A crown takes the shadow as a round crown would, not as its flat
  picture through the trunk: by day each point of the picture looks the shadow up as if the picture leaned toward
  the sun by `CROWN_LEAN` of its half width at the top (in proportion to the height, none at the foot), slid back
  along the light to its own depth (Godot reads the sun's shadow at `VERTEX`, the picture is drawn at `POSITION`),
  so a neighbour's shadow climbs a crown higher (at 17:00 it reached only the lowest leaves) and the tree's own
  picture still casts nothing on it; not at night, when the lamps and fires, lighting the same `VERTEX`, are the
  light. A species'
  ramp row says the rule its leaves are lit by
  (`TreeLooks.rule`): the conifers' frames hold fronds instead of bundles (the crown's normal where the frond lies,
  its side axis, its halves, strokes, root third and tip; a pine cap's texels a normal each on the cap's ball),
  lit as the approved conifers (`frond_steps`); the willow's hold the leaves of its hanging strands (the module's
  normal, a strand's place across the module and down the strand, the cap's leaves, the far curtain seen through
  the gaps low in the crown), lit as the approved willow (`hanging_steps`); the palms' hold their leaves' steps
  drawn at the 8 suns, as the bark's (`palm_colour`, half steps, the soft outline half way to the darkest; a palm
  keeps its leaves, so its bare frame under a leaf holds the last two suns, and `TreeSprites` gives it the
  evergreens' year), their trunks' soft outline alpha 3; evergreens take a little of autumn's tint, as their leaf cards do. Autumn takes the leaf bundles from the crown's edge
  inward (each bundle's rank from the edge is in its frame); under half of them left, the bark is drawn from the
  bare tree, without the crown's shade. In winter a species' snow pictures (TreeLooks `snow`, and `snow_dry` for
  the crown of the trees that keep their dry leaves; packed into the `snow` atlas, where each lies from its frames
  in the ramp row) lie over the bare tree or the evergreen crown: a texel's two bytes say whether it is snow, its
  soft outline or a seam and how it is lit (a ball's or a cap's normal, or a frond's two steps), in the snow's
  6 steps (`shaders/tree_pictures.gdshaderinc`); it comes as the snow cover grows (`snow_amount`), a ball or a cap
  from its middle out, a frond's snow from the frond up. A tree
  keeping its dry leaves (`Foliage.KEEPS_LEAVES`) keeps its whole crown in its `dry` ramp under the snow caps; the
  trees of the hot zones (TreeLooks `evergreen`) and the palms keep their summer crown and take no snow. In spring a
  species with a `blossom` ramp blossoms on most of its leaves (`blossom_amount`), crosses of flowers on the lit
  side. Foliage and the trunk mesher leave such trees out;
  young trees and stumps stay theirs. Their ground shadows are the same instances drawn a second time
  (`shaders/tree_shadow.gdshader`, a node sharing the `trees` MultiMesh, shadows only, on
  `PixelView.LAYER_SUN_CASTER`) instead of Foliage's crown discs: each picture stands at its foot turned across
  the way the shadow falls (the shadow of a unit of height lands where `PixelView.light_dir` lays it, the same
  at every camera turn), the frame of the side the light looks at, so the shadow is the tree's own outline:
  the crown (thinning from its edge in autumn by the picture's rule), the trunk from the foot, a bare or dead
  tree's limbs. In the shadow pass it sinks along the light's ray by `SINK` and the most the picture reaches
  behind it across the camera's view (full from a knee row up, never more than `SINK_SHARE` of a point's height):
  its shadow on the ground stays where it falls, but the tree's own picture, standing behind it at any camera turn,
  does not take it (its shade is drawn), while the other trees' bark and leaves do.
- `src/client/world/tree_volumes.gd`, `shaders/tree_volume.gdshader` — the trees drawn in 3D (the pseudo-3D trees, steps
  2 and 4 of the library's `planning/trees-pseudo-3d/plan.md`), the way the game draws its trees since step 6
  (`TreeVolumes.on`, true; tests turn it off with `switch` to compare the pictures): a species whose `look.yaml`
  names a `volume` file (`volume.yaml`, written by `tools/art/trees/src/export_p3d.py` from its approved mockup: the
  oak, the spruce, the fir, the larch, the pine, the broadleaf species from the linden to the mangrove, the dead tree,
  wood alone, the willow and the two palms) is drawn as its tree laid out in 3D instead of its pictures, which
  leave it out (`TreeSprites.build`'s `drawn`; its stumps, pieces and fall are 3D too, below). The files are read
  at the game's start (`use_materials`); the build keeps them parsed with their base64 bytes decoded
  (`TreeVolumes.baked`, `tools/content_cache.gd`: setup ~600 → ~210 ms on a PC). Each look's mesh comes ready (its corners in the tree's
  own frame, 4 a quad, its crown's quads before its wood's): a chunk's trees are those turned by their turn and moved to
  their feet, appended into one mesh of two surfaces, the crowns' and the wood's, with no loop over the corners in
  GDScript (`build`), as a step of its own after the chunk's other parts (the paint queue's item 3,
  `ChunkStreamer._apply_volumes`; turning the switch draws every chunk's trees again a chunk a step, item 4). A corner
  is 68 bytes: its kind and own values (CUSTOM0), the crown's spheroid and the look's leaves (CUSTOM1; floats, see
  [pitfalls](../rendering/pitfalls.md)), the foot in UV2, the species' ramp row, drawing and bark map and the tree's
  turn in COLOR. The shader keeps each quad by its kind: a clump of leaves (a broadleaf's card of a leaf module, facing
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
  the oak's own, one set shared by the species of the style, up to `DRAWINGS` sets and `BARKS` bark maps in the codes
  atlas, its drawings side by side in rows at most `ATLAS_W` wide, the tallest first: in the species' order it passed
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
  limb, a root, its bark read from the species' bark map round and along it, its rim and halftones as the pictures'
  bark; a pine's wood a band darker where its own crown stands between it and the sun, as the mockup shades it: the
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
  `tree.gdshader`); the window round the player, the cut and the fog are the pictures'. A torch, a lantern or a fire
  lights each leaf, frond and tube by its own normal by where it stands in the world (the shear undone, as
  `world.gdshader` does), in its rings by the distance in the world; the leaves let `LEAF_THROUGH` (0.3) of it through
  to what of the crown is turned away from it (by the pictures' rule the whole crown in reach was lit as if it faced
  the light, a flat disc over the wood; by its normals alone only the bits turned to the light, a dark wood round a
  fire). The normal goes to `light()` in `lamp_gain` (view space, its z's sign in the gain's), so the shader keeps
  its 11 varyings. The sun's shafts (`SunRays`) start on a 3D crown's rings (`TreeVolumes.crown_rings`: how far it
  reaches round the trunk at each `RING_STEP` of height, from its clumps, fronds and core, a willow's bunches as they
  hang from their anchors and a palm's leaves, made the first time asked for) and go out of it along the light
  (`_out_of_crown`): a 3D crown is not where its cells are (the oak's a unit
  lower, the maple's wider and higher), and from the middle plane near a crown's top a shaft showed over the leaves in
  front of it. Its shadows are the same mesh on
  a second node (`LAYER_SUN_CASTER`) drawn by the `CASTER` copy (`TreeVolumes.caster`), its corners sunk along the light
  to the far side of the crown's spheroid (at most `SINK_SHARE` of their height), so a crown takes the other trees'
  shadows but not its own. The spheroid (a look's `reach`) must hold the whole crown: a spruce's lowest tiers left
  outside one about the cone's middle took their own crown's shadow and went dark, so a cone's has its middle at the
  lowest fronds' level, and a pine's reaches every tuft. The export lays a cone's tiers (the spruce's, the fir's, the
  larch's) evenly (`_even_tiers`: gaps within 12 % of the even one, radii narrowing evenly by the height within 4 %,
  each narrower than the one under it): the spruce mockup's 2nd and 3rd tiers widened to the lowest one's width over a
  narrow 4th read as a missing tier, its place in shade. A dense wood's chunk is ~10–13 thousand corners of oaks and
  spruces, up to ~22 thousand in a pine wood (a thick pine is 1163 quads, a thick spruce 658, a thick maple ~1100, a
  thick ceiba ~1200–1280, the other broadleaf species 370–670, a thick willow 865, a thick feather palm 986, a thick fan
  palm 462), 1–3.4 ms to build on a PC (the pictures' ~0.2 ms); a pine wood or a taiga in view is ~1.15 million
  corners, ~80 MB. The 21 species' `volume.yaml` are ~30 MB of text (~7 MB of it their winters).
  The young tree (`Growth.place_young`, a sapling grown) of every species but the dead tree has 3D looks too, one a
  variant (`volume.yaml`'s last block `young`, `export_p3d.py --young`: the species' recipe at size 0.16, its crown
  higher over the ground than the grown tree's scaled down, so its stem shows, the stem kept down to 0.3 px of radius
  and its trunk and roots `YOUNG_STEM` (2) times as wide as the mockup draws them (the user's ask of 2026-11-29: only
  their corners, the radius the shader lights and outlines them by kept, so a thin stem shows no outline or rim);
  the willow's bell raised on its stem the same way, `willow_up`; a palm at 0.25, its own trunk and leaves whole: at
  0.16 it came out smaller than its sapling's shoot, the user's pick 1А; its trunk not widened, a thick tube lit and
  outlined by its own radius already, the user's pick);
  `TreeVolumes.young` draws one where `Growth.young_look` finds it, and the trunk
  mesher and Foliage leave its stem and crown out while the switch is on (`Trunks.young_3d`, `young_drawn`; turning
  the switch builds the chunks holding young trees again, `ChunkStreamer.refresh_trees`). So has its sapling (the
  sprout and the shoot, `Plants.stage`; `volume.yaml`'s block `sapling`, `export_p3d.py --sapling`, the approved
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
  and Foliage leaves its picture out while the switch is on (`Trunks.sapling_3d`, `sapling_drawn`). Each tree grows its own
  height (`Growth.own_scale`: its look x 0.85 .. 1.15 by its column in 15 steps, the user's pick 3Б, 2026-11-29): `build` lays its
  corners that much farther from its foot (its normals only turned) and tells the shader the step beside the turn in
  COLOR's alpha, and the shader grows with it what CUSTOM keeps in the look's sizes (a corner's height over the foot,
  a tube's radius and its bark's rows along it, an oak clump's curvature and a broadleaf clump's distance from its
  lump's middle, a frond's scale, a pine tuft's ellipse and its umbrella's middle, a willow bunch's void depth, the
  spheroid, never smaller), while
  a leaf keeps its pixels; `crown_rings` gives the sun's shafts the look's rings grown as much. The pictures, the
  crown's cells and the trunk's ring keep the look's own size until the 3D
  trees are the only ones (the plan's step 6). The shots that set the 3D trees against their mockups (`young-`,
  `young-…-p<stage>` for the saplings, `pics-`, `wood-…-x`) leave the own heights out (`TreeVolumes.own_heights`).
  The 3D trees go through the year as their pictures (`shaders/tree_seasons.gdshaderinc`, the library's
  `planning/trees-pseudo-3d/seasons.md`, approved by the user 2026-11-29): a tree does what the pictures'
  `Foliage.year_kind` picks for its column (`TreeVolumes.year_of`: evergreen, going bare, keeping dry leaves, dead, of
  the hot zones), told the shader in COLOR's green (the drawing + 16 x it). In autumn the leaves turn and a tree going
  bare loses its crown's cards (clumps, fronds, a willow's bunches) from the outside in, by their quarter of the crown
  (`TreeVolumes.ranked`: `RANK_UNIT` x it in the leaf word) and their own random, the pictures' share to the power 1.5
  (the cards lie several deep; a willow's, one deep, keep the pictures' share, each by its own random over most of its
  rank), the dark core shrinking ahead of them. While the leaves go (`Sky.leaf_amount` under `BARE_UNDER`, 0.995:
  `TreeVolumes.set_leaves` sets `stage`, and the chunks' trees are drawn again on a change) a tree going bare and the
  dead one draw their look's winter with the wood (`volume.yaml`'s `winter_*` from `tools/art/trees/src/p3d_seasons.py`:
  the wood the crown hid, twigs grown toward its clumps as many as the picture's as camera-facing ribbons, a willow's
  hanging twigs, the larch's drooping branches, the balls of snow by the pictures' rules); once they are gone (under
  `GONE_UNDER`, 0.551) its crown is left out and no sun's shaft comes out of it (`crown_rings`). A tree keeping its dry
  leaves turns them to its dry ramp's steps, a step darker, under caps of snow on each module's or bunch's top (a
  module's columns' first leaf row and its leaf width in the atlas row `tops_at`; the caps 0.6 as deep as the pictures':
  the 3D crown shows the top of every clump). The evergreens' fronds take snow from their upper edge, a pine's tufts on
  their needle groups; the wood on what of it faces up; the balls of snow are drawn with the wood, so its outline pass
  rings the balls that touch as one patch (a ball is a clump of bit 16, the winter's wood a tube of bit 128, a twig
  drawn as a ribbon facing the camera bit 64). A falling tree's own copy is of its year and stage too
  (`TreeVolumes.falling_mesh`: `crown_now`, `winter_now`, as `build`). The hot zones' trees and the palms take no snow and keep their colours. In
  spring the blossom comes as the pictures' (its ramp's steps, crosses of flowers). On a PC a bare winter tree is
  1.3–1.9 times its summer's quads (a larch 2.4), one in autumn up to ~2 (its cards and its winter's wood together).
  Stumps, pieces of wood and the fall in 3D: `export_p3d.py` cuts each look's tubes where `look.yaml`'s stump of its
  size stands (`p3d_wood.py`: `stump`, its top at the picture's `top`; a palm's trunk by `palm_stump`), so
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
  falls as its own copy (`TreeHits._fall_3d`, `TreeVolumes.falling_mesh`: COLOR's alpha + `FALLING` 128, over the turn
  and the own step) that the shader turns over the stump's cut (`falls` y, the cut grown as the tree) on one clock with
  its crown (`fall_angle`, `fall_q` undoing it for a clump's map and a face's facing); its wood over the cut but its
  roots, its chunk keeping the part under it until rebuilt with the stump (`CUT_ROOM`); the crown crushed on the ground
  (`CRUSH_LOW`, `CRUSH_HEAP`, `CRUSH_SPREAD`: what falls under the foot's level + 0.7 is pressed into a heap and pushed
  aside from the trunk); it fades out lying, its shadow going once half faded. At most 4 fall at once
  (`TreeHits.FALLS`); more simply vanish. Shots: `stumps-g<n>[-f<frames>-v<way>-a<first>-n<rows>]`,
  `pieces-g<n>-k<kind>` (`tools/shot.gd`, `--volume`).
  The bushes in 3D (the library's `planning/trees-pseudo-3d/bushes-port.md`, the mockup the user approved, answer 2А):
  a bush whose `bushes.yaml` record names a `volume` (`content/plants/<bush>/bush/volume.yaml`, written by
  `tools/art/trees/src/export_bush.py`) is drawn by `TreeVolumes` as a small tree while the switch is on, and Foliage
  leaves its leaf cards and shadow disc out (`Foliage.bushes_3d`). `TreeVolumes._bushes` reads its two looks (one a
  variant, `Growth.variant_of`) into `bush_looks`, its drawings into the codes atlas as a species' (a leafy bush's clump
  drawings a set of modules of its own, the juniper's frond a frond drawing) and its colours as a row under the tops
  (`bush_ramps_y`: its leaves' 7 steps, its bark's 4, its berries'; COLOR.r 128 + the row); `build` lays each bush of
  the chunk on the ground under its middle (`Foliage.bush_foot`), turned as its column (`Growth.turn_of`), a picked
  one's year + `PICKED` (COLOR.g + 128). A leafy bush's clump (raspberry, currant, rosehip, blueberry, shrub) is one of
  16 drawings cut from its tree leaf style (LEAF_BIT x (1 + its row) + its place), lit as a broadleaf's by its lump's
  map, lifted as the mockup's; one of `BERRY_BIT` shows the same drawing with berries (16 modules on) while they are
  ripe (`berry_amount`, by its own random) and the bush is not picked, a berry's pixel role 3 in the drawing (shine,
  middle, shade, a step darker on the bush's shaded side, not tinted by the season). The juniper's fronds are tufts lit
  by one ball over the whole bush (as the pine's), its own light a step up (its ramp keeps none under step 2), one
  berry of 2 x 2 px on a frond of `BERRY_BIT` on its rachis, a dark dome behind by the fronds' bands. A bush going bare
  loses its clumps in autumn as a tree its cards; its wood once the leaves go is the mockup's bare twigs: outlined down
  to `BUSH_THICK` (0.45 px), thinner twigs dark lines a step lighter on the edge toward the sun on the screen
  (`p3d_bush.bare_twigs`), no snow on them; the evergreen juniper keeps its fronds, small caps of snow on its top
  (`BUSH_TUFT_DEEP`, `BUSH_TUFT_REACH`; the mockup has none). A bush takes no shadow of its own, as a crown, though
  it is too low for its casters to sink to its spheroid's far side (`SINK_SHARE`): by day its leaves read the sun's
  shadow where they would stand on the plane touching the spheroid on the side toward the sun (read at `VERTEX`,
  drawn at `POSITION`, as `tree.gdshader`'s `CROWN_LEAN`), so a tree over it still shades it. The codes atlas
  is laid out 2048 wide (`ATLAS_W`) to stay under 2048 high with the bushes. Shot:
  `bushes[-v<variant>][-t<turn>][-c<camera>][-h<time>][-s<season>][-w<snow>][-p][-n][-e]` (the row of all bushes,
  `FOOT` lines for setting them against `p3d_bush.py`'s frames).
- `src/client/world/edge_haze.gd`, `shaders/edge_fog.gdshader` — the fog above unbuilt chunks (see above).
- `src/client/world/mesh_buffers.gd` — growing vertex buffers; `drifts.gd` — snowdrifts; `tracks.gd` —
  footprints, kept in a map of the ground round the player (`print_map`, repeating every `Tracks.MAP` texels) that
  the ground's shaders read through `footprint()` before the light and the fog, so a fog hides a print as it hides
  the ground; every stride that leaves a print (the player's, the other players', the beasts') also treads the grass
  in `trample.gd` (`trample_map`, a quarter-unit texel: when, which way, how hard, the level), which `grass.gdshader`
  reads through `trodden()` to lay the tufts and the mods' plants over and lower; they stand up again over
  `Trample.LIFE` seconds. Both maps go to the renderer the frame a new print or trodden patch is laid (at most every
  `Tracks.SOON` seconds), so a print never lags the foot; clearing old ones waits for `FLUSH`; `roof_map.gd` — the roof map for shaders (wrapped through `RoofMap.WRAP`; g is `CROWN` under a crown plus `NO_PUDDLE` on a top that drains or slopes and `SLOPED` on a sloping top, `top_bits`) and beside it the map of
  the columns' biomes (`biome_map`: r the biome, g the column's `Chunk.frost`, the snow of the heights it lets lie) with the multipliers of the materials' colour by biomes (`biome_tints`,
  from the biomes' `tints`), and a coarse map of the land's height for the ground fog (`ground_low`: a texel per
  `RoofMap.LOW`² columns, the top three quarters of the way up their tops, so a pit or a trunk does not move it;
  `fog_at` in `common.gdshaderinc` measures low places by it and lays the fog's layer over the higher of it and the
  ground, so pits fill with fog and a hill's edge draws no straight seams). The same texture's g, b, a hold the colour
  of the water there (`RoofMap._water_tints`, read by `water_tint` in `water.gdshader`): the mean over the block's water
  columns of their biome's water tint times their body's (`SEA_TINT` for `WorldData.SEA_WATER`, `RIVER_TINT` for
  `WorldData.RIVER_WATER`, which the generator sets on rivers and canyon floors, `LAKE_TINT` else) and a slow noise
  (`VARY_*`) that shades one lake from the next; filtered between texels, so a river's mouth runs into the sea's colour
  over a few cells.
