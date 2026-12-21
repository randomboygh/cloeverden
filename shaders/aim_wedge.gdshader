// The wedge a drawn weapon's shot flies within (AimMarks, the user's ask 2026-12-21): a fan on the ground from the
// shooter's feet, as long as the shot reaches now and as wide as its scatter (ActionsFight.spread), brightest near
// the feet and along its middle, fading to its far edge in a dither of the picture's pixels; under the figures
// standing in it, hidden above the level cut.
shader_type spatial;
render_mode world_vertex_coords, unshaded, depth_draw_never, cull_disabled, shadows_disabled, blend_mix;

#include "res://shaders/common.gdshaderinc"

uniform vec4 color SRGB = vec4(1.0, 0.94, 0.7, 0.6);
// Where the wedge starts (world units), the way it points (over the ground, x east, y south, a unit), how far it
// reaches and its half angle (radians).
uniform vec3 apex = vec3(0.0);
uniform vec2 way = vec2(0.0, -1.0);
uniform float reach = 1.0;
uniform float half_angle = 0.2;

// How far toward the camera the wedge is drawn (world units, see vertex()).
const float LIFT = 0.35;

varying vec3 world_pos;
// How far along (0 at the feet, 1 at the end) and how far aside (-1..1) the point is.
varying vec2 at;

void vertex() {
	// The mesh is a unit fan (AimMarks.fan): UV.x along, UV.y across.
	float a = UV.y * half_angle;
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
	float middle = 1.0 - abs(at.y);
	float fade = (1.0 - at.x * at.x) * (0.35 + 0.65 * middle);
	// Its two edges and the far rim a line of pixels a little brighter, so the wedge reads over grass.
	float rim = max(step(0.93, abs(at.y)), step(0.97, at.x)) * (1.0 - at.x * 0.6);
	float shown = max(fade, rim * 0.9);
	if (shown < bayer4(floor(FRAGCOORD.xy))) {
		discard;
	}
	ALBEDO = color.rgb;
	ALPHA = color.a;
	COMPAT_ALBEDO
}
