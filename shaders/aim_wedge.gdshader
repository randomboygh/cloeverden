// The wedge a drawn weapon's shot flies within (AimMarks, the user's asks 2026-12-21): a fan on the ground from the
// shooter's feet, as long as the shot reaches now and as wide as its scatter (ActionsFight.spread). Inside, its
// colour grows from see-through on its middle line to its edges; outside, the ground darkens next to its edges and
// clears away from them; both fade toward its far end. Its colour goes from red (a wide scatter) through yellow to
// pale blue (a true aim), set by AimMarks. Under the figures standing in it, hidden above the level cut.
shader_type spatial;
render_mode world_vertex_coords, unshaded, depth_draw_never, cull_disabled, shadows_disabled, blend_mix;

#include "res://shaders/common.gdshaderinc"

uniform vec4 color SRGB = vec4(1.0, 0.94, 0.7, 0.7);
// Where the wedge starts (world units), the way it points (over the ground, x east, y south, a unit), how far it
// reaches and its half angle (radians).
uniform vec3 apex = vec3(0.0);
uniform vec2 way = vec2(0.0, -1.0);
uniform float reach = 1.0;
uniform float half_angle = 0.2;

// How far toward the camera the wedge is drawn (world units, see vertex()).
const float LIFT = 0.35;
// The shade outside each edge (the user's pick 2026-12-21: a wide gradient): it reaches SHADE_BAND steps of the
// fan's across past the edge, each of radians as many as the half angle's SHADE_SHARE, at least SHADE_LEAST.
const float SHADE_BAND = 3.0;
const float SHADE_LEAST = 0.33;
const float SHADE_SHARE = 1.35;
// How dark the shade is next to an edge, and the steps the see-through goes in (fine: it reads as a gradient).
const float SHADE = 0.22;
const float STEPS = 20.0;

varying vec3 world_pos;
// How far along (0 at the feet, 1 at the end) and across (-1..1 inside the wedge, up to ±(1 + SHADE_BAND) at the
// shade's rim).
varying vec2 at;

void vertex() {
	// The mesh is a fan (AimMarks.fan): UV.x along, UV.y across, past ±1 the shade outside.
	float side = abs(UV.y);
	float a = side <= 1.0 ? side * half_angle : half_angle + (side - 1.0) * max(SHADE_LEAST, half_angle * SHADE_SHARE);
	a *= sign(UV.y);
	vec2 d = vec2(way.x * cos(a) - way.y * sin(a), way.x * sin(a) + way.y * cos(a));
	vec3 p = apex + vec3(d.x, 0.0, d.y) * (reach * UV.x);
	world_pos = p;
	at = UV;
	// Toward the camera by LIFT, which leaves it where it is on the picture (the camera looks straight down the
	// sheared world, CameraRig): the ground a little higher than the feet and short grass do not hide it, a beast
	// or a player standing in it does, as a wall before it.
	VERTEX = shear(p) + normalize(INV_VIEW_MATRIX[2].xyz) * LIFT;
}

void fragment() {
	if (above_cut(world_pos)) {
		discard;
	}
	float side = abs(at.y);
	float far = 1.0 - at.x * at.x;
	float a;
	if (side <= 1.0) {
		// Inside: see-through on the middle line, strongest at the edges.
		a = color.a * side * side * far;
		ALBEDO = color.rgb;
	} else {
		// Outside: shade next to the edge, clearing away from it.
		float off = 1.0 - clamp((side - 1.0) / SHADE_BAND, 0.0, 1.0);
		a = SHADE * off * off * far;
		ALBEDO = vec3(0.0);
	}
	a = floor(a * STEPS + 0.5) / STEPS;
	if (a <= 0.0) {
		discard;
	}
	ALPHA = a;
	COMPAT_ALBEDO
}
