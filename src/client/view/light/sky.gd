extends RefCounted
## The sky drawn for the world's time and weather (Clock, src/shared): the sun and the
## moon with its phases, the ambient light and the background, the colour grade, the
## tints of leaves and grass in each season, clouds, wind, fog, lightning, snow and ice
## on the ground, puddles after rain, how strong the sunlight among the trees is (SunRays) and the fog on the ground. Everything the shaders need goes out as global shader parameters.
## `game` is the Main node that owns the scene.

const DewRule := preload("res://src/shared/game/nature/dew.gd")
const Journal := preload("res://src/shared/log/journal.gd")
const Biomes := preload("res://src/shared/content/biomes.gd")
const Bushes := preload("res://src/shared/content/bushes.gd")
const Clock := preload("res://src/shared/game/nature/clock.gd")
const FogSea := preload("res://src/client/view/light/fog_sea.gd")
const Trees := preload("res://src/shared/content/trees.gd")
const Items := preload("res://src/shared/content/items.gd")
const PixelView := preload("res://src/client/common/pixel_view.gd")
const TreeVolumes := preload("res://src/client/world/tree_volumes.gd")
const WorldData := preload("res://src/shared/world/world_data.gd")
const Warmth := preload("res://src/shared/game/player/warmth.gd")
const CharacterLights := preload("res://src/shared/game/player/character_lights.gd")
const UiLight := preload("res://src/client/common/ui_light.gd")
const RainWall := preload("res://src/client/view/effects/rain_wall.gd")
const WayBack := preload("res://src/client/view/marks/way_back.gd")
const HeatFlashes := preload("res://src/client/view/effects/heat_flashes.gd")
const HeatLightning := preload("res://src/shared/game/nature/heat_lightning.gd")

const FOLIAGE := [Vector3(0.96, 1.04, 0.84), Vector3(1.0, 1.0, 1.0), Vector3(2.2, 1.05, 0.55), Vector3(1.3, 0.9, 0.7)]
const GRASS := [Vector3(0.95, 1.03, 0.86), Vector3(1.0, 1.0, 1.0), Vector3(1.1, 0.9, 0.66), Vector3(0.9, 0.85, 0.72)]
## The warm glow of the sky at dawn and dusk (see _update_light): its colour and how much light it adds.
## What casts into the sun's and the moon's map: not the plants' shadow twins of LAYER_PLANT_CASTER (user 2026-12-10:
## the grass casts only from the fires, the torch and the lamps, ChunkStreamer._caster_twin), nor the 3D trees' low
## shadow on LAYER_TREE_CASTER alone (TreeVolumes.LOW_CUT): their whole shadow casts here by LAYER_SUN_CASTER.
const SUN_CASTERS := 0xFFFFF & ~(PixelView.LAYER_PLANT_CASTER | PixelView.LAYER_TREE_CASTER | PixelView.LAYERS_REACH)
## The least energy of the sun or the moon whose shadow still shows: a shadow takes four fifths of
## that light off (SHADOW_DEEP in common.gdshaderinc), at this energy a quarter of a percent of white.
## Dimmer (a moonless or clouded night, both near the horizon) nothing casts into its map (sun_casters).
const SHADOW_LEAST := 0.01
## Seconds the moon's shadow takes to fade out or in as a fire's real shadow comes or goes (moon_yields).
const MOON_FADE := 1.0
const TWILIGHT_AMBIENT := Color(0.66, 0.5, 0.56)
const TWILIGHT_GLOW := 0.25
## How high the sun stands (sun_height, 1 at noon) when it starts to fade out as it sets, and how far either side of
## the horizon the twilight's glow reaches.
const SUN_SETS := 0.1
const TWILIGHT_SPAN := 0.15
## How high the sun goes (degrees): at the horizon and at noon, through the warm half of the year and on the shortest
## day (Clock.low_sun; the user's pick, 2026-12-27: shadows at noon 2.7 times as long, and blue on the snow).
const SUN_HIGH := Vector2(14.0, 55.0)
const SUN_LOW := Vector2(11.0, 28.0)
## The low sun's own colour, and how much stronger it shines: flat ground catches less of a slanting light, and is as
## light as under the high sun with this.
const SUN_COLOR := Color(1.0, 0.95, 0.85)
const LOW_SUN_COLOR := Color(1.0, 0.9, 0.76)
const LOW_SUN_GAIN := 1.45
## The light of a clear sky, and as blue as it is in the shadows over snow under the low sun.
const DAY_AMBIENT := Color(0.55, 0.62, 0.78)
const LOW_SUN_AMBIENT := Color(0.45, 0.59, 0.9)
## How much of that glow there is now, 0 with the sun or the moon high, 1 as they cross the horizon.
var twilight := 0.0
## A sign of nature (ideas queue 2в, item 5): the evening before a storm (Clock.storm_coming)
## the low sun, its rays, the light and the grade go red. How red now, 0..1, easing over
## RED_SKY_EASE seconds; at most `golden` (only while the sun is low).
var red_sky := 0.0
## How red that makes the sun itself now, and its path on the water (AirEffects).
var sun_red := 0.0
const RED_SKY_EASE := 6.0
const RED_SUN := Color(1.0, 0.36, 0.2)
const RED_AMBIENT := Color(0.76, 0.42, 0.5)
const RED_TINT := Vector3(1.16, 0.88, 0.9)
## How withered the grass is at the end of autumn; the share of winter it takes to wither
## all the way; the share of spring it takes to green again (wither_target).
const WITHER_AUTUMN := 0.45
const WITHER_WINTER := 0.15
const WITHER_SPRING := 0.4
## The share of autumn by which the leaves fallen under the crowns lie as thick as the trees are bare.
const LITTER_FULL := 0.5
const LEAF_AMOUNT := [1.0, 1.0, 0.8, 0.55]
## Share of the berries ripe on bushes.
const BERRY_AMOUNT := Bushes.BERRY_AMOUNT
## Steps a day the sun and the moon move in: a step every 1/6 s of a 4-minute day,
## a quarter of a degree, about a texel at the tip of a tree's shadow.
const SUN_STEPS := 1440
## Which way the sunflowers' heads look as the sun rises and as it sets, in degrees west of the south (heads_way): with
## the light of the morning, and farther round to the west than the light goes (_aim_sun), so the day's turn shows.
const HEADS_FROM := -70.0
const HEADS_TO := 50.0
## The part of the night in which they turn back.
const HEADS_BACK := 0.8
## How strong the sunlight among the trees is at most (see SunRays).
const RAYS_BRIGHTNESS := 1.0
## Clouds (0..1) under which the sun's rays show at full, and over which none.
const RAYS_CLEAR := Vector2(0.25, 0.45)
## The sun's heights in degrees (it climbs from 14 at sunrise to 55 at a summer's noon, from 11 to 28 in winter) over
## which its rays fade in, are at full, and fade out: the light slants through a wood in the morning and before the
## evening, and all a winter's day.
const RAYS_SUN := Vector4(9.0, 15.0, 46.0, 56.0)
## The light round the player with a torch in hand, and without one: a faint glow
## that reaches GLOW_RANGE world units, enough to see the cells beside them.
const TORCH_ENERGY := 1.3
const GLOW_ENERGY := 0.3
## Its colour round a diver.
const DIVE_GLOW := Color(0.55, 0.85, 0.9)
## The glow of a thing worn (Items.worn_light: a crystal pendant) when no light is held: its
## own colour, as far as its `worn_light`, this bright; steady, with no shadow.
const WORN_ENERGY := 0.7
const GLOW_RANGE := 1.5
## How much the surf glows on spring and autumn nights (1 in summer; see sea_glow).
const SEA_GLOW_SPRING := 0.3
const SEA_GLOW_AUTUMN := 0.5
## The sea glows on about one night in this many (the user's ask 2026-11-15: a rare sight).
const SEA_GLOW_NIGHTS := 6
## Two torches, one in each hand, light this much farther than one.
const TWO_TORCHES := CharacterLights.TWO_TORCHES
## Torches, fires and lights set down burn brighter the darker it is round them (see
## lamp_gain): by day a fire at Effects.DAY_LAMP of its light and a torch not at all, up to full
## light as the light round them falls from DUSK_LIGHT to FULL_LIGHT (dusk), and on up to
## DARK_GAIN times that in full darkness (a moonless night, the depths of a cave).
const DUSK_LIGHT := 0.55
const FULL_LIGHT := 0.3
## What of a lamp's light shows under the open sky by day (`lamp_open` of the shaders: a window's light out of a room dark
## enough for a full fire lay yellow on a sunny meadow), and the sky's light between which it goes down to that.
const LAMP_OPEN_DAY := 0.15
const LAMP_OPEN := Vector2(0.42, 0.6)
const DARK_GAIN := 2.0
## A night over snow (snowy_night; the user's pick 2026-12-26): the snow is as bright as all else is dark, so in the light of
## other nights it glared a full blue. Its moon and its sky are greyer and the moon dimmer, the grade leaves more of the
## colour and less of the blue, so a fire lies on it warm, not lilac.
const SNOW_LIES := Vector2(0.1, 0.6)
const SNOW_MOON := Color(0.7, 0.76, 0.9)
const SNOW_MOON_SHARE := 0.45
const SNOW_AMBIENT := Color(0.15, 0.185, 0.27)
const SNOW_AMBIENT_DARK := Color(0.115, 0.15, 0.25)
const SNOW_TINT := Vector3(0.97, 0.96, 1.0)
const SNOW_SATURATION := 0.8
## What the moon over snow counts for against a lamp: as much at its full as over bare ground (Clock.sky_light's 0.45 over
## the 1.5 times the snow gives back). By all of that light fires and lamps went out as by day.
const SNOW_LAMP_MOON := 0.3
## A torch or a light set down burns down dimmer as it burns out: a nearly burned one at
## this share of a new one's light (see charge_gain).
const BURNT_GAIN := 0.4
## A swimmer holds the torch low over the water: its light reaches this share as far.
const SWIMMING_TORCH := CharacterLights.SWIMMING_TORCH
## How far, in degrees, the sun or the moon goes past the border of its eighth of the
## sky before the lit edges of the cells turn to the next one (see _light_side).
const LIGHT_SIDE_MARGIN := 7.5
## How high the sun stands (degrees) as the spots of sun in the trees' shade (sun_spots) begin to show and are whole.
const SPOTS_SUN := Vector2(8.0, 18.0)
## How long the air after rain shows the rays through the breaking clouds, in days.
const AFTER_RAIN_DAYS := 0.08
## Puddles after rain freeze over on a frosty night: a crust of ice grows in from their
## rims while the air round the player is below PUDDLE_FREEZE degrees, over
## PUDDLE_ICE_DAYS of the game, and melts back as fast once it is above PUDDLE_THAW
## (on a clear spring night it is gone by about noon).
const PUDDLE_FREEZE := -0.5
const PUDDLE_THAW := 0.5
const PUDDLE_ICE_DAYS := 0.06
## Hoarfrost (the shader global `hoarfrost`, 0..1, hoarfrost_target): after a clear night whose
## coldest, at sunrise, is below HOAR_FREEZE degrees (full HOAR_DEPTH degrees under it) a white
## rim lies on the grass, the bushes, fences and the edges of roofs. It grows through the night
## from HOAR_EVENING of the sun's time to sunrise and the morning sun takes it off from
## HOAR_MELT.x to HOAR_MELT.y (by late morning, before noon). Clouds keep the night's warmth
## in (none from HOAR_CLOUDS.y), rain, snow and hail wash it off; it follows a change of
## weather over HOAR_EASE_DAYS.
const HOAR_FREEZE := -0.5
const HOAR_DEPTH := 3.0
const HOAR_EVENING := 0.85
const HOAR_MELT := Vector2(0.27, 0.45)
const HOAR_CLOUDS := Vector2(0.3, 0.6)
const HOAR_EASE_DAYS := 0.03
## In the last days of autumn (Clock.frost_soon) a night whose coldest is below HOAR_WARN_BELOW
## degrees leaves at least HOAR_WARN of the hoarfrost, under clouds too.
const HOAR_WARN_BELOW := 12.0
const HOAR_WARN := 0.8
## Diamond dust (diamond_dust_target, Effects' `diamond` specks): on a calm clear day in a hard
## frost the air in the sun glitters with tiny drifting ice crystals, from DUST_FROM degrees
## (all of it at DUST_FULL), in the sun's light from DUST_SUN.x to DUST_SUN.y; clouds take
## it away (none from DUST_CLOUDS.y), and a wind (none from DUST_WIND.y of Clock.storm_wind),
## rain, snow and hail; it follows a change over DUST_EASE_DAYS.
const DUST_FROM := -15.0
const DUST_FULL := -22.0
const DUST_SUN := Vector2(0.3, 0.6)
const DUST_CLOUDS := Vector2(0.2, 0.45)
const DUST_WIND := Vector2(0.8, 1.6)
const DUST_EASE_DAYS := 0.02

## Where the wind blows now and how hard (its length: about 0.3 calm, gusting, up to 3 and
## more in a storm), as the grass sways by it (the shader global `wind`).
var wind_now := Vector2.ZERO
## The surf's waves (common.gdshaderinc surf_*, global `surf_sea`): how rough the sea is,
## 0 calm .. 1 a storm, follows the weather's wind (Clock.storm_wind, not its gusts) up to
## SEA_STORM_WIND, over some SEA_SETTLE seconds; the waves come every SURF_PERIOD seconds
## on a calm sea, down to SURF_PERIOD_STORM in a storm (the shader's SWASH_PERIOD,
## SURF_PERIOD_STORM), counted on surf_clock, so a change of their pace never makes them
## jump. The clock goes back by SURF_WRAP waves (a whole number of sets) long before a
## float stops telling a texel of them apart.
const SEA_STORM_WIND := 1.8
const SEA_SETTLE := 20.0
const SURF_PERIOD := 7.5
const SURF_PERIOD_STORM := 4.5
const SURF_WRAP := 7000.0
var sea_rough := 0.0
var surf_clock := 0.0
var _sea_known := false
## How rough the wind's own waves make open water, 0 calm .. 1 a gale (common.gdshaderinc
## wind_rough, global `wave_rough`), from the wind blowing now (wind_now's length: WAVE_WIND.x
## raises none yet, WAVE_WIND.y a gale's). A gust raises them over some WAVE_RISE seconds and is
## gone in a few; they go down over some WAVE_FALL, so they never go out with it (the user 2026-12-23).
## -1 before the first look and after settle(): what the wind blowing raises, at once.
const WAVE_WIND := Vector2(0.45, 2.05)
const WAVE_RISE := 2.0
const WAVE_FALL := 8.0
var wave_rough := -1.0
var game
## How far a cloud's shadow may move across the land per unit of height at most
## (cloud_slant): about a sun 20° up.
const CLOUD_SLANT := 2.75
## The haze's two layers of noise repeat every 40 and 13 units (grade.gdshader), so
## both every 520.
const HAZE_WRAP := 520.0
var sun: DirectionalLight3D
## Steps a day the sun and the moon move in (see _update_light); 0 smoothly.
var sun_steps := SUN_STEPS
## What the sun was last aimed by (_aim_sun): its azimuth and elevation and the view's axes.
var _aimed: Array = []
var env: Environment

## How hard ash falls round the view, 0..1 (AshFall.ash); the haze it hangs in, how thick, and how far it dims the sun.
var ash := 0.0
const ASH_HAZE := Vector3(0.46, 0.43, 0.41)
const ASH_THICK := 0.16
const ASH_DIMS := 0.85
## Brightness of a lightning flash, 0 most of the time.
var flash := 0.0
var flash_clock := 6.0
## The flashes of a thunderstorm still far off, at the picture's edge.
var heat: HeatFlashes
## The light of a meteor over the land (MeteorView): [the way to it, its colour, how bright it is]; empty for none. While it
## outshines the sun or the moon it is the one light that casts, so the shadows run round the trees as it flies by.
var bolide := []
## A blow of air on top of the wind (x east, y south), dying down by itself in BLOW_FADES seconds: the shock of a meteor's
## fall goes over the land (MeteorView).
var blow := Vector2.ZERO
const BLOW_FADES := 0.9
## Moonlight 0 (new moon) .. 1 (full moon), and the tools' override (-1: the clock's,
## Clock.moon_pin, which the playtest page sets on the server).
var moon := 1.0
var moon_override := -1.0
## Whether the sun is put out while it gives no light (a moonless night): on Compatibility (the desktop, the browser)
## a light with a shadow counts as one whatever its energy, and with a fire's real shadow beside it everything the
## fire lights was drawn once more for the dark sun's pass (the optimization audit of 2026-12-12, SHADERS-6). Set by
## build for its renderer (hides_dark_sun); `dark` while it is out.
var hide_dark := false
var dark := false
## Whether the moon gives up its shadow while a fire, a light set down or a torch casts a real one (the user's pick
## 2026-12-13, after the PC benchmark: on Compatibility the moon's shadow made the fire's the second light with a
## shadow, a pass over everything the fire lights, 21.3 ms GPU against 14.7 on a GTX 1650). Only Compatibility
## (hides_dark_sun: the Mobile renderer draws every light in one pass). The moon keeps its light; its shadow fades out
## over MOON_FADE seconds and is put off (`moon_yielded`), and fades back in once no light casts a real shadow.
## Only while «Качество теней» is under «высокое» (`moon_gives`, set_shadows; the user 2026-12-13: on «высокое» and
## above the moon keeps its shadow, its look is worth the pass). `keep_moon_shadow` keeps it as before (the
## benchmark's case of what it costs).
var moon_yields := false
var moon_gives := false
var keep_moon_shadow := false
var moon_yielded := false
## How much of the moon's shadow shows while it fades out or in, 0..1 (DirectionalLight3D.shadow_opacity).
var _moon_shadow := 1.0
## Whether the sun casts shadows by the settings («Качество теней» from «низкое», set_shadows); the sun's own
## shadow_enabled is off besides while the moon gives way (moon_yields).
var shadows_on := true
## How bright the open sky is, 0 on a moonless night .. 1 by day; the torch and the
## weather particles follow it.
var sky_light := 1.0
## How much of the sun's light there is, the moon left out: 0 after dusk .. 1 by day,
## less under clouds; fires cast their shadows below Effects.SHADOW_SKY of it.
var sun_light := 1.0
var rng := RandomNumberGenerator.new()
## The light a lamp burns against (lamp_gain, lamp_open): sky_light, but under snow a lower one by night (lamps_sky).
var lamp_sky := 1.0
## The torch's flicker and the seconds until it changes.
var _flicker := 1.0
var _flicker_clock := 0.0
var foliage := Vector3.ONE
var grass := Vector3.ONE
## How withered the grass is, 0 green .. 1 pale straw (see wither_target).
var grass_wither := 0.0
var leaf_amount := 1.0
var berry_amount := 1.0
## How much of the trees' blossom is out: all of it in spring till BLOSSOM_END of it, none after (blossom_target).
const BLOSSOM_AMOUNT := [1.0, 0.0, 0.0, 0.0]
const BLOSSOM_END := 0.6
var blossom_amount := 0.0
## Which flowers bloom on the meadows (flower_target): -1 none, 0 spring's, 1 summer's, 2 autumn's; between two, that share of
## the plants has turned to the next set (grass.gdshader). Each set takes over in the last FLOWERS_TURN of its season.
const FLOWERS_TURN := 0.3
const FLOWERS_WAKE := 0.15
var flower_season := 1.0
## A fruit tree's fruit (look.yaml `fruit_unripe`) through the year (Trees.fruit_ripeness): x how ripe, y how much of
## it hangs (fruit_target). A tree with no unripe colour shows its fruit as the bushes' berries (berry_amount).
var fruit_ripe := Vector2.ONE
var cloud_pos := Vector2.ZERO
var wind_clock := 0.0
var daylight := 1.0
## Sun rays are drawn (the «Солнечные лучи» setting).
var rays_on := true
## Fog is drawn on the ground (the «Туман» setting); without it the fog is a plain
## haze over the picture.
var fog_on := true
## How thick the fog on the ground is now (the shaders' `fog`, 0 none; see _update_fog).
var ground_fog := 0.0
## How far the fog's banks have drifted with the wind.
var fog_drift := Vector2.ZERO
## The seconds the rain drawn over a storm's blur runs by (_rain_over_blur).
var _rain_clock := 0.0
## How far the haze's banks over the picture have drifted (grade.gdshader haze_offset):
## summed from their speed each frame, so a change of the wind changes how fast they go,
## never where they are (as cloud_pos times the wind did, jerking them in storms). Kept
## within HAZE_WRAP, where both layers of its noise repeat.
var haze_drift := Vector2.ZERO
## How thick the fallen leaves lie under the crowns, 0..1 (world.gdshader `leaf_litter`); the feet rustle in them (Steps).
var litter := 0.0
## 1 while it rains, fading to 0 over AFTER_RAIN_DAYS once it stops.
var after_rain := 0.0
## The haze held on by the developer's «Эффекты и явления» window (ScreenEffects), whatever the
## weather: "fog", "blizzard" or "sand" (each 0..1).
var held := {}
## How far the ice has grown over the puddles round the player, 0 none .. 1 frozen
## through (see PUDDLE_FREEZE); a value pinned >= 0 by `ice_pin` (shots, tests) wins.
var puddle_ice := 0.0
var ice_pin := -1.0
## How thick the hoarfrost is round the player, 0 none .. 1 a white morning (see HOAR_FREEZE);
## a value pinned >= 0 by `hoar_pin` (shots, tests) wins.
var hoarfrost := 0.0
var hoar_pin := -1.0
## How much dew lies round the player, 0 none .. 1 a wet morning (the shader global `dew`, with the
## sun's light: grass.gdshader's drops; Dew's webs and glints); `dew_pin` 0 or more holds it.
var dew := 0.0
var dew_pin := -1.0
## How much diamond dust glitters in the air round the player, 0 none .. 1 a hard frost's
## sunny calm day (see DUST_FROM); a value pinned >= 0 by `dust_pin` (shots, tests) wins.
var diamond_dust := 0.0
var dust_pin := -1.0
## The fog of the biome round the player (Biomes.mist: a swamp's), eased in as they walk
## into it, and the seconds to the next look at the biome underfoot.
var mist := 0.0
var mist_clock := 0.0
## The fog of a morning filling the low land, seen from a height.
var fog_sea := FogSea.new()
var mist_target := 0.0
const MIST_EASE := 0.25
## The northern lights of the biome round the player (Biomes.aurora), eased in the same way
## (AirEffects._aurora reads it).
var aurora_land := 0.0
var _aurora_target := 0.0
## Towards the sun or the moon in the sky, as _aim_sun last put it.
var to_sun := Vector3.UP
## How high the sun is, -1 at midnight to 1 at noon, 0 as it rises and sets (to_sun is
## the moon's way while it is below 0).
var sun_height := 0.0
## The cloud shadows' slant last given to the shaders (see _aim_sun).
var cloud_slant := Vector2.ZERO
## The side of the sky the light is on, in eighths of a turn from south toward west
## (see _light_side): the edges of the cells toward it are lit.
var light_side := 0
## The background drawn magenta, to see the holes in the ground through it
## (RenderToggles «environment: background magenta», a tool for the developer).
var magenta := false
## The sun's shadow map under thick clouds: SOFT_SIDE halved at an overcast (see _update_light) of SOFT_MAPS.x and
## quartered at SOFT_MAPS.y, never finer than the settings ask, so a phone's 1024 (Settings.default_shadow_map) has
## a desktop's overcast. The soft rim of a shadow (the shadow map's filter, which sun_reach in common.gdshaderinc
## dithers) is a couple of the map's texels wide, about a pixel of the picture at 2048, so a coarser map widens it
## to the few pixels an overcast sky's soft shadows have; the map is also cheaper to draw. Crossed with SOFT_MARGIN
## to spare either way, so clouds hovering at a bound do not redraw the map back and forth.
const SOFT_MAPS := Vector2(0.25, 0.6)
const SOFT_SIDE := 2048
const SOFT_MARGIN := 0.05
## The widest map the decoy (_decoy) doubles it to (_draw_shadow_map): 4096 at 16 bits is 32 MB;
## at a 4096 setting the sun keeps 2048 texels across and 4096 along.
const DECOY_MAP_MAX := 4096
## The side of the sun's shadow map the settings ask for (Settings.SHADOW_MAPS), and how many times coarser than
## SOFT_SIDE it is drawn now under clouds (2 or 4; 1: the settings' own).
var shadow_map := 2048
var shadow_soft := 1
## The sun's decoy on the renderers that draw through the RenderingDevice (needs_decoy: the
## Android app's Mobile renderer). Godot 4.5.1 writes the first shadow pass of a frame into the
## scene uniform buffer its main pass then writes again and reads (index 0): on the user's phone
## (Vulkan, Adreno 840, 2026-12-02) single frames came out wrong while the camera turned, walls
## drawn through the roofs over them, and only when the sun's pass drew casters. This shadowed
## directional light casts and lights nothing (make_decoy) and joins the world before the sun (the
## world lists its directional lights in the order they joined it), so its empty pass takes that
## buffer and the sun's pass the next one, which nothing writes again that frame (#1094). The two
## share the shadow map side by side, so the map is drawn twice as wide (_draw_shadow_map). Godot
## 4.6 gives every pass a buffer of its own: the decoy goes with the engine's upgrade.
var _decoy: DirectionalLight3D
const DECOY_METHODS := ["mobile", "forward_plus"]

## A light without a shadow and without energy that is always there on Compatibility (the browser, the desktop),
## reaching all the world (EVER_REACH) and lighting what a torch or a fire lights (PixelView.LIT_BY_FIRES): so
## everything is always drawn with a light beside it, as by a torch. Godot 4.5.1's Compatibility renderer builds a
## shader of its own for a thing with no omni light beside it (rasterizer_scene_gles3.cpp: DISABLE_LIGHT_OMNI by the
## thing's lights, whatever their energy), and the warm-up built every mix twice, with the torch and without
## (ShaderWarmup.wanted): the second were 23 of a phone browser's 180 programs, 7.8 of its 22.8 s (2026-12-16). Every
## light() skips a light without colour (its body stands under an `if`: a light() may not return), so this one costs
## each lit pixel a turn of the engine's loop over the omni lights and nothing of ours.
## Null on the other renderers: the Mobile one (the APK) keeps its shaders between starts, and lights a thing by eight
## omni lights at most, so this one would take a place of a real one there. Built by build (keeps_ever_light).
var ever_light: OmniLight3D = null
## How far ever_light reaches, in world units: past any world, whatever stands where; and how far under the world
## it stands, so no drawn point is ever where it is (the way to it would have no length).
const EVER_REACH := 1000000.0
const EVER_DEPTH := 100000.0


## Where the first-person view's fog begins and is whole, in world units (see
## _first_person_sky).
const FIRST_PERSON_FOG := Vector2(14.0, 30.0)
## The same in thick fog, and the most of the fog on the ground the eyes in it see round them: near things stay clear.
const THICK_FOG_SEEN := Vector2(2.0, 14.0)
const FIRST_PERSON_GROUND_FOG := 0.45


## The last value of each global shader parameter this sky set: a global set dirties the global
## uniform buffer, which is uploaded again every frame, so a value that did not change is not set
## (REND-14).
var _sent := {}


## Sets global shader parameter `name` to `value` unless it already has it.
func _global(name: StringName, value: Variant) -> void:
	var was = _sent.get(name)
	if typeof(was) == typeof(value) and was == value:
		return
	_sent[name] = value
	RenderingServer.global_shader_parameter_set(name, value)


## Sets shader parameter `name` of `mat` to `value` unless it already has it (PixelView.give).
static func give(mat: ShaderMaterial, name: StringName, value: Variant) -> void:
	PixelView.give(mat, name, value)


func _init(g) -> void:
	game = g
	way_back = WayBack.new(g)
	heat = HeatFlashes.new(g)


## Puts the environment and the sun into the scene, on the renderer `method`
## (RenderingServer.get_current_rendering_method) with the sun's decoy before it (_decoy).
func build(parent: Node3D, method := RenderingServer.get_current_rendering_method()) -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	var we := WorldEnvironment.new()
	we.environment = env
	parent.add_child(we)

	hide_dark = hides_dark_sun(method)
	moon_yields = hide_dark
	if needs_decoy(method):
		_decoy = make_decoy()
		parent.add_child(_decoy)
	if keeps_ever_light(method):
		ever_light = make_ever_light()
		parent.add_child(ever_light)
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	# Without effect under the orthographic camera: the engine fits the map to the sphere round the camera's box
	# (its near to far depth), whatever this says (the optimization audit of 2026-12-12, DRAW-2).
	sun.directional_shadow_max_distance = game.view.CAMERA_HEIGHT + 20.0
	sun.shadow_bias = 0.03
	sun.shadow_caster_mask = SUN_CASTERS
	sun.shadow_normal_bias = 1.0
	parent.add_child(sun)


## Lets the sun cast shadows or not by the settings (`shadows_on`); with `gives` (under «высокое») the moon gives
## its up beside a fire's real one (_yield_moon).
func set_shadows(on: bool, gives := false) -> void:
	shadows_on = on
	moon_gives = gives
	if sun != null:
		sun.shadow_enabled = on and not moon_yielded


## Draws the sun's shadows on a map of side `side` (Settings.SHADOW_MAPS), coarser under thick clouds.
func set_shadow_map(side: int) -> void:
	shadow_map = side
	_draw_shadow_map()


## Whether the renderer `method` (RenderingServer.get_current_rendering_method) needs the sun's
## decoy (_decoy): the ones that draw through the RenderingDevice, not Compatibility (the browser,
## the desktop) or a headless run.
static func needs_decoy(method: String) -> bool:
	return method in DECOY_METHODS


## Whether on the renderer `method` the sun is put out while it gives no light (`hide_dark`): only Compatibility,
## which lights a thing in a pass of its own for each light with a shadow after the first. The Mobile renderer (the
## APK) draws every light in one pass, and there the dark sun keeps the shaders its decoy keeps (needs_decoy).
static func hides_dark_sun(method: String) -> bool:
	return method == "gl_compatibility"


## Whether on the renderer `method` the world keeps a light of no energy always there (`ever_light`): only
## Compatibility, which builds other shaders for a thing with no omni light beside it.
static func keeps_ever_light(method: String) -> bool:
	return method == "gl_compatibility"


## The light of no energy always there (ever_light): no shadow, nothing of it in the sky or the fog, all the world in
## its reach, lighting what a torch or a fire lights.
static func make_ever_light() -> OmniLight3D:
	var light := OmniLight3D.new()
	light.name = "EverLight"
	light.light_energy = 0.0
	light.light_indirect_energy = 0.0
	light.light_volumetric_fog_energy = 0.0
	light.shadow_enabled = false
	light.light_bake_mode = Light3D.BAKE_DISABLED
	light.light_cull_mask = PixelView.LIT_BY_FIRES
	light.position = Vector3(0.0, -EVER_DEPTH, 0.0)
	PixelView.set_light_range(light, EVER_REACH)
	return light


## The sun's decoy (_decoy): a directional light whose shadow pass draws nothing (no layer casts
## into it) and that lights nothing (no layer takes its light, no energy, not in the sky).
static func make_decoy() -> DirectionalLight3D:
	var decoy := DirectionalLight3D.new()
	decoy.rotation = Vector3(-PI / 2.0, 0.0, 0.0)
	decoy.shadow_enabled = true
	decoy.shadow_caster_mask = 0
	decoy.light_cull_mask = 0
	decoy.light_energy = 0.0
	decoy.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	decoy.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	return decoy


## Coarsens the sun's shadow map as clouds close the sky, `overcast` 0..1 (see SOFT_MAPS).
func _soften_shadows(overcast: float) -> void:
	var soft := shadow_soft
	if soft < 2 and overcast > SOFT_MAPS.x + SOFT_MARGIN:
		soft = 2
	if soft < 4 and overcast > SOFT_MAPS.y + SOFT_MARGIN:
		soft = 4
	if soft > 2 and overcast < SOFT_MAPS.y - SOFT_MARGIN:
		soft = 2
	if soft > 1 and overcast < SOFT_MAPS.x - SOFT_MARGIN:
		soft = 1
	if soft != shadow_soft:
		shadow_soft = soft
		_draw_shadow_map()


func _draw_shadow_map() -> void:
	var side := shadow_map if shadow_soft == 1 else mini(shadow_map, SOFT_SIDE / shadow_soft)
	# The sun's decoy (_decoy) shares the map with it, side by side.
	if _decoy != null:
		side = mini(side * 2, DECOY_MAP_MAX)
	# Sixteen-bit depth, as the engine's own default map.
	RenderingServer.directional_shadow_atlas_set_size(side, true)


## Grows or melts the ice on the puddles by the air round the player (Warmth.air under
## the open sky) over `delta` seconds; no puddles, no ice.
func _freeze_puddles(delta: float) -> void:
	var clock = game.clock
	if ice_pin >= 0.0:
		puddle_ice = ice_pin
		return
	if clock.puddles <= 0.0 or game.player == null:
		puddle_ice = 0.0
		return
	var air: float = Warmth.air(game.world, clock, game.player.position)
	var step: float = clock.days(delta) / PUDDLE_ICE_DAYS
	if air < PUDDLE_FREEZE:
		puddle_ice = minf(1.0, puddle_ice + step)
	elif air > PUDDLE_THAW:
		puddle_ice = maxf(0.0, puddle_ice - step)


## How thick the hoarfrost should be now by `clock`, with the air `air` round the player
## (see HOAR_FREEZE): the coldest of this night is the air now less the cooling left to
## sunrise (Warmth.daily).
static func hoarfrost_target(clock, air: float) -> float:
	if clock.rain + clock.snowing + clock.hail > 0.05:
		return 0.0
	var clouds := clampf(clock.clouds, 0.0, 1.0)
	var swing := Warmth.DAY_SWING * lerpf(1.0, Warmth.CLOUDED_SWING, clouds)
	var coldest: float = air + Warmth.daily(clock) - swing
	var cold := clampf((HOAR_FREEZE - coldest) / HOAR_DEPTH, 0.0, 1.0)
	var clear := 1.0 - smoothstep(HOAR_CLOUDS.x, HOAR_CLOUDS.y, clouds)
	if clock.frost_soon() and coldest < HOAR_WARN_BELOW:
		# The last mornings before winter are white wherever the nights are not warm, clouds or
		# not: the frosts are coming for the crops (Clock.FROST_WARN_DAYS).
		cold = maxf(cold, HOAR_WARN)
		clear = maxf(clear, HOAR_WARN)
	var s: float = clock.sun_time()
	var when: float
	if s >= HOAR_MELT.x and s < HOAR_EVENING:
		when = 1.0 - smoothstep(HOAR_MELT.x, HOAR_MELT.y, s)
	else:
		when = smoothstep(0.0, 1.0, fposmod(s - HOAR_EVENING, 1.0) / fposmod(HOAR_MELT.x - HOAR_EVENING, 1.0))
	return cold * clear * when


## Eases the hoarfrost toward hoarfrost_target over `delta` seconds (at once when settled).
func _grow_hoarfrost(delta: float) -> void:
	if hoar_pin >= 0.0:
		hoarfrost = hoar_pin
		return
	if game.player == null:
		hoarfrost = 0.0
		return
	var clock = game.clock
	var air: float = Warmth.air(game.world, clock, game.player.position)
	hoarfrost = move_toward(hoarfrost, hoarfrost_target(clock, air), clock.days(delta) / HOAR_EASE_DAYS)


## Eases the dew toward what lies by the rule (Dew.lies) over `delta` seconds.
func _grow_dew(delta: float) -> void:
	if dew_pin >= 0.0:
		dew = dew_pin
		return
	if game.player == null:
		dew = 0.0
		return
	var clock = game.clock
	var air: float = Warmth.air(game.world, clock, game.player.position)
	dew = move_toward(dew, DewRule.lies(clock, air), clock.days(delta) / HOAR_EASE_DAYS)


## How much diamond dust should glitter now by `clock`, with the air `air` round the player
## and the sun's light `sun` (sun_light; see DUST_FROM).
static func diamond_dust_target(clock, air: float, sun: float) -> float:
	if clock.rain + clock.snowing + clock.hail > 0.05:
		return 0.0
	var cold := clampf((DUST_FROM - air) / (DUST_FROM - DUST_FULL), 0.0, 1.0)
	var clear := 1.0 - smoothstep(DUST_CLOUDS.x, DUST_CLOUDS.y, clock.clouds)
	var calm := 1.0 - smoothstep(DUST_WIND.x, DUST_WIND.y, clock.storm_wind)
	return cold * clear * calm * smoothstep(DUST_SUN.x, DUST_SUN.y, sun)


## Eases the diamond dust toward diamond_dust_target over `delta` seconds.
func _grow_diamond_dust(delta: float) -> void:
	if dust_pin >= 0.0:
		diamond_dust = dust_pin
		return
	if game.player == null:
		diamond_dust = 0.0
		return
	var clock = game.clock
	var air: float = Warmth.air(game.world, clock, game.player.position)
	diamond_dust = move_toward(diamond_dust, diamond_dust_target(clock, air, sun_light), clock.days(delta) / DUST_EASE_DAYS)


## Draws the sky of the clock now, `delta` seconds after the last frame. What moves on the screen (the clouds, the
## wind, the surf, the drifting fog and haze, lightning, the torch's flames, the particles following the view) goes
## every frame; what changes over minutes (the light and its colours, the grade, the season's tints, the weather's
## wants) SLOW_STEP seconds apart, by the time gone since (CPU-2), and at once when something switches (slow_due).
func update(delta: float) -> void:
	# The shaders' clock, in place of TIME (ShadowRefresh).
	if game.effects != null:
		game.effects.tick_clock(delta)
		game.effects.step_meteor(delta)
		game.effects.step_whales(delta)
	_slow_time += delta
	_slow_in -= delta
	var slow := _slow_in <= 0.0 or slow_due()
	var slow_delta := _slow_time
	if slow:
		_slow_in = SLOW_STEP if not every_frame else 0.0
		_slow_time = 0.0
		_slow_key = _switches()
	_update_light(slow_delta, slow)
	_run_umbra()
	_update_weather(delta, slow, slow_delta)


## How many seconds apart the slow part of the sky is worked out (update): 10 times a second.
const SLOW_STEP := 0.1
## Seconds until the slow part is worked out again, and seconds gone since it last was (update).
var _slow_in := 0.0
var _slow_time := 0.0
## The switches the slow part was last worked out with (_switches).
var _slow_key := []
## The slow part every frame, as before CPU-2 (the benchmark's case of the old way).
var every_frame := false
## The next update works out the slow part at once (a setting changed, a test set the clock).
var slow_now := false
## The lightning's flash the light was last worked out with (slow_due: once more after it went out).
var _flash_shown := 0.0


## Whether the slow part must be worked out this frame: asked for (slow_now), a lightning flash lighting the land
## (flash, set every frame), or one of the things that switch the light at once changed (_switches).
func slow_due() -> bool:
	if slow_now:
		slow_now = false
		return true
	if flash > 0.0 or _flash_shown > 0.0 or not bolide.is_empty() or _bolide_day > 0.0:
		return true
	return _switches() != _slow_key


## What switches the sky's light at once: going under a roof, a cut level, the first-person view, the light held,
## the settings that hide its parts.
func _switches() -> Array:
	var chunks = game.chunks
	var cut: bool = chunks != null and (chunks.cut_level < game.world.size_y or chunks.layers_on)
	var held: String = game.character.light_held() if game.character != null and game.player != null else ""
	var first: bool = game.view != null and game.view.perspective
	return [chunks != null and chunks.indoor, cut, held, first, game.player != null, rays_on, fog_on, magenta,
		shadows_on, moon_override, ice_pin]


## The light of the sun, the moon, the sky and the torch, the grade and the fog, `delta` seconds after the last time;
## with `slow` false only what moves every frame (the torch's flames).
func _update_light(delta: float, slow := true) -> void:
	if not slow:
		if game.player != null:
			_hold_flames()
		return
	_flash_shown = flash
	var clock = game.clock
	# The sun goes by the hours of the season's day (see Clock.sun_time).
	var time_of_day: float = clock.sun_time()
	var h := -cos(time_of_day * TAU)
	sun_height = h
	daylight = clock.daylight()
	moon = moon_override if moon_override >= 0.0 else clock.moon()
	# Clouds hide the moon; snow on the ground gives its light back.
	var overcast: float = maxf(clock.overcast(), ASH_DIMS * ash)
	_soften_shadows(overcast)
	var moonlight: float = clock.moonlight(moon)
	var lies := smoothstep(SNOW_LIES.x, SNOW_LIES.y, clock.snow)
	var snowy := lies * (1.0 - daylight)
	# Low warm light near sunrise and sunset, full light at midday.
	var golden := clampf(1.0 - absf(h) * 3.0, 0.0, 1.0) if h > -0.25 else 0.0
	var storm_eve: bool = time_of_day > 0.5 and clock.storm_coming()
	red_sky = move_toward(red_sky, 1.0 if storm_eve else 0.0, delta / RED_SKY_EASE)
	sun_red = red_sky * golden
	# The sun and the moon fade out towards the horizon, so the light swaps from one
	# to the other while neither shines and the shadows never jump; the long shadows
	# of a low sun come in faint and grow with the light.
	var rise := smoothstep(0.0, 0.3, absf(h))
	# The sun and the moon move in steps: a shadow map drawn anew from a light turned a
	# little every frame puts the texels of each shadow's edge in other places each time,
	# and the edges shimmer as they creep.
	var sun_time := floorf(time_of_day * sun_steps) / sun_steps if sun_steps > 0 else time_of_day
	var low: float = clock.low_sun()
	if h > 0.0:
		# The sun crosses the southern sky from east to west, a little off south at
		# noon so shadows fall to the side and stay visible.
		var way := SUN_HIGH.lerp(SUN_LOW, low)
		_aim_sun((sun_time - 0.5) * 180.0 - 25.0, lerpf(way.x, way.y, -cos(sun_time * TAU)))
		sun.light_color = SUN_COLOR.lerp(LOW_SUN_COLOR, low).lerp(Color(1.0, 0.6, 0.38), golden).lerp(RED_SUN, sun_red)
		# The sun keeps its light and long shadows till it is nearly down (SUN_SETS), so the evening's light has a source.
		sun.light_energy = 0.85 * smoothstep(0.0, SUN_SETS, h) * lerpf(1.0, LOW_SUN_GAIN, low)
		if clock.eclipse > 0.0:
			# A thin sun lights whiter and colder, and no warm haze is left in it.
			sun.light_color = sun.light_color.lerp(ECLIPSE_SUN, 0.8 * smoothstep(0.2, 0.9, clock.eclipse))
			sun.light_energy *= eclipse_sun(clock.eclipse)
		_update_rays(rise, golden, sun_red)
	else:
		_update_rays(0.0, 0.0)
		_aim_sun((fmod(sun_time + 0.5, 1.0) - 0.5) * 180.0 - 25.0, lerpf(14.0, 50.0, cos(sun_time * TAU)))
		sun.light_color = Color(0.6, 0.7, 1.0)
		sun.light_energy = moon_energy(rise, moonlight)
		if snowy > 0.0:
			sun.light_color = sun.light_color.lerp(SNOW_MOON, snowy)
			sun.light_energy *= lerpf(1.0, SNOW_MOON_SHARE, snowy)
	_light_bolide()
	_yield_moon(h, delta)
	# The interface's glint (UiLight): as bright as the sun's or the moon's light, dimmed by clouds.
	if h > 0.0:
		_ui_glow = Vector3(minf(sun.light_energy / 0.85, 1.0) * (1.0 - 0.8 * overcast), 0.0, 1.0 if golden > 0.4 or sun_red > 0.3 else 0.0)
	else:
		_ui_glow = Vector3(sun.light_energy / 0.35 * 0.75, 1.0, 0.0)
	_aim_ui()
	var casters := sun_casters(sun.light_energy)
	if sun.shadow_caster_mask != casters:
		sun.shadow_caster_mask = casters
	# Out while it gives no light (hide_dark), lit again as soon as it does; set only as that changes, so a part the
	# test settings hide (RenderToggles) stays hidden. The warm-up builds the shaders of a world without it
	# (ShaderWarmup.wanted), and its light was 0: the picture stays the same.
	var out := hide_dark and sun.light_energy <= 0.0
	if out != dark:
		dark = out
		sun.visible = not out
	var night := (1.0 - daylight) * (1.0 - _bolide_day * BOLIDE_SKY)
	# A moonless night is dark blue (the user's ask 2026-12-05), lit only by fires and the torch.
	var night_ambient := Color(0.11, 0.15, 0.34).lerp(Color(0.16, 0.2, 0.36), minf(moonlight, 1.0))
	night_ambient = night_ambient.lerp(SNOW_AMBIENT_DARK.lerp(SNOW_AMBIENT, minf(moonlight, 1.0)), lies)
	var night_energy := lerpf(0.85, 0.9, minf(moonlight, 1.0))
	# Twilight: while neither the sun nor the moon is high enough to light, the sky still glows warm, so dawn and
	# dusk stay between day and a moonlit night instead of falling darker than both (the user's pick 2026-12-05).
	twilight = (1.0 - smoothstep(0.0, TWILIGHT_SPAN, absf(h))) * clampf(1.0 - 0.75 * overcast, 0.0, 1.0)
	# The environment's colours and light are written only when they change: each write goes to
	# the renderer, and by day and by night they stay as they are.
	var ambient_color := DAY_AMBIENT.lerp(LOW_SUN_AMBIENT, low * lies * (1.0 - overcast)).lerp(Color(0.6, 0.5, 0.6), golden).lerp(night_ambient, night).lerp(TWILIGHT_AMBIENT, twilight * 0.6).lerp(RED_AMBIENT, sun_red * 0.5)
	var hidden_sun: float = smoothstep(0.93, 1.0, clock.eclipse) if h > 0.0 else 0.0
	ambient_color = ambient_color.lerp(ECLIPSE_AMBIENT, hidden_sun)
	var ambient_energy := lerpf(0.45, night_energy, night) + TWILIGHT_GLOW * twilight + flash * 1.5
	if env.ambient_light_color != ambient_color:
		env.ambient_light_color = ambient_color
	if env.ambient_light_energy != ambient_energy:
		env.ambient_light_energy = ambient_energy
	# For the Mobile renderer (Android) to light as Compatibility does (compat_sun in
	# common.gdshaderinc): the ambient light in linear, and whether the sun has a shadow.
	var ambient := ambient_color.srgb_to_linear() * ambient_energy
	_global(&"ambient_light", Vector3(ambient.r, ambient.g, ambient.b))
	# The sun put out for the dark (`dark`) keeps it: the shaders take its light as before, of which there is none.
	_global(&"sun_shadowed", 1.0 if sun.shadow_enabled and (sun.visible or dark) else 0.0)
	# The decoy draws its empty pass while the sun casts (see _decoy).
	if _decoy != null and _decoy.shadow_enabled != sun.shadow_enabled:
		_decoy.shadow_enabled = sun.shadow_enabled
	var background := Color(0.2, 0.32, 0.38).lerp(Color(0.04, 0.06, 0.12).lerp(Color(0.015, 0.025, 0.08), 1.0 - minf(moonlight, 1.0)), night)
	sun_light = daylight * (1.0 - 0.35 * overcast)
	# Snow in clear sun is lighter and softer (see snow_sun in common.gdshaderinc).
	_global(&"snow_sun", daylight * (1.0 - overcast) * (1.0 - overcast))
	sky_light = clock.sky_light(moon)
	lamp_sky = lerpf(sky_light, lamps_sky(daylight, moonlight, overcast), lies)
	_global(&"lamp_open", lamp_open(lamp_sky))
	if game.effects != null:
		game.effects.over_snow = snowy
	# Levels far below the player fade into the background outdoors and into darkness
	# under a roof (see depth_fade in common.gdshaderinc).
	var cut_on: bool = game.chunks.cut_level < game.world.size_y or game.chunks.layers_on
	var haze := (Color(0.025, 0.02, 0.016) if cut_on else background).srgb_to_linear()
	_global(&"depth_haze", Vector3(haze.r, haze.g, haze.b))
	# Under any cut the background shows only through rock opened with no face behind
	# it: inside the rock the layers thin out past the map of solid cells, and for a
	# frame or two where the caps of a new cut level
	# are still being built. It is black, as the rock's section away from the player,
	# not the sky's blue, which flickered in stripes on a walk through a cave.
	if cut_on:
		background = Color(0.01, 0.01, 0.01)
	background = _first_person_sky(night, cut_on, background)
	if magenta:
		background = Color.MAGENTA
	if env.background_color != background:
		env.background_color = background
	if game.player != null:
		_update_torch(delta)
	_update_grade(golden, (1.0 - daylight) * (1.0 - _bolide_day), minf(moonlight, 1.0))
	_update_fog(golden, minf(moonlight, 1.0), delta)


## The light of a sun nearly covered by the moon, and the sky's own light once it is covered whole.
const ECLIPSE_SUN := Color(0.86, 0.93, 1.0)
const ECLIPSE_AMBIENT := Color(0.3, 0.34, 0.58)


## The share of its own light the sun keeps with `covered` of it behind the moon: next to none at the whole of it,
## but some, so that it is never put out (hide_dark) and the night's shaders are not asked for by day.
static func eclipse_sun(covered: float) -> float:
	return 1.0 - 0.45 * smoothstep(0.15, 0.93, covered) - 0.52 * smoothstep(0.93, 0.995, covered)


## The edge of the moon's shadow crosses the picture while so much of the sun is covered, from and to; behind it the land is
## as dark at once as it is with the sun covered whole (UMBRA_LEFT, the share of the picture's light then).
const UMBRA_RUNS := Vector2(0.93, 0.955)
const UMBRA_LEFT := 0.43
## Between these shares covered the light itself goes down to that (eclipse_sun, the ambient light, the grade).
const LIGHT_GOES := Vector2(0.93, 1.0)
## The share of the light the shadow of the grade takes at its strongest (grade.gdshader's color of it).
const UMBRA_TAKES := 0.59
## The last of that shadow goes between these shares covered: the light is all gone a little before the whole of the sun is.
const UMBRA_ENDS := Vector2(0.984, 0.993)
## Which way over the land it runs (x east, z south), and how far past the picture's middle it begins, a share of the picture's
## longer side.
const UMBRA_WAY := Vector2(0.96, 0.29)
const UMBRA_HALF := 0.62
var _umbra := Vector4.ZERO


## How strong the shadow of the grade is with `covered` of the sun behind the moon (1 none of the light gone yet): as the light
## itself goes the shadow gives way by just as much, so the dark behind its edge stays one and the same. Both went down each
## at its own pace before, and the land brightened and darkened again on the way in and on the way out (the user, 2026-12-28).
static func umbra_strength(covered: float) -> float:
	var light := lerpf(1.0, UMBRA_LEFT, smoothstep(LIGHT_GOES.x, LIGHT_GOES.y, covered))
	return clampf((1.0 - UMBRA_LEFT / light) / UMBRA_TAKES, 0.0, 1.0) * (1.0 - smoothstep(UMBRA_ENDS.x, UMBRA_ENDS.y, covered))


## The moon's shadow runs over the land as the last of the sun goes, and off it as the first comes back (grade.gdshader
## umbra), by the share covered now alone: nothing of it under a roof or a cut, or seen from the eyes.
func _run_umbra() -> void:
	var e: float = game.clock.eclipse
	var u := Vector4.ZERO
	if e > UMBRA_RUNS.x and e < LIGHT_GOES.y and not game.chunks.indoor and not game.view.perspective:
		var way := Vector2(UMBRA_WAY.dot(PixelView.right), -UMBRA_WAY.dot(PixelView.up)).normalized()
		var half: float = maxf(game.view.image_size.x, game.view.image_size.y) * UMBRA_HALF
		var edge := lerpf(-half, half, clampf(inverse_lerp(UMBRA_RUNS.x, UMBRA_RUNS.y, e), 0.0, 1.0))
		if game.clock.eclipse_passing():
			way = -way
		u = Vector4(way.x, way.y, edge, umbra_strength(e))
	if u != _umbra:
		_umbra = u
		var grade: ShaderMaterial = game.view.grade_mat
		grade.set_shader_parameter("umbra", u)


## The light round the player in the dark (Player.torch): a torch held (an item with
## `light`, see Character.light_held) lights as far as its `light` (two of them
## TWO_TORCHES farther) and flickers, and casts shadows; without one only a faint glow of GLOW_RANGE shows the player and the
## cells beside them, or the glow of a thing worn (Character.light_worn: a crystal pendant)
## in its own colour as far as its `worn_light`; in the first minutes after a death a soft light of their own (WayBack).
func _update_torch(delta: float) -> void:
	var player = game.player
	# The darker round the player, the brighter: at night, deeper in a cave (lamp_gain).
	# Under a roof that goes on round (a room, a cave), not under a porch's eaves (Effects.sheltered).
	var roofed: bool = game.effects.sheltered(player.position)
	var dark := lamp_gain(player.position.y + WorldData.CELL, roofed)
	var unseen := darkness(player.position.y + WorldData.CELL, roofed)
	# (The fires near looked for only when it is dark at all: by day it is nothing.)
	if dark > 0.0:
		var left: float = 1.0 - game.effects.torch_off(player.position)
		dark *= left
		unseen *= left
	var back := way_back.step(delta, unseen)
	var held: String = game.character.light_held() if game.character != null else ""
	if held != "" and Items.flame(held) and player.dived():
		# A flame gives no light under the water.
		held = ""
	player.torch_lit = held != ""
	# Fireflies in a jar held burned down to the empty jar: they fly off out of it.
	if held != _held and Items.blinks(_held) and game.character != null and game.character.held() == Items.burns_to(_held):
		game.effects.release_fireflies(player.position + Vector3(0.0, 0.8 * WorldData.CELL, 0.0))
	_held = held
	_hold_flames()
	# Beside a fire with a real shadow none (but on «очень высокое», Effects.all_real).
	var shadows: bool = player.torch_lit and dark > 0.0 and game.effects.shadows \
			and (game.effects.all_real or not game.effects.fire_shadowing)
	# The shadow and the range are set only when they change: each write re-pairs the
	# light and marks its cube shadow dirty, redrawn then (the energy is free).
	if player.torch.shadow_enabled != shadows:
		PixelView.real_shadow(player.torch, shadows)
	game.effects.own_torch = player.torch
	var casters: int = player.TORCH_CASTERS | PixelView.plant_casters
	if player.torch.shadow_caster_mask != casters:
		player.torch.shadow_caster_mask = casters
	var energy := GLOW_ENERGY
	var reach := PixelView.light_range(GLOW_RANGE)
	if player.torch_lit:
		var two: bool = game.character.lights_held().size() > 1
		# A cold light (Items.cold_light: glowing mushrooms in a jar) shines steady in its own colour, as far in water.
		var flame := Items.flame(held)
		reach = PixelView.light_range(Items.get_item(held).light * (TWO_TORCHES if two else 1.0)
			* (SWIMMING_TORCH if flame and game.player.swimming() else 1.0))
		_flicker_clock -= delta
		if _flicker_clock <= 0.0:
			_flicker_clock = 0.09
			_flicker = rng.randf_range(0.88, 1.05) if flame else 1.0
		energy = TORCH_ENERGY * _flicker * charge_gain(game.character.burn_left(held))
		var tint: Color = player.light_of(held)
		if player.torch.light_color != tint:
			player.torch.light_color = tint
	else:
		var worn: String = game.character.light_worn() if game.character != null else ""
		if worn != "":
			reach = PixelView.light_range(maxf(Items.worn_light(worn), GLOW_RANGE))
			energy = WORN_ENERGY
		var tint: Color = player.light_of(worn)
		if back > 0.0:
			# Come back from a death: the soft light of the first minutes, over the glow (WayBack). Its reach goes
			# in steps as it goes out: each write re-pairs the light.
			reach = maxf(reach, PixelView.light_range(snappedf(lerpf(GLOW_RANGE, WayBack.REACH, back), 0.25)))
			energy = maxf(energy, lerpf(GLOW_ENERGY, WayBack.ENERGY, back))
			tint = tint.lerp(WayBack.TINT, back)
		if worn == "" and player.dived():
			# In the dark of deep water the glow round one is the water's, not a flame's.
			tint = DIVE_GLOW
		if player.torch.light_color != tint:
			player.torch.light_color = tint
	PixelView.set_light_range(player.torch, reach)
	player.torch.light_energy = energy * dark * (game.effects.shadow_energy if shadows else 1.0)
	# Out by day: a light of no energy still takes one of the few lights a phone gives each
	# mesh (PixelView.MOBILE_LIGHTS), and the fire by the player went unlit on them.
	var on: bool = player.torch.light_energy > 0.001
	if player.torch.visible != on:
		player.torch.visible = on
	if shadows:
		PixelView.twin_follow(player.torch, energy * dark)


## The light held when the torch was last worked out (_update_torch).
var _held := ""
## The light and the sparks of the first minutes after a death.
var way_back: WayBack


## Holds them on whatever the game has, the sack at world point `to` (INF: let go): the benchmark, the pictures.
func hold_way_back(to: Vector3) -> void:
	way_back.pin = to


## The flames of the light held, where the hands hold them this frame (Player.flames_at).
func _hold_flames() -> void:
	var player = game.player
	game.effects.hold_flames(player.flames_at, player.torch_lit, player.flames_behind, _held)
	game.effects.nock_shot(0, player.shot_head())


## The sky's light that comes down to height `y`, 0..1 (see lamp_gain).
func light_at(y: float) -> float:
	return sky_light * pow(_sea_bright(y), 2.2)


## The sky's light over snow as lamps burn against it (lamp_sky), as Clock.sky_light with the moon's part SNOW_LAMP_MOON.
static func lamps_sky(by_day: float, moonlight: float, overcast: float) -> float:
	return clampf(by_day + SNOW_LAMP_MOON * moonlight * (1.0 - by_day), 0.0, 1.0) * (1.0 - 0.35 * overcast)


## How dark it is at height `y`, under a roof or not, as lamp_gain counts it but by the light there is (sky_light):
## snow under a high moon is light enough to see by, however bright a fire burns on it.
func darkness(y: float, roofed: bool) -> float:
	return _gain(light_at(y), roofed, 0.0)


## How bright a torch, a fire or a light set down at height `y` burns, a share of its
## light at dusk: the darker round it, the brighter. The light round it is the sky's
## (sky_light, over snow lamp_sky) darkened by the depth under the sea's surface as the shaders darken the
## colours (sea_bright, taken to linear as the renderer does, so a cave dims it about as
## much as it looks); under a roof going on round it (`roofed`, Effects.sheltered) it is at most dusk's. By day it is
## `day` (0 for a torch, Effects.DAY_LAMP for fires), at dusk 1, in full darkness DARK_GAIN.
func lamp_gain(y: float, roofed: bool, day := 0.0) -> float:
	return _gain(lamp_sky * pow(_sea_bright(y), 2.2), roofed, day)


static func _gain(around: float, roofed: bool, day: float) -> float:
	if roofed:
		around = minf(around, FULL_LIGHT)
	if around >= FULL_LIGHT:
		return lerpf(day, 1.0, clampf((DUSK_LIGHT - around) / (DUSK_LIGHT - FULL_LIGHT), 0.0, 1.0))
	return lerpf(DARK_GAIN, 1.0, around / FULL_LIGHT)


## How bright a torch or a light set down burns with `left` (0..1) of it still to burn:
## dimmer as it burns down, BURNT_GAIN of a new one's light at the end.
static func charge_gain(left: float) -> float:
	return lerpf(BURNT_GAIN, 1.0, sqrt(clampf(left, 0.0, 1.0)))


## The moon's light: `rise` how far it is up (0 at the horizon, 1 high, see _update_light),
## While the moon is up (`h`, the sun's height, under 0) and a fire, a light set down or the torch casts a real shadow
## (Effects.casting), the moon's shadow fades out and is put off (moon_yields); back on and in once none does, or by
## day. Written only as it changes: each write of shadow_enabled picks other shaders (ShaderWarmup.wanted builds them).
func _yield_moon(h: float, delta: float) -> void:
	var give: bool = moon_yields and moon_gives and not keep_moon_shadow and shadows_on and h <= 0.0 and bolide.is_empty() \
			and game.effects != null and game.effects.casting(game.player)
	var fade := 1.0 if h > 0.0 else delta / MOON_FADE
	_moon_shadow = clampf(_moon_shadow + (-fade if give else fade), 0.0, 1.0)
	var off: bool = give and _moon_shadow <= 0.0
	if off != moon_yielded:
		moon_yielded = off
		sun.shadow_enabled = shadows_on and not off
	if sun.shadow_opacity != _moon_shadow:
		sun.shadow_opacity = _moon_shadow


## How much of the night's colours the meteor turns into the day's this frame (_light_bolide).
var _bolide_day := 0.0
## How much of the night a meteor's light turns into day for each part of it over the moon's, and the most of it; the sky's
## own light turns by BOLIDE_SKY of that, so the shadows stay dark.
const BOLIDE_DAY := 0.55
const BOLIDE_DAY_MOST := 0.85
const BOLIDE_SKY := 0.45
## From how many times the moon's light, as the eye sees both (_seen), up to how many the one light goes over from the moon's
## place and colour to the meteor's: the shadows swing round to it and back, with no jump and no dark between.
const BOLIDE_BLEND := Vector2(0.7, 1.9)


## The meteor's light in place of the sun's or the moon's while it is the brighter (bolide).
func _light_bolide() -> void:
	_bolide_day = 0.0
	if bolide.is_empty():
		return
	var way := (bolide[0] as Vector3).normalized()
	var ours := sun.light_energy * _seen(to_sun)
	var its: float = bolide[2] * _seen(way)
	var own := smoothstep(BOLIDE_BLEND.x, BOLIDE_BLEND.y, its / maxf(ours, 0.03))
	if own <= 0.0:
		return
	_bolide_day = minf(maxf(its - ours, 0.0) * BOLIDE_DAY, BOLIDE_DAY_MOST) * own
	var to: Vector3 = to_sun.slerp(way, own)
	_aim_sun(rad_to_deg(atan2(-to.x, to.z)), rad_to_deg(asin(clampf(to.y, -1.0, 1.0))))
	sun.light_color = sun.light_color.lerp(bolide[1], own)
	sun.light_energy = lerpf(sun.light_energy, bolide[2], own)


## How much of a light that comes from `way` the eye sees on the land: that from behind the one who looks lies on the ground
## and on the sides of things turned to them, that from beyond the picture's top only on the ground.
static func _seen(way: Vector3) -> float:
	var toward := Vector2(-PixelView.up.x, -PixelView.up.y)
	return 0.2 + 0.8 * clampf(way.y * 0.6 + Vector2(way.x, way.z).dot(toward) * 0.6, 0.0, 1.0)


## `moonlight` how bright it shines through the clouds (0 on a moonless night).
static func moon_energy(rise: float, moonlight: float) -> float:
	return 0.35 * rise * minf(moonlight, 1.0)


## What casts into the map of a sun or a moon of light `energy`: SUN_CASTERS, nothing while it
## is too dim for its shadow to show (SHADOW_LEAST), when the pass drew the whole wood's casters for
## no shadow to be seen. The shadow itself stays on: the shaders stay those the warm-up built for
## a world with the sun, and its pass draws nothing, as the decoy's does. At no light at all the
## sun is put out where that saves a pass (hide_dark).
static func sun_casters(energy: float) -> int:
	return SUN_CASTERS if energy >= SHADOW_LEAST else 0


## How much of the sun's and the sky's light comes down to height `y`, as the shaders
## darken it (sea_bright in common.gdshaderinc): less by the test setting «Затемнение за
## уровень» each level under the sea's surface.
func _sea_bright(y: float) -> float:
	return Clock.depth_light(y, game.world.sea_level, game.settings.cut_depth())


## Aims the sun (or the moon) again for the view as it is now: called after the camera has
## moved its view this frame (main.gd, after CameraRig.update). update() aims it with the view
## of the frame before, and while the view turned the light lagged a frame behind the shear,
## so the shadows on walls caught at a grazing light (the sides of a cliff's steps) went out
## in a turn to one side (the user 2026-12-06: only counter-clockwise).
func follow_view() -> void:
	if _aimed.size() > 1:
		_aim_sun(_aimed[0], _aimed[1])
		_aim_ui()


## The light's brightness for the interface's glint (x), whether it is the moon's (y) and
## whether the sun is low and warm (z), from the last update.
var _ui_glow := Vector3(0.75, 0.0, 0.0)
## The direction to the light in the camera's frame (sun_view), from the last aim.
var _light_view := Vector3(-0.4, 0.6, 0.7)


## Tells the interface where the light is (UiLight; it changes only by whole steps).
func _aim_ui() -> void:
	var over := Vector2(to_sun.x, to_sun.z)
	UiLight.aim(Vector2(over.dot(PixelView.right), -over.dot(PixelView.up)), to_sun.y, _ui_glow.x, _ui_glow.y > 0.5,
		_ui_glow.z > 0.5)


## Points the sun (or the moon) from `azimuth` degrees (0 = south, negative = east)
## at `elevation` degrees above the horizon.
func _aim_sun(azimuth: float, elevation: float) -> void:
	# The sun moves in steps and the view turns now and then: aimed only when either
	# changed (each frame it was 0.03 ms of the code on a PC, ~0.2 ms in a phone's browser).
	# Compared one by one: no array made each call (twice a frame, CPU-9).
	var a := _aimed
	if a.size() == 6 and a[0] == azimuth and a[1] == elevation and a[2] == PixelView.up \
			and a[3] == PixelView.right and a[4] == PixelView.squash and a[5] == PixelView.slope:
		return
	_aimed = [azimuth, elevation, PixelView.up, PixelView.right, PixelView.squash, PixelView.slope]
	var az := deg_to_rad(azimuth)
	var el := deg_to_rad(elevation)
	to_sun = Vector3(-sin(az) * cos(el), sin(el), cos(az) * cos(el))
	# The light shines in the drawn world: turned with the view, so the shadows stay
	# where they fall in the default view, while faces are lit as in it (sun_view).
	sun.global_transform.basis = Basis.looking_at(-PixelView.light_dir(to_sun), Vector3.UP)
	var view := PixelView.camera_transform(Vector2.ZERO).basis
	_light_view = view.transposed() * to_sun
	_global(&"sun_view", _light_view)
	# Cloud shadows fall along the light (cloud_light in common.gdshaderinc): how far
	# across the land a shadow moves for each unit of height, no more than CLOUD_SLANT,
	# so a low sun does not smear them over a whole hillside.
	# Set only when the light has moved: the sun moves in steps.
	var slant := (Vector2(to_sun.x, to_sun.z) / maxf(to_sun.y, 0.05)).limit_length(CLOUD_SLANT)
	if slant != cloud_slant:
		cloud_slant = slant
		_global(&"cloud_slant", slant)
	_light_side(azimuth)


## Keeps light_side, the eighth of the sky the light is in, until it is well into the
## next one, so the lit edges of the cells change all at once a few times a day and
## never flicker on a side's border.
func _light_side(azimuth: float) -> void:
	var off := wrapf(azimuth - light_side * 45.0, -180.0, 180.0)
	if absf(off) < 22.5 + LIGHT_SIDE_MARGIN:
		return
	light_side = posmod(roundi(azimuth / 45.0), 8)
	var a := deg_to_rad(light_side * 45.0)
	_global(&"light_side", Vector2(-sin(a), cos(a)))


## Sunlight among the trees (SunRays): beams, patches and dust only in clear weather
## with the sun at a slant (see RAYS_CLEAR, RAYS_SUN), fading in and out smoothly; none
## while anything falls, in fog and under a roof. `rise` is how far the sun is up (0..1).
func _update_rays(rise: float, golden: float, red := 0.0) -> void:
	var rays = game.sun_rays
	if rays == null:
		return
	var clock = game.clock
	var clouds: float = clock.clouds
	# Only under a clear sky (fading out as clouds gather from RAYS_CLEAR) and a sun
	# neither low nor high (RAYS_SUN), fading in and out smoothly.
	var clear := clampf((RAYS_CLEAR.y - clouds) / (RAYS_CLEAR.y - RAYS_CLEAR.x), 0.0, 1.0)
	var height := rad_to_deg(asin(clampf(to_sun.y, -1.0, 1.0)))
	var high := smoothstep(RAYS_SUN.x, RAYS_SUN.y, height) * (1.0 - smoothstep(RAYS_SUN.z, RAYS_SUN.w, height))
	var falling: float = clock.rain + clock.snowing + clock.hail + clock.sand
	if clock.eclipse > 0.0:
		high = maxf(high, smoothstep(0.1, 0.4, clock.eclipse))
	var amount := rise * smoothstep(0.0, 1.0, clear) * high * 0.9 * (1.0 - smoothstep(0.95, 1.0, clock.eclipse))
	amount *= clampf(1.0 - falling * 4.0, 0.0, 1.0) * clampf(1.0 - clock.fog * 1.5, 0.0, 1.0)
	if not rays_on or game.chunks.indoor:
		amount = 0.0
	rays.amount = amount * RAYS_BRIGHTNESS
	# The spots of sun in the trees' shade stay all the day the sun casts a shadow, not only
	# while it slants; smaller as the clouds gather, none in an eclipse (EclipseSuns draws the sun's own pictures there).
	var spots := smoothstep(0.0, 1.0, clear) * smoothstep(SPOTS_SUN.x, SPOTS_SUN.y, height) \
		* clampf(1.0 - falling * 4.0, 0.0, 1.0) * (1.0 - smoothstep(0.02, 0.2, clock.eclipse))
	_global(&"sun_spots", snappedf(spots, 0.05) if rays_on and rise > 0.0 and not game.chunks.indoor else 0.0)
	rays.eclipse = clock.eclipse
	rays.passing = clock.eclipse_passing()
	rays.color = Color(1.0, 0.94, 0.78).lerp(Color(1.0, 0.7, 0.42), golden).lerp(RED_SUN, red).lerp(ECLIPSE_SUN, 0.7 * clock.eclipse)
	rays.to_sun = to_sun


## What of a lamp's light shows under the open sky while the sky lights the land by `light` (see LAMP_OPEN_DAY).
static func lamp_open(light: float) -> float:
	return lerpf(1.0, LAMP_OPEN_DAY, smoothstep(LAMP_OPEN.x, LAMP_OPEN.y, light))


## Eases `mist` toward the mist of the biome under the player, looked up every second, and
## `aurora_land` toward its northern lights.
func _ease_mist(delta: float) -> void:
	mist_clock -= delta
	if mist_clock <= 0.0 and game.player != null and game.world != null:
		mist_clock = 1.0
		var p: Vector3 = game.player.position
		var b: int = game.world.biome_at(floori(p.x / WorldData.CELL), floori(p.z / WorldData.CELL))
		mist_target = 0.0 if b == WorldData.NO_BIOME else Biomes.mist(b)
		_aurora_target = 0.0 if b == WorldData.NO_BIOME else Biomes.aurora(b)
	mist = move_toward(mist, mist_target, delta * MIST_EASE)
	aurora_land = move_toward(aurora_land, _aurora_target, delta * MIST_EASE)


## The fog on the ground (Clock.ground_fog, see fog_at in common.gdshaderinc): the
## weather's or the morning's, and a light one after rain; outdoors only. Its colour
## follows the light, its banks drift slowly with the wind.
func _update_fog(golden: float, moonlight: float, delta: float) -> void:
	var clock = game.clock
	var f: Vector2 = clock.ground_fog()
	var falling: float = clock.rain + clock.snowing + clock.hail + clock.sand
	var calm := clampf(1.0 - falling * 3.0, 0.0, 1.0)
	var wet: float = after_rain * 0.35 * calm
	if wet > f.x:
		f = Vector2(wet, 0.6)
	_ease_mist(delta)
	# A swamp's own mist: thin by day, thick at dawn and at dusk, by the sun's time.
	var t: float = clock.sun_time()
	var low_sun := maxf(smoothstep(0.16, 0.22, t) * (1.0 - smoothstep(0.3, 0.4, t)), smoothstep(0.72, 0.8, t) * (1.0 - smoothstep(0.88, 0.95, t)))
	var marsh := mist * lerpf(0.45, 1.0, low_sun) * calm * clampf(1.0 - clock.storm_wind * 1.2, 0.0, 1.0)
	if marsh > f.x:
		f = Vector2(marsh, lerpf(0.7, 1.4, low_sun))
	var out: bool = not game.chunks.indoor and game.player != null
	var col := Color(0.9, 0.92, 0.96).lerp(Color(1.0, 0.9, 0.8), golden * 0.6)
	# Thick fog by night is as dark as the night, it does not glow.
	col = col * lerpf(lerpf(0.6, lerpf(0.47, 0.6, moonlight), smoothstep(0.5, 0.95, f.x)), 1.1, sky_light)
	if not fog_on or not out:
		f.x = 0.0
	_global(&"fog", minf(f.x, FIRST_PERSON_GROUND_FOG) if game.view != null and game.view.first_person else f.x)
	ground_fog = f.x
	if game.player != null and game.roof != null:
		var whole: bool = game.chunks.cut_level >= game.world.size_y and not game.chunks.layers_on
		_global(&"fog_fill", fog_sea.step(delta, clock.morning_mist() if f.x > 0.0 else 0.0, game.player.position,
			game.roof.low_image, out and whole))
	if f.x <= 0.0:
		return
	col = col.srgb_to_linear()
	_global(&"fog_color", Vector3(col.r, col.g, col.b))
	_global(&"fog_depth", f.y)
	_global(&"fog_sea", (game.gen.sea + 1) * WorldData.CELL if game.gen != null else 0.0)


## The colour grade sets the mood: warm at sunrise and sunset, blue and muted under
## the moon, dark blue without it, grey in rain, cool in winter. Fog,
## blizzards and sand storms lay a drifting haze over the picture.
func _update_grade(golden: float, night: float, moonlight: float) -> void:
	var clock = game.clock
	var rain: float = clock.rain
	var snowing: float = clock.snowing
	var sand: float = maxf(clock.sand, held.get("sand", 0.0))
	var winter: bool = clock.season == Clock.WINTER
	# The twilight's glow holds the night's blue off a while (see TWILIGHT_GLOW).
	var blue := night * (1.0 - 0.6 * twilight)
	var tint := Vector3(1.02, 1.0, 0.97).lerp(Vector3(1.08, 0.97, 0.88), golden).lerp(RED_TINT, red_sky * golden * 0.8) \
		.lerp(Vector3(0.82, 0.92, 1.15), blue)
	var over_snow := smoothstep(SNOW_LIES.x, SNOW_LIES.y, clock.snow) * blue
	tint = tint.lerp(SNOW_TINT, over_snow)
	var saturation := lerpf(lerpf(0.92, 1.05, golden), lerpf(0.65, 0.6, moonlight), blue)
	saturation = lerpf(saturation, SNOW_SATURATION, over_snow)
	var exposure := lerpf(1.0, lerpf(1.0, 1.15, moonlight), night)
	var contrast := 1.06
	var wet_k := clampf(rain + snowing * 0.6 + clock.hail, 0.0, 1.0)
	var rain_k := maxf(clock.wet, wet_k) if not winter else wet_k
	saturation *= 1.0 - 0.3 * rain_k
	tint *= Vector3.ONE.lerp(Vector3(0.95, 0.98, 1.03), rain_k)
	exposure *= 1.0 - 0.08 * rain_k - 0.08 * clampf(rain - 0.5, 0.0, 0.5)
	if winter:
		tint *= Vector3(0.97, 1.0, 1.04)
	exposure *= 1.0 - 0.05 * ash
	saturation *= 1.0 - 0.15 * ash
	exposure += flash * 1.2
	var indoor_k := 0.25 if game.chunks.indoor else 1.0
	# Haze: grey fog, white blizzard, ochre sand; as dark as the sky around it.
	var haze_col := Vector3(0.62, 0.66, 0.7)
	var white := maxf(clampf(snowing * 2.0 - 1.0, 0.0, 1.0), held.get("blizzard", 0.0))
	haze_col = haze_col.lerp(Vector3(0.88, 0.9, 0.94), white).lerp(Vector3(0.78, 0.6, 0.38), sand)
	haze_col = haze_col.lerp(ASH_HAZE, ash)
	haze_col *= lerpf(0.12, 1.0, sky_light)
	# Fog without the «Туман» setting is a plain haze too.
	var fog_haze: float = 0.0 if fog_on else clock.ground_fog().x * 0.6
	var haze_amount := clampf(clock.haze + fog_haze + sand * 0.2 + ASH_THICK * ash, 0.0, 0.85) * indoor_k
	for k: String in held:
		haze_amount = maxf(haze_amount, 0.6 * held[k])
	var grade_mat: ShaderMaterial = game.view.grade_mat
	grade_mat.set_shader_parameter("tint", Color(tint.x, tint.y, tint.z))
	grade_mat.set_shader_parameter("saturation", saturation * (1.0 - 0.3 * sand))
	grade_mat.set_shader_parameter("exposure", exposure)
	grade_mat.set_shader_parameter("contrast", contrast)
	grade_mat.set_shader_parameter("keep_highlights", lerpf(0.0, 0.8, night))
	# The four-colour screen effects (Crt.RETRO_*) see the night lifted, or it is all black.
	grade_mat.set_shader_parameter("retro_lift", lerpf(0.45, 1.0, clampf(sky_light / 0.6, 0.0, 1.0)))
	var deep := Color(0.02, 0.03, 0.09).lerp(Color(0.02, 0.035, 0.11), 1.0 - moonlight)
	grade_mat.set_shader_parameter("shadow_tint", Color(0.0, 0.01, 0.04).lerp(deep, night))
	grade_mat.set_shader_parameter("haze_color", Color(haze_col.x, haze_col.y, haze_col.z))
	grade_mat.set_shader_parameter("haze_amount", haze_amount)
	# Fog lies in banks; a storm is thick everywhere and streams with the wind.
	grade_mat.set_shader_parameter("haze_patchy", lerpf(0.7, 0.3, maxf(sand, white)))


## A new season began on the server (see Clock.next_season): the player is told. The
## rule of the season (bushes, twigs, grass) is the session's (Session._init).
func on_season(season: int) -> void:
	Journal.debug("game", "season: %s" % Clock.SEASON_IDS[season])
	game.hud.toast(["[spring_has_come]", "[summer_has_come]", "[autumn_has_come]", "[winter_has_come]"][season])


## How withered the grass is by the season and how far it has gone: green all summer,
## yellowing through the autumn, pale straw in the first days of winter and all winter
## long, green again over the first weeks of spring.
static func wither_target(clock) -> float:
	var part: float = clock.season_part()
	match clock.season:
		Clock.SPRING:
			return 1.0 - smoothstep(0.0, WITHER_SPRING, part)
		Clock.AUTUMN:
			return WITHER_AUTUMN * smoothstep(0.15, 1.0, part)
		Clock.WINTER:
			return lerpf(WITHER_AUTUMN, 1.0, smoothstep(0.0, WITHER_WINTER, part))
	return 0.0


## Name of the HUD icon for the sky now: the weather, or the moon by its phase at
## night when the sky is clear.
func icon() -> String:
	var name: String = game.clock.weather_icon()
	if name == "sun_cloud" and daylight <= 0.35:
		return "cloud"
	if name != "sun":
		return name
	if daylight > 0.35:
		return "sun"
	return "moon_full" if moon > 0.7 else ("moon" if moon > 0.2 else "moon_new")


## Which flowers bloom in `season` at `part` of it (flower_season): none in winter; spring's come up one by one in
## the first FLOWERS_WAKE of spring and give way to summer's at its end, summer's to autumn's at the end of summer.
static func flower_target(season: int, part: float) -> float:
	match season:
		Clock.WINTER:
			return -1.0
		Clock.AUTUMN:
			return 2.0
		Clock.SPRING:
			return -1.0 + smoothstep(0.0, FLOWERS_WAKE, part) + smoothstep(1.0 - FLOWERS_TURN, 1.0, part)
	return 1.0 + smoothstep(1.0 - FLOWERS_TURN, 1.0, part)


## How much of the trees' blossom is out in `season` at `part` of it (BLOSSOM_AMOUNT, gone in spring by BLOSSOM_END).
static func blossom_target(season: int, part: float) -> float:
	if season == Clock.SPRING:
		return 1.0 - smoothstep(BLOSSOM_END - 0.1, BLOSSOM_END, part)
	return BLOSSOM_AMOUNT[season]


## A fruit tree's fruit in `season` at `part` of it (fruit_ripe): x how ripe (Trees.fruit_ripeness), y how much of it
## hangs (set in spring past Trees.FRUIT_SET, then as the berries: BERRY_AMOUNT).
static func fruit_target(season: int, part: float) -> Vector2:
	var t := Trees.fruit_ripeness(season, part)
	if season == Clock.SPRING:
		return Vector2(t, smoothstep(Trees.FRUIT_SET - 0.04, Trees.FRUIT_SET + 0.04, part))
	return Vector2(t, BERRY_AMOUNT[season])


## The weather `delta` seconds after the last frame: with `slow` also what changes over minutes (the season's tints,
## the wet, the snow, the sea's glow), `slow_delta` seconds after it was last worked out (update).
func _update_weather(delta: float, slow := true, slow_delta := delta) -> void:
	var clock = game.clock
	var season: int = clock.season
	var w: Dictionary = Clock.WEATHERS[clock.weather]
	# (A thunderstorm whose front has not come here yet only flashes from afar.)
	_update_lightning(delta, w.get("lightning", 0.0) > 0.0 and season != Clock.WINTER
		and not (game.player != null and HeatLightning.waits(clock, game.player.position)))
	heat.step(delta, clock, daylight)
	_update_wind(delta)
	if slow:
		_slow_weather(slow_delta)
	if game.player != null:
		game.effects.update(delta, game.view.cam_target, game.player.position.y, self, clock, game.chunks.indoor, slow)
		ash = game.effects.ash_now()
		_global(&"ash_lies", game.effects.ash_on_trees())
		var wisps = game.effects.wisps
		wisps.world = game.world
		wisps.update(delta, game.view.cam_target, game.player.position, smoothstep(0.6, 0.15, daylight),
			clock.season == Clock.WINTER, game.effects.enabled)
		var fx = game.effects
		var indoor: bool = game.chunks.indoor
		if fx.air != null:
			fx.air.update(delta, self, clock, indoor)
		if fx.water != null:
			fx.water.update(delta, self, clock, indoor)
		if fx.nature != null:
			fx.nature.update(delta, self, clock, indoor)
		if fx.splashes != null:
			fx.splashes.update(delta, clock, indoor)
		if fx.land_steam != null:
			fx.land_steam.update(delta, clock, indoor)
		if fx.hot_springs != null:
			fx.hot_springs.update(delta, clock, indoor)
		if fx.dive != null:
			fx.dive.update(delta, maxf(sky_light, flash))
		if fx.wall != null:
			fx.wall.update(delta, self, clock, indoor)
		if fx.near != null:
			fx.near.update(delta, self, clock, indoor)


## The storm's wind (Clock.storm_wind) from which the picture's edges blur and by which they blur in full: hail, a downpour,
## a thunderstorm, a blizzard and a sand storm do, rain does not (the user's pick 2026-12-26: at the edges and in gusts).
## How much of the blur is left between two gusts, and the gust's most (_update_wind).
const STORM_BLUR := Vector2(0.85, 1.1)
const LULL_BLUR := 0.15
const GUST_MOST := 0.65


## How much a storm of `wind` blurs the picture's edges at this moment of its `gust`, 0..1; not at all in a `weather`
## (Clock.WEATHERS) whose air stays clear.
static func storm_blur(wind: float, gust: float, weather := {}) -> float:
	if weather.get("clear_air", false):
		return 0.0
	return smoothstep(STORM_BLUR.x, STORM_BLUR.y, wind) * lerpf(LULL_BLUR, 1.0, smoothstep(0.1, 0.8, gust / GUST_MOST))


## What the wind moves every frame, `delta` seconds after the last: its gusts, the clouds, the storm's haze, the
## ground fog's banks and the surf.
func _update_wind(delta: float) -> void:
	var clock = game.clock
	wind_clock += delta
	var storm_wind: float = clock.storm_wind
	var gust := 0.25 + 0.25 * sin(wind_clock * 0.35) + 0.15 * sin(wind_clock * 1.3)
	var dir: Vector2 = clock.wind_dir()
	var strength := gust * (1.0 + storm_wind * 0.5) + storm_wind
	var wind := dir * strength + Vector2(-dir.y, dir.x) * 0.15
	if blow != Vector2.ZERO:
		blow = blow * exp(-delta / BLOW_FADES) if blow.length() > 0.05 else Vector2.ZERO
		wind += blow
	wind_now = dir * strength + blow
	var cloud_step := (dir * 0.6 + Vector2(0.0, 0.25)) * delta * (1.0 + strength)
	cloud_pos -= cloud_step
	# A storm's haze streams faster than the clouds, the stronger the wind.
	haze_drift -= cloud_step * Vector2(1.5, 0.6) * (1.0 + 3.0 * storm_wind)
	haze_drift = Vector2(fposmod(haze_drift.x, HAZE_WRAP), fposmod(haze_drift.y, HAZE_WRAP))
	if game.view != null:
		give(game.view.grade_mat, &"haze_offset", haze_drift)
		# None under a roof, in a cave or without the life in the air.
		var fx = game.effects
		var out: bool = not game.chunks.indoor and fx != null and fx.near.on
		game.view.blur_by_storm(delta, storm_blur(storm_wind, gust, clock.WEATHERS[clock.weather]) if out else 0.0)
		if game.view.storm_blur > 0.0:
			_rain_over_blur(delta, dir, storm_wind, fx.wall.everywhere(clock) if out and fx.wall != null else 0.0)
	# The ground fog's banks drift only while there is fog (the slow part sets ground_fog).
	if ground_fog > 0.0:
		fog_drift -= dir * delta * (0.15 + 0.3 * storm_wind)
		_global(&"fog_drift", fog_drift)
	if game.tracks != null:
		game.tracks.set_fog(ground_fog, fog_drift, Vector2.DOWN.rotated(deg_to_rad(light_side * 45.0)))
	_global(&"cloud_offset", cloud_pos)
	_global(&"wind", wind)
	update_waves(delta)
	_global(&"wave_rough", wave_rough)
	update_surf(delta, storm_wind)
	_global(&"surf_sea", Vector2(surf_clock, sea_rough))


## Gives the grade the rain to draw over the edges a storm blurs (grade.gdshader `storm_rain`): the blur washes out the streaks,
## a pixel wide, and the rain seemed to stop with each gust.
func _rain_over_blur(delta: float, dir: Vector2, wind: float, rain: float) -> void:
	_rain_clock = fposmod(_rain_clock + delta, 600.0)
	var falls := RainWall.falls(dir, wind)
	var mat: ShaderMaterial = game.view.grade_mat
	give(mat, &"storm_rain", Vector4(falls.x, falls.y, _rain_clock, smoothstep(0.15, 0.9, rain)))
	give(mat, &"storm_near", 1.0 if game.effects.deep else 0.0)
	give(mat, &"storm_rain_light", clampf(maxf(sky_light, flash), 0.12, 1.0))


## The clock was set by hand (the photo mode's sky, PhotoMode): the season's colours, the leaves, the snow
## and the wet ground take it at once, not over minutes, and the light, the sea and the waves on the water
## are worked out on the next frame.
func settle() -> void:
	red_sky = 0.0
	wave_rough = -1.0
	_sea_known = false
	_slow_weather(1000.0)
	after_rain = 1.0 if game.clock.rain > 0.2 else 0.0
	slow_now = true


## What the weather changes over minutes, `delta` seconds after it was last worked out (_update_weather).
func _slow_weather(delta: float) -> void:
	var clock = game.clock
	var season: int = clock.season
	var k2 := minf(1.0, delta * 0.4)
	foliage = foliage.lerp(FOLIAGE[season], k2)
	grass = grass.lerp(GRASS[season], k2)
	grass_wither = lerpf(grass_wither, wither_target(clock), k2)
	# The autumn wind strips the leaves early, down to what winter leaves.
	var leaves: float = LEAF_AMOUNT[season]
	if season == Clock.AUTUMN:
		leaves = lerpf(leaves, LEAF_AMOUNT[Clock.WINTER], clock.leaf_fall)
	leaf_amount = lerpf(leaf_amount, leaves, k2)
	# The 3D trees going bare show their twigs and snow while the leaves go: the chunks' trees drawn again then.
	if TreeVolumes.set_leaves(leaf_amount) and game.get("chunks") != null:
		game.chunks.refresh_trees("leaves")
	berry_amount = lerpf(berry_amount, BERRY_AMOUNT[season], k2)
	# The trees whose ripe fruit has all been picked are drawn without it (TreeVolumes.fruit_picked).
	if TreeVolumes.set_fruit(season) and game.get("chunks") != null:
		game.chunks.refresh_trees("fruit")
	blossom_amount = lerpf(blossom_amount, blossom_target(season, clock.season_part()), k2)
	fruit_ripe = fruit_ripe.lerp(fruit_target(season, clock.season_part()), k2)
	# Winter takes the flowers at once (they are gone under the snow and in the withered grass already).
	var flowers := flower_target(season, clock.season_part())
	flower_season = flowers if absf(flowers - flower_season) > 1.0 else lerpf(flower_season, flowers, k2)
	if clock.rain > 0.2:
		after_rain = 1.0
	else:
		after_rain = maxf(0.0, after_rain - clock.days(delta) / AFTER_RAIN_DAYS)
	_global(&"snow_amount", clock.snow)
	_global(&"snow_line", (game.world.sea_level + WorldData.SNOW_LINE) * WorldData.CELL)
	_global(&"wetness", clock.wet)
	_freeze_puddles(delta)
	_grow_hoarfrost(delta)
	_global(&"hoarfrost", hoarfrost)
	_grow_dew(delta)
	_global(&"dew", Vector2(dew, sun_light))
	_grow_diamond_dust(delta)
	_global(&"puddles", Vector3(0.0 if clock.season == Clock.WINTER else clock.puddles, clock.rain, puddle_ice))
	_global(&"foliage_tint", foliage)
	_global(&"grass_tint", grass)
	_global(&"grass_wither", grass_wither)
	_global(&"leaf_amount", leaf_amount)
	# Fallen leaves lie under the crowns as the trees lose them, under the snow in
	# winter, and are gone as the trees leaf out again.
	litter = clampf((1.0 - leaf_amount) / (1.0 - LEAF_AMOUNT[Clock.WINTER]), 0.0, 1.0)
	if season == Clock.AUTUMN:
		# They gather as they fall: hardly any on its first days (LeafFall drops them one by one).
		litter *= lerpf(0.1, 1.0, smoothstep(0.0, LITTER_FULL, clock.season_part()))
	_global(&"leaf_litter", litter)
	_global(&"berry_amount", berry_amount)
	_global(&"blossom_amount", blossom_amount)
	_global(&"fruit_ripe", fruit_ripe)
	_global(&"flower_season", flower_season)
	_global(&"night_glow", smoothstep(0.6, 0.15, daylight))
	# The sea glows where the surf breaks on warm nights (plankton, water.gdshader):
	# in summer, a little at the ends of spring and autumn, never on ice.
	var warm_sea: float = [SEA_GLOW_SPRING, 1.0, SEA_GLOW_AUTUMN, 0.0][clock.season]
	if not glowing_night(clock.day, clock.time_of_day):
		warm_sea = 0.0
	_global(&"shrooms", clock.shrooms)
	_global(&"autumn_shrooms", Clock.autumn_wave(clock.season, clock.season_part()))
	_global(&"phenomenon_bloom", clock.calendar.bloom(clock))
	_global(&"sun_heads", heads_way(clock.sun_time()))
	_global(&"sea_glow", smoothstep(0.5, 0.1, daylight) * warm_sea * (1.0 - clock.ice()))
	_global(&"cloud_cover", clock.clouds)
	give(game.water_mat, &"ice_amount", clock.ice())
	if game.tracks != null:
		game.tracks.snow = clock.snow
		game.tracks.wet = clock.wet
		game.tracks.snowing = clock.snow_fills()
		game.tracks.days = clock.day + clock.time_of_day
	if game.drifts_root != null:
		# The terrain shader shrinks them as the snow melts (drift_size).
		game.drifts_root.visible = clock.snow > 0.3


## Moves the roughness of the wind's waves `delta` seconds on towards what the wind blowing now raises (see WAVE_WIND).
func update_waves(delta: float) -> void:
	var rough := clampf(inverse_lerp(WAVE_WIND.x, WAVE_WIND.y, wind_now.length()), 0.0, 1.0)
	if wave_rough < 0.0:
		wave_rough = rough
	wave_rough = lerpf(wave_rough, rough, minf(1.0, delta / (WAVE_RISE if rough > wave_rough else WAVE_FALL)))


## Moves the surf's clock and the sea's roughness `delta` seconds on, the weather's wind
## being `storm_wind` (see SURF_PERIOD): at once the first time.
func update_surf(delta: float, storm_wind: float) -> void:
	var rough := clampf(storm_wind / SEA_STORM_WIND, 0.0, 1.0)
	sea_rough = lerpf(sea_rough, rough, minf(1.0, delta / SEA_SETTLE)) if _sea_known else rough
	_sea_known = true
	surf_clock = fmod(surf_clock + delta / lerpf(SURF_PERIOD, SURF_PERIOD_STORM, sea_rough), SURF_WRAP)


## One flash of heat lightning now, whatever the weather («Эффекты и явления»).
func flash_afar() -> void:
	heat.flash()


## The benchmark holds a flash of heat lightning (HeatFlashes.held).
func hold_heat(on: bool) -> void:
	heat.held = on


## Lightning in a storm: every few seconds a flash, sometimes twice, and a bolt
## striking somewhere on the screen.
func _update_lightning(delta: float, on: bool) -> void:
	flash = move_toward(flash, 0.0, delta * 5.0)
	flash_clock -= delta
	if flash_clock > 0.0:
		return
	if not on:
		flash_clock = 1.0
		return
	flash_clock = rng.randf_range(3.0, 11.0)
	# A quick second flicker now and then.
	if rng.randf() < 0.4:
		flash_clock = rng.randf_range(0.12, 0.25)
	flash = rng.randf_range(0.6, 1.0)
	var last := flash_clock > 1.0
	# A bolt on the screen with the last flicker; its thunder at once and at its loudest.
	var struck: bool = last and game.player != null and not game.chunks.indoor and rng.randf() < 0.7
	if struck:
		game.effects.strike(game.view.cam_target, game.player.position.y, flash)
	if last and game.sound.nature != null:
		# One thunder a lightning: for its last flicker.
		game.sound.thunder(flash, struck)


## Lightning the server struck at world point `at` (Wildfire): a flash brighter the
## nearer it is, the bolt down to there and its thunder at once.
func struck(at: Vector3) -> void:
	var near := 1.0
	if game.player != null:
		near = clampf(1.0 - Vector2(at.x - game.player.position.x, at.z - game.player.position.z).length() / STRUCK_FAR, 0.4, 1.0)
	flash = maxf(flash, near)
	if game.effects != null and not game.chunks.indoor:
		game.effects.strike_at(at, near)
	if game.sound.nature != null:
		game.sound.thunder(near, near > 0.6)


## How far (world units) a lightning strike still flashes brightly (struck).
const STRUCK_FAR := 30.0


## The way over the ground (x east, y south) the heads of the plants that turn after the sun (Plants `looks: sun`,
## sunflowers) face at sun time `t`, in steps of a degree: evenly from the sunrise to the sunset, then back through the
## night.
static func heads_way(t: float) -> Vector2:
	var gone := clampf((t - 0.25) * 2.0, 0.0, 1.0)
	if t < 0.25 or t >= 0.75:
		gone = 1.0 - smoothstep(0.0, HEADS_BACK, fposmod(t - 0.75, 1.0) * 2.0)
	var azimuth := deg_to_rad(roundf(lerpf(HEADS_FROM, HEADS_TO, gone)))
	return Vector2(-sin(azimuth), cos(azimuth))


## Whether the night about day `day` at `time_of_day` (from the noon before to the noon
## after) is one of the rare ones the sea glows: one in SEA_GLOW_NIGHTS, by the day.
static func glowing_night(day: int, time_of_day: float) -> bool:
	var night := day + floori(time_of_day + 0.5)
	var h := (((night * 1103515245 + 12345) & 0x7fffffff) >> 16) ^ (night * 2654435761 & 0xffff)
	return h % SEA_GLOW_NIGHTS == 0


## In the first-person view (CameraRig.first_person) the background is the sky over the
## horizon, and the world fades into it with the distance, hiding the edge of the chunks
## built (FIRST_PERSON_FOG world units from the eyes): `background` as it is in that view.
func _first_person_sky(night: float, cut_on: bool, background: Color) -> Color:
	var on: bool = game.view != null and game.view.perspective and not cut_on
	# The perspective view (CameraRig.orbit_fov) begins its fog as far past the player as
	# the first-person one past the eyes.
	# (Thick fog on the ground hides them sooner, and the sky with them.)
	var thick := smoothstep(0.5, 0.95, ground_fog)
	var depth := FIRST_PERSON_FOG.lerp(THICK_FOG_SEEN, thick)
	if on and not game.view.first_person:
		depth += Vector2.ONE * game.view.orbit_distance()
	if env.fog_enabled != on or (on and env.fog_depth_begin != depth.x):
		env.fog_enabled = on
		env.fog_mode = Environment.FOG_MODE_DEPTH
		env.fog_depth_begin = depth.x
		env.fog_depth_end = depth.y
		env.fog_depth_curve = 1.0
		env.fog_sky_affect = 0.0
	if not on:
		return background
	background = Color(0.56, 0.72, 0.86).lerp(background, night).lerp(Color(0.72, 0.75, 0.77).lerp(Color(0.16, 0.19, 0.3), night), thick)
	if env.fog_light_color != background:
		env.fog_light_color = background
	return background


# --- What the other modules ask of the sun (UI-4) ------------------------------------------

## Whether the sun casts shadows by the settings (the moon may give its up beside a fire's real one, moon_yields).
func sun_shadows() -> bool:
	return shadows_on


## Whether the sun shines now (by day).
func sun_up() -> bool:
	return sun.light_energy > 0.0
