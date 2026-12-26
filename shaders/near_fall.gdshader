// What falls or flies between the player and the viewer (NearFall): rain, hail, sand, a volcano's ash, in depth. The
// farthest are small and sharp as those round the player; the nearer the lens, the bigger, the softer and the faster by.
// Each is worked out here from how far they all have come (`gone`), none is kept or moved by the CPU.
shader_type spatial;
render_mode world_vertex_coords, unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled;

#include "res://shaders/common.gdshaderinc"

// What it is: 0 rain, 1 hail, 2 sand, 3 ash (NearFall.KINDS in their order).
uniform int kind = 0;
// The ash and the hailstones (5 flakes and 3 stones across, 4 blurs down; red how solid, green how light).
uniform sampler2D pictures : filter_linear_mipmap, repeat_disable;
// The way they go on the picture (across it, down it; of length 1), and the sides of the box along that way and across it
// that they fill (world units).
uniform vec2 way = vec2(0.0, 1.0);
uniform vec2 box = vec2(20.0);
// How far one of the pace 1 has come along the way and been carried across it (world units; NearFall wraps it by ROUNDS).
uniform vec2 gone = vec2(0.0);
uniform float now = 0.0;
// The middle of the picture on the screen plane.
uniform vec2 screen_middle = vec2(0.0);
// The share of them that fall, 0..1.
uniform float share = 0.0;
uniform float light = 1.0;
// The front of a downpour (RainWall) for the ground under the picture: what lies past z along the wind (x, y) has none yet.
uniform vec3 rain_front = vec3(0.0, 0.0, 1.0);
// The width and the length of the farthest and of the nearest (pixels: width far, near, length far, near), how solid the two
// are, and the pace of the two in eighths.
uniform vec4 size = vec4(1.5, 5.0, 10.0, 60.0);
uniform vec2 solid = vec2(0.6, 0.25);
uniform vec2 paces = vec2(10.0, 24.0);
// How far they sway across their way, the farthest and the nearest (world units).
uniform vec2 sways = vec2(0.0);
// The blur of the nearest (a row of the pictures).
uniform float blur_most = 3.0;
// The three colours they are of.
uniform vec3 tone_a = vec3(1.0);
uniform vec3 tone_b = vec3(1.0);
uniform vec3 tone_c = vec3(1.0);

const float PX = 1.0 / 16.0;
// Times over the box after which `gone` starts anew.
const int ROUNDS = 32;

varying flat vec3 tone;
// Which picture, between which blurs, how solid.
varying flat vec3 look;

// A number 0..1 for the one of the number `id` on its `turn`th way over the picture.
float chance(int id, int turn, int salt) {
	uint h = uint(id) * 73856093u ^ uint(turn) * 19349663u ^ uint(salt) * 83492791u;
	h = (h ^ (h >> 13u)) * 1274126177u;
	return float((h ^ (h >> 16u)) & 65535u) / 65536.0;
}

void vertex() {
	// VERTEX: the corner (-0.5..0.5); COLOR: its randoms, w its number as a share of them all.
	vec2 corner = vec2(VERTEX.x, -VERTEX.y);
	float d = COLOR.r * COLOR.r;
	float eighths = floor(mix(paces.x, paces.y, d) + COLOR.g * 3.0);
	vec2 across = vec2(-way.y, way.x);
	vec2 come = gone * eighths / 8.0 / box;
	float along = COLOR.b + come.x;
	int turn = int(mod(floor(along), float(ROUNDS)));
	// Each time it comes anew it comes elsewhere.
	float t = now * mix(1.0, 1.5, COLOR.g) + COLOR.b * 40.0;
	vec2 on = vec2(fract(along), fract(chance(INSTANCE_ID, turn, 1) + come.y)) - 0.5;
	on *= box;
	on.y += sin(t * 1.3) * mix(sways.x, sways.y, d);
	on.x += cos(t) * 0.4 * mix(sways.x, sways.y, d);
	vec2 px = vec2(mix(size.x, size.y, d), mix(size.z, size.w, d));
	vec2 place = way * on.x + across * on.y;
	vec2 c;
	if (kind == 3) {
		// Ash turns as it falls and shows itself aslant now and then.
		float a = COLOR.b * 6.28 + sin(t * 0.7) * 1.6;
		c = corner * px.x * vec2(1.0, 0.76 + 0.24 * cos(t * 1.1 + COLOR.g * 9.0));
		c = vec2(c.x * cos(a) - c.y * sin(a), c.x * sin(a) + c.y * cos(a));
	} else if (kind == 1) {
		c = corner * px.x;
	} else {
		c = way * corner.y * px.y + across * corner.x * px.x;
	}
	vec2 right = vec2(-view_up.y, view_up.x);
	vec2 at = screen_middle + right * (place.x + c.x * PX) - view_up * (place.y + c.y * PX);
	VERTEX = vec3(at.x, CAMERA_POSITION_WORLD.y - 3.0, at.y);
	// The big ones keep off the player.
	float clear = mix(1.0, smoothstep(1.0, 3.5, length(place)), smoothstep(0.1, 0.4, d));
	int which = int(chance(INSTANCE_ID, turn, 2) * 60.0);
	look = vec3(float(kind == 1 ? 5 + which % 3 : which % 5), smoothstep(0.0, 0.9, d) * blur_most, mix(solid.x, solid.y, d) * clear);
	float shade = chance(INSTANCE_ID, turn, 3);
	tone = (shade < 0.34 ? tone_a : (shade < 0.67 ? tone_b : tone_c)) * light;
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(VERTEX, 1.0));
	vec2 under = screen_middle + right * place.x - view_up * place.y;
	if (COLOR.a >= share || view_slope < 0.01 || dot(under, rain_front.xy) > rain_front.z) {
		POSITION = vec4(0.0, 0.0, 2.0, 1.0);
	}
}

void fragment() {
	float whole;
	float lit = 1.0;
	if (kind == 1 || kind == 3) {
		float soft = floor(look.y);
		vec2 cell = vec2(1.0 / 8.0, 0.25);
		vec2 seen = mix(texture(pictures, (vec2(look.x, soft) + UV) * cell).rg,
				texture(pictures, (vec2(look.x, min(soft + 1.0, 3.0)) + UV) * cell).rg, look.y - soft);
		whole = seen.r;
		// The shaded side darker than it is painted: seen small and soft it would be lost.
		lit = seen.g * mix(0.75, 1.0, seen.g);
	} else {
		// Soft at the sides; a drop's streak thins out up its trail (UV.y 0), a grain of sand at both ends.
		float side = 1.0 - abs(UV.x * 2.0 - 1.0);
		float ends = kind == 0 ? smoothstep(0.0, 0.75, UV.y) * smoothstep(1.0, 0.93, UV.y) : 1.0 - abs(UV.y * 2.0 - 1.0);
		whole = smoothstep(0.0, mix(0.5, 1.0, look.y / 3.0), side) * (kind == 0 ? ends : smoothstep(0.0, 0.8, ends));
		// The bright thread down the middle of a drop.
		lit = kind == 0 ? 1.0 + 0.25 * smoothstep(0.6, 1.0, side) : 1.0;
	}
	whole *= look.z;
	if (whole < 0.02) {
		discard;
	}
	ALBEDO = tone * lit;
	ALPHA = whole;
	COMPAT_ALBEDO
}
