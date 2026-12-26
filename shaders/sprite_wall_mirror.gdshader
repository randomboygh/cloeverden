// A figure seen in a mirror hung on a wall (WallMirrors, the "Mirrors" bundle): its sprite's frame as the
// mirror shows it (the way it faces turned back, flipped), laid flat on the mirror's glass. Every corner
// of the upright picture is drawn where the view would put it (face_view, the shear) and moved along the
// view's line to the glass's plane, so the picture lies on the glass whatever way the camera is turned and
// whatever stands in front of the glass covers it, as it covers the glass. Only the glass shows it (a
// rectangle, or an oval for `round`), tinted by the glass and as bright as the light round it.
shader_type spatial;
render_mode world_vertex_coords, unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

#include "res://shaders/common.gdshaderinc"
#include "res://shaders/looks.gdshaderinc"

uniform sampler2D sprite_texture : filter_nearest SRGB_HINT;
// The frame of a sprite sheet to show, as in sprite.gdshader (a negative width flips it).
uniform vec4 frame_uv = vec4(0.0, 0.0, 1.0, 1.0);
// The glass: its lower left corner seen from in front (world units, on its face), the way along the wall
// to its right (a unit long, level), its width and height, 1 for an oval.
uniform vec3 glass_at = vec3(0.0);
uniform vec3 glass_right = vec3(1.0, 0.0, 0.0);
uniform vec2 glass_size = vec2(1.0);
uniform float round = 0.0;
// What the glass does to what it shows: its tint (bronze warm, glass clear) and how much of the figure
// shows through it (a polished metal dimmer than glass).
uniform vec3 glass_tint = vec3(1.0);
uniform float clear = 0.9;
// The light round the mirror (the sky's, WallMirrors._light).
uniform float light = 1.0;

// The point on the glass's plane, as [along, up] from glass_at, a corner of the picture is drawn at.
varying vec2 on_glass;

// The linear part of shear() of a way `d` (no point: shear has no move of its own).
vec2 sheared_way(vec3 d) {
	return d.xz + view_up * (dot(d.xz, view_up) * (view_squash - 1.0) + view_slope * d.y);
}

void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	vec3 tall = stand_tall(face_view(VERTEX, o), o);
	// Where the view draws this corner, and the point of the glass's plane drawn there: the camera looks
	// straight down, so a point is drawn at its sheared x and z.
	vec2 screen = shear(tall).xz;
	vec2 su = sheared_way(glass_right);
	vec2 sv = sheared_way(vec3(0.0, 1.0, 0.0));
	vec2 rest = screen - shear(glass_at).xz;
	float det = su.x * sv.y - su.y * sv.x;
	// Edge on (the camera looks along the wall): nothing of the glass is seen.
	if (abs(det) < 0.0001) {
		det = 0.0001;
	}
	on_glass = vec2((rest.x * sv.y - rest.y * sv.x) / det, (su.x * rest.y - su.y * rest.x) / det);
	vec3 p = glass_at + glass_right * on_glass.x + vec3(0.0, on_glass.y, 0.0);
	// A hair nearer the camera than the glass (the camera looks down: higher is nearer).
	VERTEX = shear(p) + vec3(0.0, 0.004, 0.0);
}

void fragment() {
	// Not on the LCD looks: blended over, it would mix the colours their outlines are found by (lcd_look).
	if (aod_flat > 1.5) {
		discard;
	}
	vec2 f = on_glass / glass_size;
	if (f.x < 0.0 || f.x > 1.0 || f.y < 0.0 || f.y > 1.0) {
		discard;
	}
	if (round > 0.5 && length((f - 0.5) * 2.0) > 1.0) {
		discard;
	}
	vec4 c = texture(sprite_texture, frame_uv.xy + UV * frame_uv.zw);
	if (c.a < 0.5) {
		discard;
	}
	ALBEDO = looks_swap(c.rgb) * glass_tint * light;
	// Dithered in steps so it stays pixel art: the glass shows a little through the figure.
	vec2 px = floor(on_glass * 16.0);
	ALPHA = clear < bayer4(px) ? 0.0 : 1.0;
	COMPAT_ALBEDO
}
