// Falling snow (Snowfall): every flake is worked out here from the snow's own clock, none is kept or moved by the CPU.
// They come in depth. Those round the player are small and sharp: such a flake sways down, settles on the ground, a roof or a crown, lies there a moment and is gone. The nearer one is to the viewer the bigger, the softer and the faster it goes by: a
// snowflake with its arms, out of focus right before the lens (COLOR.r tells how near).
shader_type spatial;
render_mode world_vertex_coords, unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled;

#include "res://shaders/common.gdshaderinc"
#include "res://shaders/layers.gdshaderinc"

// Seconds of the snow's own clock.
uniform float now = 0.0;
// The middle of the box the flakes fill (world units, x and z), and the height it reaches up to.
uniform vec3 middle = vec3(0.0);
// How far the wind has carried the snow since the clock began, and how fast it does now (world units a second).
uniform vec2 carried = vec2(0.0);
uniform vec2 drift = vec2(0.0);
// The share of the flakes that fall.
uniform float share = 1.0;
// How lit the open sky is.
uniform float light = 1.0;
// The share of the big flakes and of the middling ones.
uniform vec2 sizes = vec2(0.2, 0.35);
// How many pixels wide a small, a middling and a big flake is.
uniform vec3 widths = vec3(1.0, 2.0, 4.0);
// World units a second a small flake and a big one fall, and how far they sway aside.
uniform vec2 falls = vec2(0.95, 0.75);
uniform vec2 sways = vec2(0.12, 0.4);
// The near flakes: the pictures (6 kinds across, 4 blurs down; red the flake, green its shade), how many of them fall
// (0..1), the sides of the picture they cross and its middle on the screen plane (world units), and how far the wind and
// the camera's own way have carried them over it.
uniform sampler2D near_flakes : filter_linear_mipmap, repeat_disable;
uniform float near_share = 1.0;
uniform vec2 near_box = vec2(20.0);
uniform vec2 screen_middle = vec2(0.0);
uniform vec2 near_gone = vec2(0.0);
// How wide the nearest and the farthest of them are in pixels, and how fast they come down (world units a second).
uniform vec2 near_px = vec2(10.0, 46.0);
// How solid the farthest and the nearest of them are: the nearer, the more the land shows through.
uniform vec2 near_solid = vec2(1.0, 0.14);
uniform vec2 near_falls = vec2(1.1, 3.0);
// Fires and lamps near the view (x, y, z, how far they reach) and how bright each is.
uniform vec4 lamps[4];
uniform vec4 lamp_power = vec4(0.0);

// The sides of the box round the view (x, z; world units).
uniform vec2 box = vec2(44.0, 60.0);
// How far down a flake is followed.
const float DEEP = 13.0;
// Seconds a flake lies where it settled.
const float LIES = 1.6;
const float PX = 1.0 / 16.0;
const float LIFT = 0.1;
// A flake is this much brighter than the light of the sky, and the colour of its shaded side.
const float BRIGHT = 1.4;
// The least light on them, on a dark night.
const float LEAST = 0.42;
// What a dark night tints the near ones.
const vec3 NIGHT = vec3(1.25, 1.4, 1.65);
const vec3 NEAR_SHADED = vec3(0.4, 0.55, 0.82);
const vec3 SHADED = vec3(0.45, 0.6, 0.86);

varying vec3 world_pos;
varying flat vec3 look;
varying flat vec3 warm;
// Which picture of a near flake, between which blurs, how solid; x below 0 for a flake round the player.
varying flat vec3 picture;

// A near flake of the randoms `own` at `place` of its box: across the picture, whatever stands below it.
void near_flake(vec2 corner, vec2 place, vec4 own, float eye_y, out vec3 vertex, out vec3 drawn) {
	float d = own.r * own.r * own.r;
	vec2 right = vec2(-view_up.y, view_up.x);
	float t = now * (1.1 - 0.4 * d) + own.g * 40.0;
	vec2 on = place + (near_gone * (1.0 + 1.5 * d) + vec2(0.0, now * mix(near_falls.x, near_falls.y, d) * (0.85 + 0.3 * own.b))) / near_box;
	on = (fract(on) - 0.5) * near_box + vec2(sin(t), 0.35 * cos(t * 0.8)) * mix(0.35, 0.9, d);
	// It turns as it falls and shows itself aslant now and then.
	float turn = own.b * 6.28 + sin(t * 0.6) * 1.2;
	float aslant = 0.72 + 0.28 * cos(t * 0.9 + own.g * 9.0);
	vec2 c = vec2(corner.x, -corner.y * aslant);
	c = vec2(c.x * cos(turn) - c.y * sin(turn), c.x * sin(turn) + c.y * cos(turn)) * mix(near_px.x, near_px.y, d) * PX;
	vec2 at = screen_middle + right * (on.x + c.x) - view_up * (on.y + c.y);
	vertex = vec3(at.x, eye_y - 3.0, at.y);
	// Off the player, whom a big one would hide.
	float clear = mix(1.0, smoothstep(1.0, 4.0, length(on)), smoothstep(0.1, 0.4, d));
	drawn = vec3(floor(own.g * 5.999), smoothstep(0.02, 1.0, d) * 3.0, mix(near_solid.x, near_solid.y, smoothstep(0.02, 0.6, d)) * clear);
}

void vertex() {
	// VERTEX: the corner (-0.5..0.5); UV2: the flake's place in the box; COLOR: its randoms, w its number's share.
	vec2 corner = VERTEX.xy;
	picture = vec3(-1.0, 0.0, 0.0);
	warm = vec3(0.0);
	look = vec3(1.0);
	bool gone_by;
	if (UV2.x >= 2.0) {
		vec3 at;
		vec3 drawn;
		near_flake(corner, UV2 - 2.0, COLOR, CAMERA_POSITION_WORLD.y, at, drawn);
		VERTEX = at;
		world_pos = at;
		picture = drawn;
		gone_by = COLOR.a >= near_share || view_slope < 0.01;
	} else {
		float big = COLOR.r < sizes.x ? 1.0 : (COLOR.r < sizes.x + sizes.y ? 0.5 : 0.0);
		float px = big > 0.75 ? widths.z : (big > 0.25 ? widths.y : widths.x);
		float pace = mix(falls.x, falls.y, big) * (0.8 + 0.4 * COLOR.g);
		float gone = mod(COLOR.b * DEEP * 7.0 + UV2.x * DEEP + now * pace, DEEP);
		float t = now * (0.9 + 0.7 * COLOR.b) + COLOR.g * 40.0;
		float wide = mix(sways.x, sways.y, big) * (0.6 + 0.8 * COLOR.b);
		vec2 home = fract(UV2 + (carried * (0.8 + 0.4 * COLOR.g) - middle.xz) / box) - 0.5;
		vec2 at = middle.xz + home * box;
		// A slow breath of the air sways those side by side together.
		vec2 breath = vec2(sin(now * 0.45 + at.x * 0.16 + at.y * 0.1), 0.4 * cos(now * 0.37 + at.x * 0.12)) * 0.45;
		float fall_y = middle.y - gone + 0.3 * wide * cos(2.0 * t);
		vec2 swing = vec2(sin(t), 0.5 * cos(t * 0.8)) * wide + breath;
		float top = (roof_level(at + swing) + 1.0) * CELL + 0.02;
		float lain = max(top - fall_y, 0.0) / pace;
		if (lain > 0.0) {
			// Settled: where it came down, no longer carried nor swaying.
			at -= drift * lain;
			float then = t - lain * (0.9 + 0.7 * COLOR.b);
			float when = now - lain;
			swing = vec2(sin(then), 0.5 * cos(then * 0.8)) * wide
					+ vec2(sin(when * 0.45 + at.x * 0.16 + at.y * 0.1), 0.4 * cos(when * 0.37 + at.x * 0.12)) * 0.45;
			fall_y = top;
		}
		vec3 foot = vec3(at.x + swing.x, fall_y, at.y + swing.y);
		world_pos = foot;
		VERTEX = foot + vec3(corner.x, corner.y + 0.5, 0.0) * px * PX;
		VERTEX = shear(stand_tall(face_view(VERTEX, foot), foot));
		VERTEX.y += lain > 0.0 ? LIFT : 0.0;
		look = vec3(px, COLOR.g, clamp((LIES - lain) / 0.5, 0.0, 1.0));
		for (int i = 0; i < 4; i++) {
			// The height counts half: what falls over a fire is seen before its light.
			float near = clamp(1.0 - length((foot - lamps[i].xyz) * vec3(1.0, 0.5, 1.0)) / max(lamps[i].w, 0.1), 0.0, 1.0);
			warm += vec3(1.0, 0.62, 0.3) * near * near * lamp_power[i];
		}
		gone_by = COLOR.a >= share || lain > LIES;
	}
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(VERTEX, 1.0));
	if (gone_by) {
		POSITION = vec4(0.0, 0.0, 2.0, 1.0);
	}
}

void fragment() {
	if (picture.x >= 0.0) {
		float soft = floor(picture.y);
		vec2 cell = vec2(1.0 / 6.0, 0.25);
		vec2 seen = mix(texture(near_flakes, (vec2(picture.x, soft) + UV) * cell).rg,
				texture(near_flakes, (vec2(picture.x, min(soft + 1.0, 3.0)) + UV) * cell).rg, picture.y - soft);
		float white = min(seen.r * 1.15, 1.0);
		float under = seen.g * mix(1.3, 0.4, min(picture.y, 1.0));
		under = min(under, 1.0);
		float whole = white + under * (1.0 - white);
		ALBEDO = mix(NEAR_SHADED, vec3(1.0), white / max(whole, 0.01)) * mix(NIGHT, vec3(1.0), clamp(light * 2.0 - 0.3, 0.0, 1.0)) * max(light * BRIGHT, LEAST);
		ALPHA = whole * picture.z;
		if (whole < 0.03) {
			discard;
		}
	} else {
		if (gone_above(world_pos)) {
			discard;
		}
		// The flake's pixels from its top left: a clump without its corners, its lower side in a light shade, which tells it
		// from the snow on the ground.
		ivec2 p = ivec2(floor(UV * look.x));
		int n = int(look.x + 0.5);
		bvec2 rim = bvec2(p.x == 0 || p.x == n - 1, p.y == 0 || p.y == n - 1);
		if (n > 2 && rim.x && rim.y && (look.y > 0.35 || p.x == p.y)) {
			discard;
		}
		if (n == 2 && look.y > 0.6 && p.x == 1 && p.y == 0) {
			discard;
		}
		float shade = n > 1 && (p.y == n - 1 || (n > 2 && p.x == n - 1 && p.y > 0)) ? 1.0 : 0.0;
		vec3 snow = mix(vec3(1.0), SHADED, shade);
		ALBEDO = snow * (vec3(max(light * BRIGHT, LEAST)) + warm);
		ALPHA = look.z;
	}
	COMPAT_ALBEDO
}
