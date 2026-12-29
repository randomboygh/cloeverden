// Pixel particles (fire, sparks, smoke, rain, snow, fireflies, falling leaves):
// tiny upright squares, coloured by the particle's colour ramp; with a `shape` its
// opaque pixels only (the star sparkles over a death sack).
shader_type spatial;
render_mode world_vertex_coords, unshaded, cull_disabled, blend_mix, shadows_disabled;

#include "res://shaders/common.gdshaderinc"
#include "res://shaders/layers.gdshaderinc"

uniform float brightness = 1.0;
// 1 for weather (rain, snow, leaves, pollen, fireflies), which never falls under a
// roof, an overhang or a cave ceiling; 0 for fire, which burns anywhere.
uniform float sky_only = 0.0;
// How lit the open sky is: weather is unshaded, so it dims with the night.
uniform float light = 1.0;
// World units this is drawn farther from the camera in depth alone (the flames of a light
// a hand holds behind the body, Effects.flame_behind, so the body hides them). Below 0 nearer, for what comes off a crown
// (leaves, petals): it falls by its own tree, not hidden by the crown's front, and ends on the ground under it.
uniform float behind = 0.0;
// How much the fog on the ground veils this, 0..1: smoke fully, a fire's or a torch's
// flames and sparks half (they burn inside the fog, but their own light shines through
// it: fully veiled, a fire at night faded to a grey smudge), the rest (weather, falling
// through the air above the fog) not at all.
uniform float fogged = 0.0;
uniform sampler2D shape : filter_nearest, hint_default_white SRGB_HINT;
// World units a streak's top lies upwind of its foot per unit of height:
// rain driven by the wind leans along its fall (see Effects.rain_lean).
uniform vec2 lean = vec2(0.0);
// A `shape` of `frames` pictures side by side and `rows` rows of them (falling leaves, each
// turning over as it flutters down, TreeHits): row `row` drawn, each particle starting at a
// frame of its own (its random animation offset) and going on `flips` frames over its life.
uniform int frames = 1;
uniform int rows = 1;
uniform int row = 0;
uniform float flips = 0.0;
// The petals lying under the blossoming crowns (Effects.petals_lying, a MultiMesh): each shown
// once this is past its share (its custom data's x); the particles show whatever it is.
uniform float shown = 2.0;
// The share of the particles drawn (Effects._show_share: as many as the wind blows), each by its
// own random, its animation offset (INSTANCE_CUSTOM.z, the emitter's anim_offset 0..1).
uniform float share = 1.0;
// 1 for flames (Effects.torch_flame): the cut takes a flame whole or not at all by its foot, the particle's own point,
// so a candle's flame on a table indoors, reaching up into the level the cut over the player's head thins, keeps
// its middle (the cut's dither tore texels out of it). In the view in layers it stays where the light it burns on does
// (layer_keeps_light): in the player's room, whatever is thinned out round it.
uniform float foot_cut = 0.0;
// World units over the feet of a figure or a beast this is (the breath at a mouth, the midges round a head): it is drawn
// as far up the picture as theirs, which is as tall at any tilt of the camera, while the cut, the roofs and the fog take
// it where it is.
uniform float over_feet = 0.0;
// The level of the water it falls into (world units): under it nothing of it is drawn.
uniform float ends_at = -10000.0;

// 1 for the drops that fall off roofs and crowns and the splashes of the rain (RainSplashes, a MultiMesh): each instance
// runs through one drop again and again by game_time alone, so nothing of it is worked out a frame on the CPU. Its custom data:
// x the seconds from one drop to the next, y its own start (over 1: it breaks on soft ground), z its rank (`share`), w how
// far it falls (0 for a splash of the rain itself, which lands elsewhere in its cell each time, below 0 for one that keeps
// its place, on a slope). `frames` of its shape: the hanging drop, the falling one, four of a splash on something hard,
// four of one on soft ground.
uniform float drops = 0.0;
// How long a drop hangs before it lets go, how fast it gathers speed (world units), how long a picture of its splash stays.
const float DROP_HANGS = 0.3;
const float DROP_PULL = 13.0;
const float SPLASH_STEP = 0.065;
// 2 for the autumn's falling leaves (LeafFall, a MultiMesh): an instance is put where its leaf lands. Its custom data: x the
// moment it came off its crown and z how long it lies, both shares of LEAF_ROUND seconds of game_time, y its own number,
// w how high over its place it came off (below 0: none). `frames` of its shape: turning over as it falls, 0 and 2 of them
// lying flat. How fast it falls (world units a second; LeafFall.SPEED), how many pictures a second, how far it sways, the
// seconds it takes to go in the end.
const float LEAF_ROUND = 60.0;
const float LEAF_SPEED = 0.95;
const float LEAF_FLIPS = 2.5;
const float LEAF_SWAYS = 0.22;
const float LEAF_GOES = 2.0;

// The front of a downpour (RainWall): what lies past z along the wind (x, y) has no rain yet.
uniform vec3 rain_front = vec3(0.0, 0.0, 1.0);

// Right behind it the splashes come this many times as often, and half as many till so far behind it (world units).
const float FRONT_OFTEN = 4.0;
const vec2 FRONT_THICK = vec2(3.5, 8.0);

varying vec3 world_pos;
varying flat vec3 foot;
varying flat float frame;

// The picture of a drop (`drops`) with custom data `own` now, -1 for none, and how far from its place it is.
float drop_now(vec4 own, out vec3 moved) {
	float turn = game_time / own.x + own.y;
	float s = fract(turn) * own.x;
	moved = vec3(0.0);
	if (own.w > 0.0) {
		s -= DROP_HANGS;
		if (s < 0.0) {
			return 0.0;
		}
		float down = 0.5 * DROP_PULL * s * s;
		if (down < own.w) {
			moved.y = -down;
			return 1.0;
		}
		moved.y = -own.w;
		s -= sqrt(2.0 * own.w / DROP_PULL);
	} else if (own.w == 0.0) {
		float n = floor(turn);
		moved.xz = (fract(sin(vec2(n * 12.9898 + own.z * 78.233, n * 39.346 + own.z * 11.135)) * 43758.5453) - 0.5) * 0.4;
	}
	float f = floor(s / SPLASH_STEP);
	return f > 3.5 ? -1.0 : 2.0 + f + (own.y >= 1.0 ? 4.0 : 0.0);
}

// The leaf (`drops` 2) of custom data `own` now: x how high it is over its place (0: it lies), y its picture (-1: none), z how
// dry it is, w how much of it is left.
vec4 leaf_now(vec4 own) {
	float age = fract(game_time / LEAF_ROUND - own.x) * LEAF_ROUND;
	float lain = age - own.w / LEAF_SPEED;
	float lies = own.z * LEAF_ROUND;
	if (own.w < 0.0 || lain > lies) {
		return vec4(0.0, -1.0, 0.0, 0.0);
	}
	if (lain < 0.0) {
		return vec4(-lain * LEAF_SPEED, mod(floor(age * LEAF_FLIPS + own.y * 4.0), 4.0), 0.0, 1.0);
	}
	return vec4(0.0, own.y < 0.5 ? 0.0 : 2.0, smoothstep(0.0, 0.8, lain / lies), min((lies - lain) / LEAF_GOES, 1.0));
}

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	float drop = 0.0;
	float front = behind;
	bool lying = false;
	if (drops > 1.5) {
		vec4 leaf = leaf_now(INSTANCE_CUSTOM);
		drop = leaf.y;
		lying = leaf.x <= 0.0;
		float swing = game_time * 2.6 + INSTANCE_CUSTOM.y * 40.0;
		vec3 moved = vec3(0.0, leaf.x, 0.0);
		moved.xz = vec2(sin(swing), cos(swing * 0.7)) * LEAF_SWAYS * min(leaf.x, 1.0) - lean * leaf.x;
		VERTEX += moved;
		origin += moved;
		// Nearer the camera than its crown while it is up by it, where it is as it comes down.
		front = -min(leaf.x * 2.5, 5.0) - 0.06;
		COLOR.rgb *= mix(vec3(1.0), vec3(0.8, 0.72, 0.7), leaf.z);
		COLOR.a = leaf.w;
	} else if (drops > 0.5) {
		vec3 moved;
		vec4 own = INSTANCE_CUSTOM;
		float past = rain_front.z - dot(origin.xz, rain_front.xy);
		if (own.w <= 0.0 && dot(rain_front.xy, rain_front.xy) > 0.5 && past < FRONT_THICK.y) {
			own.x /= past < FRONT_THICK.x ? FRONT_OFTEN : FRONT_OFTEN * 0.5;
			// The big drops of its foot throw up a crown on soft ground too.
			own.y = fract(own.y);
			COLOR = vec4(COLOR.rgb * 1.2, 1.0);
		}
		drop = drop_now(own, moved);
		VERTEX += moved;
		origin += moved;
	}
	// Upright: turned to the camera about its origin.
	// (A leaf that has come down lies flat on the grid of the ground's texels.)
	VERTEX = lying ? origin + vec3(VERTEX.x - origin.x, 0.0, origin.y - VERTEX.y) : face_view(VERTEX, origin);
	if (drops < 1.5) {
		VERTEX.xz -= lean * (VERTEX.y - origin.y);
	}
	world_pos = VERTEX;
	foot = origin;
	if (foot_cut > 0.5 && layer_view.x > 0.5 && layer_keeps_light(foot)) {
		// Under the line the layers start at, where nothing is thinned out.
		foot.y = (layer_view.z + layer_line - 0.5) * CELL;
	}
	VERTEX = shear(stand_tall(VERTEX, origin - vec3(0.0, over_feet, 0.0)));
	frame = frames > 1 ? mod(floor(INSTANCE_CUSTOM.z * float(frames) + INSTANCE_CUSTOM.y * flips), float(frames)) : 0.0;
	if (drops > 0.5) {
		frame = max(drop, 0.0);
	}
	// `behind`: the clip depth of a point that much farther along the view, its place on the
	// screen kept (an orthogonal view only). Written in every case: a shader that writes
	// POSITION anywhere gets no position of Godot's own.
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(VERTEX, 1.0));
	if (PROJECTION_MATRIX[3][3] > 0.5) {
		POSITION.z -= PROJECTION_MATRIX[2][2] * front * POSITION.w;
	}
	if ((shown < 1.5 && INSTANCE_CUSTOM.x >= shown) || INSTANCE_CUSTOM.z >= share || drop < 0.0
			|| dot(foot.xz, rain_front.xy) > rain_front.z) {
		// Not yet fallen, not blown by so weak a wind, or between two drops: out of the view, nothing drawn.
		POSITION = vec4(0.0, 0.0, 2.0, 1.0);
	}
}

void fragment() {
	if (gone_above(foot_cut > 0.5 ? foot : world_pos) || COLOR.a < 0.02 || world_pos.y < ends_at) {
		discard;
	}
	if (behind < 0.0 && world_pos.y < column(floor(world_pos.xz / CELL)).b * 255.0 * CELL - 0.01) {
		// Drawn nearer than it is, the ground does not hide it once it has fallen.
		discard;
	}
	if (sky_only > 0.5 && roofed(world_pos.xz, world_pos.y)) {
		discard;
	}
	vec4 s = texture(shape, (UV + vec2(frame, float(row))) / vec2(float(frames), float(rows)));
	if (s.a < 0.5) {
		discard;
	}
	ALBEDO = COLOR.rgb * s.rgb * brightness * light;
	if (fogged > 0.0) {
		vec4 veiled = veil(world_pos, depth_fade(world_pos.y)) * fogged;
		ALBEDO = ALBEDO * (1.0 - veiled.a) + veiled.rgb;
	}
	ALPHA = COLOR.a;
	COMPAT_ALBEDO
}
