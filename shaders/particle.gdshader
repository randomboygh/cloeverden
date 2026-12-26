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
// a hand holds behind the body, Effects.flame_behind, so the body hides them).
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

varying vec3 world_pos;
varying flat vec3 foot;
varying flat float frame;

void vertex() {
	// Upright: turned to the camera about its origin.
	VERTEX = face_view(VERTEX, MODEL_MATRIX[3].xyz);
	VERTEX.xz -= lean * (VERTEX.y - MODEL_MATRIX[3].y);
	world_pos = VERTEX;
	foot = MODEL_MATRIX[3].xyz;
	if (foot_cut > 0.5 && layer_view.x > 0.5 && layer_keeps_light(foot)) {
		// Under the line the layers start at, where nothing is thinned out.
		foot.y = (layer_view.z + layer_line - 0.5) * CELL;
	}
	VERTEX = shear(stand_tall(VERTEX, MODEL_MATRIX[3].xyz - vec3(0.0, over_feet, 0.0)));
	frame = frames > 1 ? mod(floor(INSTANCE_CUSTOM.z * float(frames) + INSTANCE_CUSTOM.y * flips), float(frames)) : 0.0;
	// `behind`: the clip depth of a point that much farther along the view, its place on the
	// screen kept (an orthogonal view only). Written in every case: a shader that writes
	// POSITION anywhere gets no position of Godot's own.
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(VERTEX, 1.0));
	if (PROJECTION_MATRIX[3][3] > 0.5) {
		POSITION.z -= PROJECTION_MATRIX[2][2] * behind * POSITION.w;
	}
	if ((shown < 1.5 && INSTANCE_CUSTOM.x >= shown) || INSTANCE_CUSTOM.z >= share) {
		// Not yet fallen, or not blown by so weak a wind: out of the view, nothing drawn.
		POSITION = vec4(0.0, 0.0, 2.0, 1.0);
	}
}

void fragment() {
	if (gone_above(foot_cut > 0.5 ? foot : world_pos) || COLOR.a < 0.02) {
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
