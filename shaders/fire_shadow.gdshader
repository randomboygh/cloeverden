// Drawn shadows of fires and the torch (FireShadows), multiplied into what is drawn
// under them and taking back about as much as the light's ring there gives, leaving the
// night's own light, so they are as dark as the night around them: a wedge on the
// ground from the foot of a caster away from the light, widening with the distance like
// a real one and thinning out by a dither towards its far end. (The blocks hide the
// light themselves, see light_hidden.)
// INSTANCE_CUSTOM: x = distance of the foot from the light, y = length of the
// wedge, z = height of the light over the foot, all as shares of the light's range;
// w = width of the foot as a share of the far end. COLOR.r = how strong the light is
// now, g = which of `lights` it is ((i + 0.5) / 8), b = 1 when the wedge goes on to the
// edge of the light (a caster taller than the light): it does not fade out before it; a = 0 for a bush,
// whose shadow has ragged sides, else 1.
// The wedge lies on the ground as it goes, up and down its slopes (ground_under).
shader_type spatial;
render_mode world_vertex_coords, unshaded, blend_mul, depth_draw_never, cull_disabled, shadows_disabled;
// Not over what is drawn low (stencil 2: the snowdrifts, the grass, the boats): the next pass, its copy that
// reads only that (FireShadows.over_low), lies over them (`lift`).
stencil_mode read, compare_not_equal, 2;

#include "res://shaders/common.gdshaderinc"
#include "res://shaders/lamp_shadows.gdshaderinc"

// The light of the night as a share of a fire's brightest ring: what is left in a shadow
// of the light that was there (set by FireShadows from the moon).
uniform float night = 0.14;
// The lights nearest to the player (FireShadows.MAX_LIGHTS): xyz where the light is
// (unsheared), w its range; and how strong each is now. Where other lights shine into a
// shadow it is only as dark as the light it lacks, so between close fires it all but
// vanishes, as a real one would.
uniform vec4 lights[8];
uniform float strengths[8];
uniform int light_count = 0;
// How high over the ground the wedge is taken in depth while the snowdrifts stand (world units, x drift_size): drawn
// on the ground alone, a drift round a trunk's foot hid its shadow (the drift lit over it). Only in the pass over the
// low things (stencil 2), so a sprite or a trunk standing in it stays as it is.
uniform float lift = 0.0;
// How high over the ground the wedge is taken in depth over the grass, drifts or not (world units): drawn on the
// ground alone, the grass standing in a drawn shadow stayed lit, only the ground between its blades dark, so in a
// meadow the shadow all but vanished (user 2026-12-11). Only in the pass over the low things (stencil 2).
uniform float grass = 0.0;
// The share of the wedge's length, at its far end, over which it fades out.
const float FADE = 0.5;

varying vec3 world_pos;
varying flat vec4 shape;
varying flat float strength;
varying flat int light;
varying flat float to_edge;
varying flat float smooth_sided;
varying flat float far;

// How far the wedge is taken over the ground in depth: the ground curves between its corners.
const float OVER = 0.05;
// How much narrower a bush's shadow gets where its side goes in, as a share of its width.
const float RAGGED = 0.22;
// How many levels over its foot a wedge climbs.
const int CLIMB = 3;

// The height of the ground at (x, z) by light i's map (light_blocks): the highest solid cell up to CLIMB levels over
// `foot`, its top as it slopes; `foot` itself off the map or where nothing is.
float ground_under(int i, vec2 xz, float foot) {
	vec4 m = texelFetch(light_spots, ivec2(i, 1), 0);
	vec2 q = xz / CELL - m.xy;
	ivec2 c = ivec2(floor(q));
	if (m.w < 1.5 || any(lessThan(c, ivec2(0))) || any(greaterThanEqual(c, ivec2(LIGHT_MAP)))) {
		return foot;
	}
	int x = i * LIGHT_MAP + c.x;
	int bits = int(texelFetch(light_blocks, ivec2(x, c.y), 0).r * 255.0 + 0.5)
		| int(texelFetch(light_blocks, ivec2(x, LIGHT_MAP + c.y), 0).r * 255.0 + 0.5) << 8;
	int most = clamp(int(floor(foot / CELL - m.z + 0.02)) + CLIMB, 0, LIGHT_LEVELS);
	bits &= (1 << most) - 1;
	if (bits == 0) {
		return foot;
	}
	int y = int(floor(log2(float(bits)) + 0.0001));
	int form = int(texelFetch(light_blocks, ivec2(x, (2 + y) * LIGHT_MAP + c.y), 0).r * 255.0 + 0.5);
	int high = ~form & 15;
	// As light_cell_blocks has it: level at each corner, high or low.
	vec2 f = smoothstep(0.0, 1.0, q - vec2(c));
	float top = mix(mix(float(high & 1), float((high >> 1) & 1), f.x),
		mix(float((high >> 3) & 1), float((high >> 2) & 1), f.x), f.y);
	return (float(y) + top + m.z) * CELL + 0.01;
}

// True when a block stands between the ground at `p` and light `i` (see light_blocked):
// the light does not get there, so there is nothing to take back.
bool blocked(int i, vec3 p) {
	return texelFetch(light_spots, ivec2(i, 1), 0).w > 1.5 && light_blocked(i, p + vec3(0.0, 0.025, 0.0));
}

void vertex() {
	world_pos = VERTEX;
	shape = INSTANCE_CUSTOM;
	strength = COLOR.r;
	light = int(COLOR.g * 8.0);
	to_edge = COLOR.b;
	smooth_sided = COLOR.a;
	far = length(MODEL_MATRIX[2].xyz);
	if (light < 8) {
		world_pos.y = ground_under(light, VERTEX.xz, VERTEX.y);
	}
	VERTEX = shear(world_pos);
	// After the shear the height changes only the depth (the camera looks straight down): the same place on the screen.
	VERTEX.y += max(max(lift * drift_size(), grass), OVER);
}

void fragment() {
	if (above_cut(world_pos)) {
		discard;
	}
	// The light is dithered on the same texels as the light it takes back (toon_light).
	vec2 texel = floor(grid_plane(world_pos) * TEXELS);
	float along = shape.x + UV.y * shape.y;
	float d = light < 8 ? distance(world_pos, lights[light].xyz) / lights[light].w : sqrt(along * along + shape.z * shape.z);
	// Narrow at the foot, the full width at the far end, the tip rounded off.
	float half_width = mix(shape.w, 1.0, UV.y) * 0.5;
	float side = abs(UV.x - 0.5);
	if (smooth_sided < 0.5) {
		// A bush's leaves: its shadow's sides go in and out, a step every couple of texels along it.
		half_width *= 1.0 - RAGGED * hash13(vec3(floor(UV.y * far * TEXELS * 0.5), sign(UV.x - 0.5), floor(shape.x * 512.0)));
	}
	if (side > half_width || UV.y * UV.y + pow(side / half_width, 2.0) * 0.15 > 1.0) {
		discard;
	}
	// Over its far part a short caster's wedge thins out to nothing by an ordered dither, in whole
	// texels of the ground.
	float fade = clamp((1.0 - UV.y) / FADE, 0.0, 1.0);
	if (to_edge < 0.5 && bayer4(texel) > fade) {
		discard;
	}
	// Where a block already hides the light, the ground is dark without it.
	if (blocked(light, world_pos)) {
		discard;
	}
	float own = light_ring(d, texel, 1.0) * strength;
	float all = 0.0;
	for (int i = 0; i < light_count; i++) {
		if (i == light || !blocked(i, world_pos)) {
			all += light_ring(distance(world_pos, lights[i].xyz) / lights[i].w, texel, 1.0) * strengths[i];
		}
	}
	all = max(all, own);
	float left = (night + all - own) / (night + all);
	// What the warm light leaves is the cool light of the night.
	// By day under the open sky there is as little to take back as the lamp gives.
	left = mix(1.0, left, lamp_seen(world_pos, vec3(0.0, 1.0, 0.0)));
	ALBEDO = vec3(left, mix(left, 1.0, 0.06), mix(left, 1.0, 0.2));
	// On the LCD looks only the tone darkens (red), not what the outlines are found by (lcd_look).
	if (aod_flat > 1.5) {
		ALBEDO.gb = vec2(1.0);
	}
	COMPAT_MUL
}
