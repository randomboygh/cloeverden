// Colour grade of the whole picture: one place that sets the mood of the time of
// day, season, weather and biome. Run on the 3D view's small picture (CameraRig.graded, optimization row 20), whose
// pixels its usual path goes by; while an effect needs the screen's own pixels (the tube, the vignettes, the menu's
// blur, the glass) on the container, once per screen pixel after its scaling up (CameraRig._place_grade).
shader_type canvas_item;

uniform float exposure = 1.0;
uniform float saturation = 1.0;
uniform float contrast = 1.0;
uniform vec3 tint : source_color = vec3(1.0);
uniform vec3 shadow_tint : source_color = vec3(0.0);
// How much bright pixels (fire, lamps) keep their own colour instead of the grade.
uniform float keep_highlights = 0.0;
// Fog, blizzard or sand haze over the picture: its colour, how thick it is, how much
// it lies in banks (0 even, 1 only in banks), and how far the banks have drifted.
uniform vec3 haze_color : source_color = vec3(0.6);
uniform float haze_amount = 0.0;
uniform float haze_patchy = 0.7;
uniform vec2 haze_offset = vec2(0.0);
// Chromatic aberration (the setting «Хроматические аберрации», Crt.set_chroma): red and blue apart over the whole
// picture, by chroma.x of its pixels sideways in the middle and chroma.y more outwards in a corner, as in a cheap lens.
uniform vec2 chroma = vec2(0.0);
// A soft glow (the setting «Мягкое свечение», Crt.set_glow): as after strong drink (`drunk`) but faint and on the
// whole picture, the picture softer from the middle towards the edges and the bright parts glowing a little.
uniform float soft_glow = 0.0;
// The world pixel at the top left of the image, so the banks stay on the ground as
// the view moves.
uniform vec2 view_origin = vec2(0.0);
// Short of sleep (CameraRig.drowsiness), 0..1: the picture swims in slow waves, a
// faint second image drifts off it, and the edges darken as if the eyes were closing.
uniform float sway = 0.0;
// Visions after a glowing mushroom (CameraRig.visions), 0..1: the picture swims harder
// and breathes, rings ripple out from the middle, the colours split apart and run round
// the wheel in waves, and the edges glow the mushrooms' teal and violet.
uniform float trip = 0.0;
// A puffball's spores in the eyes (CameraRig.spores): x how hard the picture swims, by the same waves, rings and
// breathing as the visions but with no colour of theirs, y how much of the soft glow's blur lies on it, both 0..1.
uniform vec2 spores = vec2(0.0);
// How much wider than the soft glow the spores' blur reaches (the owner's pick 2026-12-26).
const float SPORES_REACH = 1.6;
// A storm's blur (CameraRig.storm_blur), 0..1: as wide as the spores', none in the middle, where the player is, and more
// towards the edges (the owner's pick 2026-12-26).
uniform float storm_blur = 0.0;
// The rain falling while it blurs (Sky._rain_over_blur): the way it falls on the picture times its pixels a second, its own
// time and how hard it rains. The blur washes out streaks a pixel wide, so they are drawn anew over it, as much as it took.
uniform vec4 storm_rain = vec4(0.0);
uniform float storm_rain_light = 1.0;
// 1 with the big soft drops near the viewer (Effects.deep).
uniform float storm_near = 1.0;
const float STORM_MOST = 0.9;
// A heartbeat at low health (BodyFeedback._dark_picture), 0..1: the picture goes darker
// and harsher for the moment of the beat.
uniform float heart = 0.0;
// A death (DeathFx): which look of DeathFx.LOOKS (1-based, 0 none), how far it has come
// in, 0..1, its seconds, the body's middle in world pixels, and a light over it (x, y in
// world pixels, z how strong) for the looks that have one.
uniform int death_look = 0;
uniform float death_mix = 0.0;
uniform float death_time = 0.0;
uniform vec2 death_at = vec2(0.0);
uniform vec3 death_light = vec3(0.0);
// Asleep (CameraRig.dream), 0..1: bright things glow out round themselves, the colours
// sink halfway into a pale blue of one hue, the picture darkens only a little towards a deep blue, and
// the edges blur strongly and darken a little, the middle (the sleeper) staying sharp.
uniform float dream = 0.0;
// Reeling after strong drink (CameraRig.reel), 0..1: the picture blurs as in a dream but harder and
// nearer the middle, with no colour of its own.
uniform float drunk = 0.0;
// The air trembling over the fires nearest the view (AirEffects): each spot is the
// flames' base in pixels of the picture, how far the trembling reaches to each side and
// how high over them, in pixels; heat_power how strongly each fire burns (0 none).
uniform vec4 heat_spots[4];
uniform vec4 heat_power = vec4(0.0);
// Each fire's own phase of its waves, from where it stands in the world, so the waves
// keep their pace while the view moves (a screen position would change it).
uniform vec4 heat_phase = vec4(0.0);
// Rain on the screen's glass (AirEffects): glass_drops the drops and the ways they wiped, a pixel of the picture each
// (GlassDrops says what is in it); drop_state x the clock of those ways (GlassDrops.stamp), y how far the glass is misted
// from its edges (0..1), z 1 while there is a drop or a way on it.
uniform sampler2D glass_drops : filter_nearest;
uniform vec4 drop_state = vec4(0.0);
// A wiped way (GlassDrops): its clock goes round after so many stamps, a tenth of a second each; the mist comes back
// over it from the first of these seconds to the second.
const float WAY_STAMPS = 250.0;
const vec2 WAY_LASTS = vec2(3.0, 9.0);
const vec3 MIST = vec3(0.62, 0.7, 0.74);
// Frost on the screen's glass (AirEffects): x its clock (seconds, the glints go by it), y how far it has crept in from
// the edges (0..1). glass_frost: its plumes and needles (tools/art/glass/frost.py).
uniform vec2 frost_state = vec2(0.0);
uniform sampler2D glass_frost : filter_nearest;
// The sun playing in the frost (AirEffects._frost_shine): xy where its flashes are, in rounds, by the phone's
// tilt or by themselves; z how strong (0..1).
uniform vec3 frost_shine = vec3(0.0);
const vec3 ICE = vec3(0.88, 0.95, 1.0);
const vec3 ICE_DEEP = vec3(0.55, 0.62, 0.73);
// How far, in pixels, the blur of a misted and a frosted glass reaches.
const float GLASS_BLUR = 4.5;
// The rainbow after rain (AirEffects._rainbow): x how strong (0..1), y how far its top
// stands from the middle of the screen towards its edge (a share of the way there:
// high with a low sun, low at noon), zw the way across the screen
// away from the sun (x right, y down), where the bow stands.
uniform vec4 rainbow = vec4(0.0);
// The northern lights on a winter night in a polar land (AirEffects._aurora): x how strong
// (0..1), y their own clock (seconds: the curtains fold and drift by it), z how far the view
// has turned (radians), so the curtains move across the sky as it turns, w the night's own
// salt, so each night's curtains hang differently.
uniform vec4 aurora = vec4(0.0);
// The moon's shadow running over the land (Sky, an eclipse): xy the way it runs on the screen, z how far its edge has
// come, in pixels of the picture from its middle, w how much darker it is behind the edge (0 none).
uniform vec4 umbra = vec4(0.0);
// Heat lightning (HeatFlashes): xy the way on the screen to the storm, z where along that edge it flashes (-1..1), w how
// bright (0 none).
uniform vec4 far_flash = vec4(0.0);
// Behind a system menu (the pause, the settings, «Тестирование», the editor, the main menu
// over the world; CameraRig.ease_menu_blur), 0..1: the picture blurred and darkened by MENU_DARK.
// The blur is 16 linear taps of crt_view a screen pixel (menu_blurred).
uniform float menu_blur = 0.0;
// The «always on display» screen of a game left alone (HudFade, IdleScreen), 0..1: the picture goes black over the
// first half, and the world's outlines in grey come over the second (aod_line); the world is drawn in flat colours
// meanwhile (the global `aod_flat`, from the half on), so an outline is where one flat colour meets another.
uniform float aod = 0.0;
// How bright an outline is between two things, and between two faces of one thing (only the way differs).
const float AOD_INK = 0.55;
const float AOD_FACE_INK = 0.35;
// Two flat colours part by more than this in a channel (they step by a fifteenth, aod_flat_look).
const float AOD_PART = 0.03;
const float MENU_DARK = 0.3;
// How far the blur reaches, in picture pixels: menu_blurred's taps cover no more than 4 (the owner's pick 2026-12-26).
const float MENU_REACH = 4.0;
// The pixels of the picture round its edges left off the screen (PixelView.MARGIN).
uniform float view_margin = 0.0;
// How far the picture is moved on the screen, in its pixels (CameraRig: the margin and
// the leftover fraction the view glides by): the drops and the snow on the screen are
// placed by this, so they stay put on the glass while the world glides under them.
uniform vec2 screen_shift = vec2(0.0);
#include "res://shaders/noise.gdshaderinc"
#include "res://shaders/rain_streaks.gdshaderinc"
global uniform vec2 cloud_offset;

// The pixel of the screen's own grid (in pixels of the picture) under `uv` of the picture.
vec2 glass_px(vec2 uv, vec2 texel) {
	return floor(uv / texel + screen_shift);
}
global uniform float cloud_cover;
// The old screen look (src/client/view/camera/crt.gd, setting «Кинескоп»), off unless crt_on.
// crt_screen: the screen's size and the picture's top left corner on it; crt_scale:
// screen pixels to a picture pixel. crt_view is the picture again, filtered, for glow.
uniform bool crt_on = false;
uniform sampler2D crt_view : filter_linear;
uniform vec4 crt_screen = vec4(1.0);
uniform float crt_scale = 1.0;
uniform float crt_field = 0.0;
uniform float crt_scan = 0.0;
uniform float crt_lines = 400.0;
uniform float crt_interlace = 0.0;
uniform float crt_glow = 0.0;
uniform float crt_threshold = 1.0;
uniform float crt_rgb = 0.0;
uniform float crt_curve = 0.0;
uniform float crt_vignette = 0.0;
uniform float crt_flicker = 0.0;
uniform float crt_mask = 0.0;
// The bright bar rolling down the screen; the tape's look: rows jittering sideways (a
// share of the screen's width), colour smeared along the rows, the torn band of
// interference near the bottom, and noise.
uniform float crt_roll = 0.0;
uniform float crt_jitter = 0.0;
uniform float crt_bleed = 0.0;
uniform float crt_band = 0.0;
uniform float crt_noise = 0.0;
// The photo mode's filter (PhotoMode.FILTERS, photo_look.gdshaderinc).
#include "res://shaders/photo_look.gdshaderinc"
// The retro palette (crt.gd PALETTES, setting «Палитра»), 0 none: the colours brought to
// it with ordered dithering by big pixels: 1 the NES's (55 colours), 2 black and white,
// 3 CGA (black, cyan, magenta, white), 4 the lilac one (lilac.gdshaderinc).
uniform int retro = 0;
// The pixel's size (crt.gd PIXELS, setting «Размер пикселя»): how many pixels of the
// picture make one big pixel, on the world's grid so they do not crawl as the view moves.
uniform float retro_px = 1.0;
// The nearest colour of the NES palette for 8 bit (assets/nes_lut.png, tools/art/make_nes_lut.py).
uniform sampler2D retro_lut : filter_nearest;
// The gamma 1 bit and CGA lift the picture's darks by before the palette
// (Sky._update_grade: lower the darker the sky), 1 by day.
uniform float retro_lift = 1.0;
// The tilt shift: the picture comes blurred already (TiltShift), here its pixels melt together where it is.
#include "res://shaders/tilt.gdshaderinc"
#include "res://shaders/lilac.gdshaderinc"
vec3 cga(int i) {
	// Local, not global: Godot 4.5 leaks a global const array's initializer on each parse.
	const vec3 CGA[4] = vec3[](vec3(0.0), vec3(0.333, 1.0, 1.0), vec3(1.0, 0.333, 1.0), vec3(1.0));
	return CGA[i];
}

// The picture around `uv` blurred: a bell `reach` picture pixels to each side (at most MENU_REACH), over every pixel in
// it, so no lone pixel slips between the taps and shows as a ripple. A linear tap of crt_view reads two pixels along
// each axis at once, set between them by their weights: 4 x 4 taps for 8 x 8 pixels.
vec3 menu_blurred(vec2 uv, vec2 texel, float reach) {
	vec2 p = uv / texel - 0.5;
	vec2 base = floor(p);
	vec2 at[4];
	vec2 weight[4];
	vec2 total = vec2(0.0);
	for (int i = 0; i < 4; i++) {
		// The pair's first pixel, from `base`: -3, -1, 1, 3.
		float first = float(2 * i - 3);
		vec2 d = (base + first - p) / reach;
		vec2 e = (base + first + 1.0 - p) / reach;
		vec2 a = max(1.0 - d * d, 0.0);
		vec2 b = max(1.0 - e * e, 0.0);
		a *= a;
		b *= b;
		weight[i] = a + b;
		at[i] = (base + 0.5 + first + b / max(weight[i], 0.0001)) * texel;
		total += weight[i];
	}
	vec3 sum = vec3(0.0);
	for (int y = 0; y < 4; y++) {
		for (int x = 0; x < 4; x++) {
			sum += texture(crt_view, vec2(at[x].x, at[y].y)).rgb * weight[x].x * weight[y].y;
		}
	}
	return sum / (total.x * total.y);
}

// How far, in picture pixels, the waves of a sleepy eye move the pixel at screen point
// `sp` (0..1): slow sines across and along, crossing, so nothing moves in step.
vec2 sway_shift(vec2 sp) {
	float t = TIME;
	vec2 w = vec2(sin(sp.y * 9.0 + t * 1.3) + 0.6 * sin(sp.y * 23.0 - t * 2.1 + sp.x * 5.0),
		sin(sp.x * 7.0 - t * 1.1) * 0.6 + 0.4 * sin(sp.x * 19.0 + t * 1.7));
	float swim = max(trip, spores.x);
	vec2 shift = w * (sway * 1.6 + swim * 2.6);
	if (swim > 0.0) {
		// Rings running out from the middle push the picture in and out.
		vec2 c = sp - 0.5;
		float r = length(c);
		shift += c / max(r, 0.001) * sin(r * 18.0 - t * 2.4) * swim * 1.2;
	}
	return shift;
}

// Turns colour `c` round the colour wheel by `a` radians, keeping its brightness.
vec3 hue_turn(vec3 c, float a) {
	vec3 k = vec3(0.57735);
	float ca = cos(a);
	return c * ca + cross(k, c) * sin(a) + k * dot(k, c) * (1.0 - ca);
}

float crt_hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

// How many pixels the hot air moves the picture at its pixel `p` sideways: rows waving
// up over each fire, weaker to its sides and top, a pixel at most.
float heat_shift(vec2 p) {
	float s = 0.0;
	for (int i = 0; i < 4; i++) {
		if (heat_power[i] <= 0.0) {
			continue;
		}
		vec4 h = heat_spots[i];
		vec2 d = p - h.xy;
		float up = -d.y / h.w;
		float side = abs(d.x) / h.z;
		if (up < -0.1 || up > 1.0 || side > 1.0) {
			continue;
		}
		// Long, slow waves up the column: several rows go aside together and drift up,
		// rather than every other row shivering.
		float k = heat_power[i] * (1.0 - up * up) * (1.0 - side * side) * 1.5;
		// By the rows over the fire's base, not the screen's, so a moving view does not
		// slide the waves along the column and make them run faster or slower.
		float w = sin(d.y * 0.3 + TIME * 3.5 + heat_phase[i]) * 0.7 + sin(d.y * 0.11 + TIME * 1.9 + heat_phase[i]) * 0.5;
		s += floor(w * k + 0.5);
	}
	return clamp(s, -1.0, 1.0);
}

// The drop of rain on the glass at its pixel `p`: xy how far it moves the picture under it (upside down, shrunk), z its
// light, w how clear the glass is of its mist: 1 in a drop, going back to 0 over a way that one wiped.
vec4 drops_at(vec2 p) {
	vec4 t = floor(texelFetch(glass_drops, ivec2(p), 0) * 255.0 + 0.5);
	if (t.a > 254.0) {
		return vec4(t.xy - 128.0, (t.z - 128.0) / 127.0, 1.0);
	}
	if (t.a < 1.0) {
		return vec4(0.0);
	}
	float age = mod(drop_state.x - (t.a - 1.0) + WAY_STAMPS, WAY_STAMPS) * 0.1;
	return vec4(0.0, 0.0, 0.03, 1.0 - smoothstep(WAY_LASTS.x, WAY_LASTS.y, age));
}

// The northern lights at pixel `p` of the screen's own grid (a picture `size` pixels): two
// folded curtains across the top of the view, where the sky would be, each with a sharp
// green lower hem, rays running up from it and a violet glow fading above; they fold, drift
// and breathe slowly by aurora.y and stay put on the glass as the world glides, like the
// rainbow. rgb their colour, a how much of it, in steps of an eighth, dithered by whole pixels.
vec4 aurora_at(vec2 p, vec2 size) {
	float t = aurora.y;
	float salt = aurora.w;
	// Across in screen heights, so the folds are as wide on a tall screen as on a wide one.
	float x = (p.x + 0.5 - size.x * 0.5) / size.y + aurora.z * 0.45;
	float y = (p.y + 0.5) / size.y;
	vec4 out_c = vec4(0.0);
	for (int i = 0; i < 2; i++) {
		float k = float(i);
		float xs = x * (1.0 + k * 0.35) + salt * (3.1 + k * 1.7);
		// The hem: a slow wave with folds on it, lower on the nearer curtain.
		float hem = 0.165 + k * 0.09 + 0.045 * sin(xs * 2.3 + t * 0.07) + 0.025 * sin(xs * 6.1 - t * 0.13)
			+ 0.05 * (noise_at(vec2(xs * 0.35 + t * 0.004, 0.31 + k * 0.4)) - 0.5);
		float d = hem - y;
		if (d < -0.012 || d > 0.32) {
			continue;
		}
		// Rays: the noise read along the hem only, so it streaks upward; they crawl along slowly.
		float ray = noise_at(vec2(xs * 7.0 + t * 0.02, 0.7 + k * 0.23)) * 0.6
			+ noise_at(vec2(xs * 19.0 - t * 0.03, 0.2 + k * 0.31)) * 0.4;
		ray = smoothstep(0.3, 0.75, ray);
		// Where along it the curtain is bright and where it thins out to nothing.
		float lit = smoothstep(0.36, 0.6, noise_at(vec2(xs * 0.22 - t * 0.003, 0.13 + k * 0.5)));
		// The taller the ray, the brighter: they shoot up from the hem.
		float tall = 0.03 + 0.13 * ray;
		float f = d < 0.0 ? 1.0 + d / 0.012 : exp(-d / tall) * (0.3 + 0.7 * ray);
		// The hem's own bright line.
		f += d >= 0.0 ? 0.5 * (1.0 - smoothstep(0.0, 0.012, d)) : 0.0;
		float a = clamp(f * lit, 0.0, 1.2) * (0.5 - k * 0.18);
		// Green low, through teal to violet high, a faint pink under the brightest hems.
		vec3 col = mix(vec3(0.3, 1.0, 0.55), vec3(0.25, 0.75, 0.8), smoothstep(0.02, 0.1, d));
		col = mix(col, vec3(0.7, 0.3, 1.0), smoothstep(0.06, 0.2, d));
		col = mix(col, vec3(1.0, 0.4, 0.65), (1.0 - smoothstep(-0.012, 0.0, d)) * 0.6);
		out_c.rgb = out_c.a + a > 0.0 ? mix(out_c.rgb, col, a / (out_c.a + a)) : out_c.rgb;
		out_c.a = 1.0 - (1.0 - out_c.a) * (1.0 - clamp(a, 0.0, 1.0));
	}
	out_c.a *= aurora.x;
	ivec2 b = ivec2(mod(p, 4.0));
	int m[16] = int[](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
	out_c.a = floor(out_c.a * 8.0 + (float(m[b.y * 4 + b.x]) + 0.5) / 16.0) / 8.0;
	return out_c;
}

// The rainbow at pixel `p` of the screen's own grid (a picture `size` pixels): an arc of
// six bands of whole pixels, red outside, round a point far off the screen away from
// the sun, so it hangs where the sky would be and stays put on the glass as the world
// glides (a rainbow goes along with the one who looks); the sky inside it a little
// lighter, a faint second bow outside with its colours turned round, and its feet
// fading towards the near side of the view. rgb its colour, a how much of it.
vec4 rainbow_at(vec2 p, vec2 size) {
	vec3 bands[6] = vec3[](vec3(0.95, 0.27, 0.25), vec3(1.0, 0.6, 0.22), vec3(1.0, 0.92, 0.38),
		vec3(0.38, 0.86, 0.36), vec3(0.3, 0.52, 1.0), vec3(0.62, 0.38, 0.92));
	float half_diag = length(size) * 0.5;
	float band = max(1.0, floor(min(size.x, size.y) / 80.0));
	float radius = half_diag * 1.3;
	vec2 dir = rainbow.zw;
	vec2 off = p + 0.5 - size * 0.5;
	// How far the screen reaches from its middle along the bow's way, so its top stands
	// as high on a wide screen as on a tall one.
	float reach = 0.5 * dot(abs(dir), size);
	vec2 rel = off - dir * (reach * rainbow.y - radius);
	float t = (radius - length(rel)) / band;
	float feet = smoothstep(-0.75, 0.15, dot(off, dir) / half_diag);
	vec4 out_c = vec4(0.0);
	if (t >= 0.0 && t < 6.0) {
		out_c = vec4(bands[int(t)], 0.32);
	} else if (t >= 6.0 && t < 18.0) {
		out_c = vec4(vec3(1.0), 0.07 * (1.0 - (t - 6.0) / 12.0));
	} else if (t < -8.0 && t >= -14.0) {
		out_c = vec4(bands[int(-8.0 - t)], 0.11);
	}
	out_c.a *= feet * rainbow.x;
	// In steps of an eighth, dithered on the screen's grid: whole pixels, no smear.
	ivec2 b = ivec2(mod(p, 4.0));
	int m[16] = int[](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
	out_c.a = floor(out_c.a * 8.0 + (float(m[b.y * 4 + b.x]) + 0.5) / 16.0) / 8.0;
	return out_c;
}

// How dull the glass is at its pixel `p` of `size`, 0 clear .. 1 at the very edge: grown in by `far` (0..1) from the
// edges, `wide` pixels along them and more in the corners, by an uneven line.
float glass_dull(vec2 p, vec2 size, float far, float wide) {
	vec2 c = min(p, size - 1.0 - p);
	float near = min(c.x, c.y);
	float both = 1.0 - smoothstep(0.0, 70.0, length(c));
	float most = far * (wide + 34.0 * both);
	if (near > most * 1.55) {
		return 0.0;
	}
	float reach = max(most * (0.45 + 1.1 * (noise_at(p / 420.0) * 0.65 + noise_at(p / 130.0 + 0.4) * 0.35)), 1.0);
	return clamp((reach - near) / reach, 0.0, 1.0);
}

// The frost's crystals at pixel `p` of the glass (`size` pixels): x when they grow there, 0..1 (1: never), y how bright,
// z which way its thread runs (half a round is 1), w how much the sun may burn there.
// Four strips along the edges, each from another part of the picture's, and a corner in each corner.
vec4 frost_at(vec2 p, vec2 size) {
	vec2 far = size - 1.0 - p;
	vec4 best = vec4(1.0, 0.0, 0.0, 0.0);
	vec4 depth = vec4(p.x, far.x, p.y, far.y);
	vec4 along = vec4(p.y + 31.0, p.y + 150.0, p.x + 97.0, p.x + 201.0);
	vec2 c = min(p, far);
	bool corner = c.x + c.y < 84.0;
	if (!corner) {
		for (int i = 0; i < 4; i++) {
			if (depth[i] < 64.0) {
				vec4 t = texelFetch(glass_frost, ivec2(int(along[i]) & 255, int(depth[i])), 0);
				t.w = 1.0 - t.w;
				if (t.y + t.w > best.y + best.w) {
					best = t;
				}
			}
		}
	}
	if (c.x < 128.0 && c.y < 128.0) {
		// The two corners of the picture, turned over so that no two of the screen's are alike.
		bool left = p.x < far.x;
		bool top = p.y < far.y;
		ivec2 q = ivec2(c);
		if (left != top) {
			q = q.yx;
		}
		q += ivec2(top ? 0 : 128, 64);
		vec4 t = texelFetch(glass_frost, q, 0);
		t.w = 1.0 - t.w;
		if (t.y + t.w > best.y + best.w) {
			best = t;
		}
	}
	return best;
}

// The colour `c` at pixel `p` of the glass with the sun on the ice there (`f` of frost_at): as on brushed metal a thread
// takes the light where it lies across it, so a pale gold sweeps round the fans as frost_shine moves, and the few streaks
// on them (f.w) flare up in turn, white in the middle with a golden glow.
vec3 sunny_ice(vec3 c, vec2 p, vec4 f) {
	float turned = cos(6.2831853 * (f.z + 0.5 * (frost_shine.x + 0.8 * frost_shine.y) + dot(p, vec2(0.0031, -0.0019))));
	c = mix(c, c * vec3(1.1, 0.99, 0.84), smoothstep(0.1, 1.0, turned) * f.y * frost_shine.z);
	float burn = f.w * smoothstep(0.0, 0.8, turned) * frost_shine.z;
	c = mix(c, vec3(1.0, 0.80, 0.46), min(1.0, burn * 1.3));
	return mix(c, vec3(1.3, 1.22, 1.0), smoothstep(0.5, 0.8, burn));
}

// The picture `c` under the frosted glass at its pixel `p` (`size` pixels), `dull` as glass_dull has it, `light` the
// light on the ice: whitened in dithered steps with grains in it, and the crystals over that, a bluish shade beside them
// so they show over snow, a glint on one now and then.
vec3 frosted(vec3 c, vec2 p, vec2 size, float dull, float dither, vec3 light) {
	vec3 ice = ICE * light;
	if (dull > 0.0) {
		c = mix(c, ice, floor(dull * 5.0 + dither + 0.5) / 5.0 * 0.6);
		c += step(0.93, crt_hash(p)) * 0.1 * smoothstep(0.1, 0.4, dull) * light;
	}
	float grown = frost_state.y * 1.05;
	vec4 f = frost_at(p, size);
	if (f.y > 0.0 && grown > f.x) {
		// Between the light threads lie dark ones, else a fan would be lost on snow.
		c = mix(c, mix(ICE_DEEP * light, ice, smoothstep(0.25, 0.8, f.y)), clamp((grown - f.x) * 12.0, 0.35, 1.0) * 0.75 * smoothstep(0.0, 0.3, f.y));
		float own = crt_hash(p + 3.0);
		if (f.y > 0.95 && own > 0.93) {
			c += 0.5 * pow(max(0.0, sin(frost_state.x * 1.4 + own * 900.0)), 12.0) * light;
		}
	} else {
		vec4 g = frost_at(p - 1.0, size);
		if (g.y > 0.6 && grown > g.x) {
			c = mix(c, vec3(0.3, 0.45, 0.7) * light, 0.45);
		}
	}
	if (frost_shine.z > 0.0 && f.y + f.w > 0.0 && grown > min(f.x, 0.9)) {
		c = sunny_ice(c, p, f);
	}
	return c;
}

// Colour `c` in the lilac palette, `d` as in retro_color: by its brightness alone, along a curve that makes a lit lawn cream
// with lilac dots by day and leaves the night violet (retro_lift tells how much of the day there is).
vec3 lilac_color(vec3 c, float d) {
	const float FROM[7] = float[](0.0, 0.2, 0.38, 0.5, 0.6, 0.72, 1.0);
	const float DAY[7] = float[](0.0, 0.0, 0.26, 0.55, 0.76, 0.95, 1.0);
	const float NIGHT[7] = float[](0.0, 0.06, 0.2, 0.48, 0.71, 0.91, 1.0);
	float day = clamp((retro_lift - 0.45) / 0.55, 0.0, 1.0);
	float l = pow(dot(c, vec3(0.299, 0.587, 0.114)), mix(0.5, 0.62, day));
	float t = 1.0;
	for (int i = 0; i < 6; i++) {
		if (l < FROM[i + 1]) {
			t = mix(mix(NIGHT[i], DAY[i], day), mix(NIGHT[i + 1], DAY[i + 1], day), (l - FROM[i]) / (FROM[i + 1] - FROM[i]));
			break;
		}
	}
	t *= 5.0;
	float low = floor(t);
	// Between two tones in steps, as the greys of 1 bit.
	return lilac(min(int(low) + (floor((t - low) * 4.0 + 0.5) / 4.0 > d ? 1 : 0), 5));
}

// Brings colour `c` to the retro palette (`retro`), `d` the big pixel's ordered dither
// threshold, 0..1.
vec3 retro_color(vec3 c, float d) {
	if (retro == 1) {
		// The NES's palette: the colour, richer first (the palette's greys would take the
		// muted greens of the crowns) and nudged by the dither, looked up in retro_lut, which
		// holds the nearest of the palette's 55 for each of 32 levels of red, green and blue.
		float g = dot(c, vec3(0.299, 0.587, 0.114));
		c = clamp(mix(vec3(g), c, 1.6), 0.0, 1.0);
		ivec3 k = ivec3(clamp(floor((c + (d - 0.5) * 0.16) * 31.0 + 0.5), 0.0, 31.0));
		return texelFetch(retro_lut, ivec2(k.b * 32 + k.r, k.g), 0).rgb;
	}
	if (retro == 2) {
		// The greys in five steps, black, three patterns and white, so a surface keeps one
		// even pattern instead of a noise of dots; brightness spread wider first, so the
		// picture is not all half grey.
		float l = dot(c, vec3(0.299, 0.587, 0.114));
		l = clamp((l - 0.45) * 1.7 + 0.5, 0.0, 1.0);
		return vec3(step(d, floor(l * 4.0 + 0.5) / 4.0));
	}
	if (retro == 4) {
		return lilac_color(c, d);
	}
	// Colours a little richer and harder first: the palette is far from the picture's.
	float g = dot(c, vec3(0.299, 0.587, 0.114));
	c = clamp((mix(vec3(g), c, 1.4) - 0.45) * 1.3 + 0.5, 0.0, 1.0);
	// The nearest two colours of the palette, and between them by the dither: how far `c`
	// lies from the first toward the second.
	int a = 0;
	int b = 1;
	float da = 1e9;
	float db = 1e9;
	for (int i = 0; i < 4; i++) {
		vec3 e = c - cga(i);
		float k = dot(e, e);
		if (k < da) {
			db = da;
			b = a;
			da = k;
			a = i;
		} else if (k < db) {
			db = k;
			b = i;
		}
	}
	vec3 ab = cga(b) - cga(a);
	float t = clamp(dot(c - cga(a), ab) / dot(ab, ab), 0.0, 1.0);
	// In steps too, as the greys of 1 bit.
	return floor(t * 4.0 + 0.5) / 4.0 > d ? cga(b) : cga(a);
}

// The first pixel of the big pixel (retro_px) under `uv`, in pixels of the picture: the
// big pixels start at the world's pixels that divide by their size.
vec2 big_pixel(vec2 uv, vec2 texel) {
	vec2 pp = floor(uv / texel);
	return pp - mod(pp + floor(view_origin + 0.5), retro_px);
}

// The bright part of the picture around `uv`, blurred: eight filtered taps on two rings.
vec3 crt_bloom(vec2 uv, vec2 texel) {
	vec3 sum = vec3(0.0);
	for (int i = 0; i < 8; i++) {
		float a = float(i) * 0.785398 + (i >= 4 ? 0.392699 : 0.0);
		float r = i >= 4 ? 3.0 : 1.5;
		vec3 s = texture(crt_view, uv + vec2(cos(a), sin(a)) * r * texel).rgb;
		float l = max(s.r, max(s.g, s.b));
		sum += s * smoothstep(crt_threshold, 1.0, l);
	}
	return sum / 8.0 * 0.5;
}

// A death's look over the graded picture (see death_look): the world fades, cools,
// darkens or goes sepia round the body, rings run out from it, night or fog closes in.
// Everything goes by world pixels, `dither` is the 4x4 matrix's (-0.5..0.5).
vec3 death_grade(vec3 c, vec2 px, float dither) {
	float k = death_mix;
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	vec2 rel = px + 0.5 - death_at;
	float d = length(vec2(rel.x, rel.y / 0.8));
	if (death_look == 1) {
		// A small light over the body: dusk all round, its glow in bands on the ground.
		c = mix(c, vec3(l) * vec3(0.85, 0.92, 1.08), 0.75 * k) * (1.0 - 0.35 * k);
		float g = length(px + 0.5 - death_light.xy);
		c += floor(clamp(1.0 - g / 24.0, 0.0, 1.0) * 3.0) / 3.0 * vec3(0.43, 0.33, 0.16) * 0.6 * death_light.z;
		if (g < 4.5 && dither < 0.0) {
			c = mix(c, vec3(1.0, 0.86, 0.55), 0.4 * death_light.z);
		}
	} else if (death_look == 2 || death_look == 4 || death_look == 8 || death_look == 9) {
		// Dust, flowers, moths, leaves: the world a little paler and dimmer.
		float sat = death_look == 2 ? 0.5 : death_look == 8 ? 0.45 : 0.3;
		vec3 hue = death_look == 9 ? vec3(1.1, 0.95, 0.8) : death_look == 4 ? vec3(0.92, 0.9, 1.05) : vec3(1.0);
		c = mix(c, vec3(l) * hue, sat * k) * (1.0 - (death_look == 4 ? 0.3 : 0.22) * k);
	} else if (death_look == 3) {
		// Sepia, the body left in colour, and a dark dithered ring closing in on it.
		// Near it only what is not green (the grass round it goes sepia with the rest).
		float keep = step(length(rel / vec2(11.0, 7.0)), 1.0) * step(c.g, max(c.r, c.b) + 0.02);
		c = mix(c, vec3(l) * vec3(1.07, 0.9, 0.68), 0.85 * k * (1.0 - keep));
		float r = 150.0 - 90.0 * k;
		float dark = clamp((d - r) / 40.0, 0.0, 1.0);
		float dk = (0.25 + 0.45 * step(dither + 0.5, dark)) * k * clamp((d - r) / 10.0, 0.0, 1.0);
		c = mix(c, vec3(0.12, 0.086, 0.055), dk);
	} else if (death_look == 5 || death_look == 10) {
		// A ghost, snow: the world cold and pale; round the ghost a faint blue glow.
		c = mix(c, vec3(l) * vec3(0.9, 0.96, 1.1), 0.58 * k) * (1.0 - 0.22 * k);
		float g = length(px + 0.5 - death_light.xy);
		c += floor(clamp(1.0 - g / 16.0, 0.0, 1.0) * 3.0) / 3.0 * vec3(0.16, 0.22, 0.31) * 0.6 * death_light.z;
	} else if (death_look == 6) {
		// Rings run out from the body every 1.1 s; behind the first the world is grey.
		float dr = length(vec2(rel.x, rel.y / 0.75));
		float reach = max(0.0, (death_time - 0.5) * 30.0);
		float passed = clamp((reach - dr) / 30.0, 0.0, 1.0) * k;
		c = mix(c, vec3(l) * vec3(0.95, 0.97, 1.05), 0.7 * passed) * (1.0 - 0.25 * passed);
		float wave = reach - dr;
		float at = mod(wave, 33.0);
		if (wave > 0.0 && wave < 33.0 * 5.0 && at < 1.4 && dither + 0.5 < (1.0 - dr / 120.0) * k) {
			c = mix(c, vec3(0.92, 0.94, 1.0), 0.65);
		}
	} else if (death_look == 7) {
		// Night falls at once; only a warm patch round the body stays lit.
		vec3 night = c * 0.35 + vec3(l) * vec3(0.25, 0.32, 0.55) * 0.4;
		float lit = clamp((22.0 - d) / 10.0, 0.0, 1.0);
		lit = step(dither + 0.5, lit) * 0.6 + floor(lit * 2.0) / 2.0 * 0.4;
		vec3 warm = mix(vec3(l) * vec3(1.0, 0.72, 0.42), c, 0.3);
		c = mix(c, mix(night, warm, lit), k);
	} else if (death_look == 11) {
		// The stars: a deep night blue.
		c = mix(c, vec3(l) * vec3(0.35, 0.42, 0.7), 0.7 * k);
	} else if (death_look == 12) {
		// Fog creeps in from the edges in four dithered steps till the body's glade is left.
		float t = death_time;
		float n = (sin(px.x * 0.09 + t * 0.6) + sin(px.y * 0.07 - t * 0.4) + sin((px.x + px.y) * 0.05 + t * 0.3)) / 3.0;
		c = mix(c, vec3(l), 0.4 * k) * (1.0 - 0.1 * k);
		float r = 160.0 - 130.0 * k;
		float dens = clamp((d - r) / 40.0 + n * 0.35, 0.0, 0.9);
		float f = clamp(floor(dens * 4.0 + dither + 0.5) / 4.0, 0.0, 0.9) * step(0.001, k);
		c = mix(c, vec3(0.8, 0.83, 0.86) * clamp(exposure, 0.3, 1.0) * tint, f);
	}
	return c;
}

// How much of a grey line the always-on screen draws at `uv`: a pixel of the flat picture whose right or lower
// neighbour has another colour (another thing, or another face of it), so every outline is one pixel wide and
// unbroken where the things meet.
float aod_line(vec2 uv, vec2 px, sampler2D tex) {
	vec2 c = floor(uv / px) + 0.5;
	vec3 o = texture(tex, c * px).rgb;
	vec3 r = abs(texture(tex, (c + vec2(1.0, 0.0)) * px).rgb - o);
	vec3 d = abs(texture(tex, (c + vec2(0.0, 1.0)) * px).rgb - o);
	vec3 m = max(r, d);
	if (max(m.r, m.g) > AOD_PART) {
		return AOD_INK;
	}
	return m.b > AOD_PART ? AOD_FACE_INK : 0.0;
}


void fragment() {
	vec2 uv = UV;
	// Where this pixel is on the screen, 0..1.
	vec2 picture = crt_scale / TEXTURE_PIXEL_SIZE;
	vec2 sp = (crt_screen.zw + UV * picture) / crt_screen.xy;
	float edge = 1.0;
	float band = 0.0;
	// The drop on the glass here: xy how far it moves the picture, z its light, w how clear it keeps the mist.
	vec4 drop = vec4(0.0);
	vec2 glass = vec2(0.0);
	vec3 src;
	if (crt_on) {
		// The tube's curve: the middle swells, the corners bend away and go black.
		// Offsets go by the screen's long side, the same either way the phone is held; the
		// bend goes by the diagonal (a corner at 0.5 as on a square), so it is round.
		float long_side = max(crt_screen.x, crt_screen.y);
		vec2 cc = sp - 0.5;
		vec2 cn = cc * crt_screen.xy / length(crt_screen.xy) * 1.41421;
		sp = 0.5 + cc * (1.0 + crt_curve * dot(cn, cn) * 4.0) / (1.0 + crt_curve);
		vec2 out_px = min(sp, 1.0 - sp) * crt_screen.xy;
		edge = clamp(min(out_px.x, out_px.y) / 2.0, 0.0, 1.0);
		vec2 read = sp;
		// The glass does not swim or jitter with the picture.
		glass = glass_px((sp * crt_screen.xy - crt_screen.zw) / picture, TEXTURE_PIXEL_SIZE);
		if (sway > 0.0 || trip > 0.0 || spores.x > 0.0) {
			read += sway_shift(sp) / picture;
		}
		if (crt_jitter > 0.0) {
			// Rows of two screen pixels wander sideways, a little each frame and in a slow wave.
			float line = floor(sp.y * crt_screen.y / 2.0);
			float frame = floor(TIME * 30.0);
			float jit = crt_jitter * long_side / crt_screen.x;
			read.x += (crt_hash(vec2(line, frame)) - 0.5) * jit + sin(sp.y * 37.0 + TIME * 2.3) * jit * 0.6;
			// The torn band near the bottom: rows thrown far aside and snow.
			float band_y = 0.93 + 0.03 * sin(TIME * 0.7);
			float in_band = 1.0 - smoothstep(0.0, 0.02, abs(sp.y - band_y));
			read.x += in_band * crt_band * (crt_hash(vec2(line, frame + 7.0)) - 0.3) * 0.03 * long_side / crt_screen.x;
			band = in_band * crt_band;
		}
		uv = (read * crt_screen.xy - crt_screen.zw) / picture;
		if (heat_power != vec4(0.0)) {
			uv.x += heat_shift(floor(uv / TEXTURE_PIXEL_SIZE)) * TEXTURE_PIXEL_SIZE.x;
		}
		if (drop_state.z > 0.0) {
			drop = drops_at(glass - view_margin);
			uv += drop.xy * TEXTURE_PIXEL_SIZE;
		}
		if (retro_px > 1.0) {
			uv = (big_pixel(uv, TEXTURE_PIXEL_SIZE) + 0.5) * TEXTURE_PIXEL_SIZE;
		}
		float off = crt_rgb * long_side / picture.x;
		if (tilt.x > 0.0) {
			vec2 at = tilt_uv(uv, TEXTURE_PIXEL_SIZE);
			src = vec3(texture(crt_view, at + vec2(off, 0.0)).r, texture(crt_view, at).g, texture(crt_view, at - vec2(off, 0.0)).b);
		} else {
			src = vec3(texture(TEXTURE, uv + vec2(off, 0.0)).r, texture(TEXTURE, uv).g, texture(TEXTURE, uv - vec2(off, 0.0)).b);
		}
		if (crt_bleed > 0.0) {
			// Colour smeared to the right along the row; the brightness stays sharp.
			float b = crt_bleed * long_side / picture.x;
			vec3 smear = (texture(crt_view, uv - vec2(b, 0.0)).rgb * 2.0 + texture(crt_view, uv - vec2(b * 2.0, 0.0)).rgb
				+ texture(crt_view, uv).rgb) / 4.0;
			vec3 w = vec3(0.299, 0.587, 0.114);
			src = clamp(vec3(dot(src, w)) + smear - vec3(dot(smear, w)), 0.0, 1.0);
		}
	} else {
		glass = glass_px(uv, TEXTURE_PIXEL_SIZE);
		if (sway > 0.0 || trip > 0.0 || spores.x > 0.0) {
			uv += sway_shift(sp) * TEXTURE_PIXEL_SIZE;
		}
		if (heat_power != vec4(0.0)) {
			uv.x += heat_shift(floor(uv / TEXTURE_PIXEL_SIZE)) * TEXTURE_PIXEL_SIZE.x;
		}
		if (drop_state.z > 0.0) {
			drop = drops_at(glass - view_margin);
			uv += drop.xy * TEXTURE_PIXEL_SIZE;
		}
		if (trip > 0.0 || spores.x > 0.0) {
			// The picture breathes: it swells and shrinks slowly round the middle.
			uv = 0.5 + (uv - 0.5) * (1.0 - max(trip, spores.x) * 0.025 * (0.5 + 0.5 * sin(TIME * 0.8)));
		}
		if (retro_px > 1.0) {
			// The big pixel, read in one filtered tap at its middle (crt_view): its middle four
			// pixels averaged, so the fine detail does not turn into a noise of dots; uv stays
			// on its first pixel.
			vec2 pp = big_pixel(uv, TEXTURE_PIXEL_SIZE);
			uv = (pp + 0.5) * TEXTURE_PIXEL_SIZE;
			src = texture(crt_view, (pp + retro_px * 0.5) * TEXTURE_PIXEL_SIZE).rgb;
		} else if (tilt.x > 0.0) {
			src = texture(crt_view, tilt_uv(uv, TEXTURE_PIXEL_SIZE)).rgb;
		} else {
			src = texture(TEXTURE, uv).rgb;
		}
	}
	if (chroma.x > 0.0 || chroma.y > 0.0) {
		// Red to the right and outwards, blue the other way: a little in the middle, the most in the corners.
		vec2 q = (UV - 0.5) / TEXTURE_PIXEL_SIZE / length(0.5 / TEXTURE_PIXEL_SIZE);
		vec2 off = (vec2(chroma.x, 0.0) + q * dot(q, q) * chroma.y) * TEXTURE_PIXEL_SIZE;
		// Read filtered (crt_view): a shift of half a pixel is a blend, not a flip between two pixels.
		src = vec3(texture(crt_view, uv + off).r, src.g, texture(crt_view, uv - off).b);
	}
	if (sway > 0.0) {
		// The second image, a few pixels off and wandering, comes and goes.
		vec2 off = vec2(sin(TIME * 0.7), cos(TIME * 0.53)) * (1.5 + 2.5 * sway) * TEXTURE_PIXEL_SIZE;
		float ghost = sway * (0.22 + 0.13 * sin(TIME * 0.9));
		src = mix(src, texture(TEXTURE, uv + off).rgb, ghost);
	}
	if (trip > 0.0) {
		// Red and blue drift apart round the picture, and a second image, turned along
		// the colour wheel, wanders the other way.
		float a = TIME * 0.9;
		vec2 split = vec2(cos(a), sin(a)) * trip * (1.0 + 1.0 * sin(TIME * 1.3)) * TEXTURE_PIXEL_SIZE;
		src = vec3(texture(TEXTURE, uv + split).r, src.g, texture(TEXTURE, uv - split).b);
		vec2 off = vec2(sin(TIME * 0.45 + 2.0), cos(TIME * 0.61)) * 5.0 * trip * TEXTURE_PIXEL_SIZE;
		src = mix(src, hue_turn(texture(TEXTURE, uv - off).rgb, 2.1), trip * (0.18 + 0.07 * sin(TIME * 1.1)));
	}
	if (menu_blur > 0.0) {
		src = mix(src, menu_blurred(uv, TEXTURE_PIXEL_SIZE, mix(1.0, MENU_REACH, menu_blur)), menu_blur);
	}
	// The glass dulled by the frost and misted by the rain; a drop is clear, and the way it wiped.
	vec2 glass_size = 1.0 / TEXTURE_PIXEL_SIZE - 2.0 * view_margin;
	float ice = 0.0;
	float mist = 0.0;
	if (frost_state.y > 0.0) {
		ice = glass_dull(glass - view_margin, glass_size, frost_state.y, 28.0) * (1.0 - drop.w);
	}
	if (drop_state.y > 0.0) {
		mist = glass_dull(glass - view_margin, glass_size, drop_state.y, 30.0) * (1.0 - drop.w);
	}
	float dull = max(ice, mist);
	if ((storm_blur > 0.0 || dull > 0.0) && retro == 0) {
		// Before the haze and the colours, which lie over the soft picture as over the sharp one.
		// One blur for the storm and the dulled glass, as wide as the wider of them.
		float reach = max(storm_blur > 0.0 ? 3.0 * SPORES_REACH : 0.0, GLASS_BLUR * min(1.0, 0.3 + dull));
		vec3 blur = vec3(0.0);
		for (int i = 0; i < 8; i++) {
			float a = float(i) * 0.785398 + (i >= 4 ? 0.392699 : 0.0);
			blur += texture(crt_view, uv + vec2(cos(a), sin(a)) * TEXTURE_PIXEL_SIZE * (i >= 4 ? 1.0 : 0.5) * reach).rgb;
		}
		float r = clamp(length((UV - 0.5) * 2.0), 0.0, 1.0);
		src = mix(src, blur / 8.0, max(storm_blur * STORM_MOST * r, smoothstep(0.0, 0.25, dull)) * (1.0 - drop.w));
		if (storm_rain.w > 0.0) {
			vec2 at = floor(view_origin + uv / TEXTURE_PIXEL_SIZE) + 0.5;
			float pace = length(storm_rain.xy);
			vec2 falls = storm_rain.xy / max(pace, 1.0);
			float line = max(rain_streak(at, falls, storm_rain.z, pace, 3.0, 30.0, 8.0, 0.42 * storm_rain.w),
				0.8 * rain_streak(at, falls, storm_rain.z, pace, 4.0, 21.0, 6.0, 0.36 * storm_rain.w));
			line = max(line, rain_near(at, falls, storm_rain.z, pace * 1.5, 5.0, 3.0, 70.0, 28.0, 0.24 * storm_rain.w * storm_near));
			line = max(line, 0.75 * rain_near(at, falls, storm_rain.z, pace * 2.3, 6.0, 6.0, 170.0, 66.0, 0.3 * storm_rain.w * storm_near));
			src = mix(src, vec3(0.75, 0.85, 1.0) * storm_rain_light, line * 0.55 * smoothstep(0.0, 0.6, storm_blur * r) * (1.0 - 0.8 * step(1.0, drop.w)));
		}
	}
	src = clamp(src + drop.z, 0.0, 1.0);
	vec3 c = src * exposure;
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(vec3(l), c, saturation);
	c = (c - 0.5) * contrast + 0.5;
	c = c * tint + shadow_tint * (1.0 - clamp(l * 1.6, 0.0, 1.0));
	c = mix(c, src * exposure, smoothstep(0.3, 0.75, l) * keep_highlights);
	vec2 px = floor(view_origin + uv / TEXTURE_PIXEL_SIZE);
	ivec2 b = ivec2(mod(px, 4.0));
	int m[16] = int[](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
	float dither = (float(m[b.y * 4 + b.x]) + 0.5) / 16.0 - 0.5;
	if (umbra.w > 0.0) {
		// Behind the edge the land is darker, in three dithered steps on the world's own pixels; lights keep theirs.
		float run = dot(px - view_origin - 0.5 / TEXTURE_PIXEL_SIZE, umbra.xy) - umbra.z;
		float k = clamp(0.5 - run / 90.0, 0.0, 1.0);
		k = floor(k * 3.0 + dither + 0.5) / 3.0;
		c *= mix(vec3(1.0), vec3(0.34, 0.42, 0.66), k * umbra.w * (1.0 - 0.8 * smoothstep(0.75, 1.0, l)));
	}
	if (far_flash.w > 0.0) {
		// Its light on the land from beyond the edge, in dithered steps, and a little of it in the air.
		vec2 half_px = 0.5 / TEXTURE_PIXEL_SIZE;
		vec2 at = px - view_origin - half_px;
		float from_edge = dot(abs(far_flash.xy), half_px) - dot(at, far_flash.xy);
		vec2 along = vec2(-far_flash.y, far_flash.x);
		float aside = dot(at, along) / dot(abs(along), half_px) - far_flash.z;
		float lit = exp(-from_edge / 95.0) * (0.3 + 0.7 * exp(-aside * aside * 3.0)) * far_flash.w;
		lit = floor(lit * 9.0 + dither + 0.5) / 9.0;
		c = c * (1.0 + lit * vec3(3.0, 3.1, 3.6)) + vec3(0.30, 0.31, 0.42) * lit * lit;
	}
	if (rainbow.x > 0.0) {
		// Light added in the air, as warm or cool as the hour's light.
		vec4 bow = rainbow_at(glass, 1.0 / TEXTURE_PIXEL_SIZE);
		c = 1.0 - (1.0 - c) * (1.0 - clamp(bow.rgb * tint, 0.0, 1.0) * bow.a);
	}
	if (aurora.x > 0.0) {
		// Their light on the land: a green glow over what is light already (snow, ice), in
		// broad bands drifting across the ground, and the curtains over the sky.
		vec2 q = px / 16.0;
		float band = noise_at(q / 60.0 + vec2(aurora.y * 0.002, aurora.w));
		band = floor(clamp((band - 0.3) * 2.5 + dither * 0.3, 0.0, 1.0) * 4.0 + 0.5) / 4.0;
		float light = max(c.r, max(c.g, c.b));
		c += vec3(-0.03, 0.3, 0.16) * light * aurora.x * (0.4 + 0.6 * band) + vec3(0.0, 0.02, 0.015) * aurora.x * band;
		vec4 lights = aurora_at(glass, 1.0 / TEXTURE_PIXEL_SIZE);
		c = 1.0 - (1.0 - c) * (1.0 - clamp(lights.rgb, 0.0, 1.0) * lights.a);
	}
	if (haze_amount > 0.0) {
		// Banks from two layers of noise, in whole pixels, with a dithered edge.
		vec2 p = px / 16.0 + haze_offset;
		float n = noise_at(p / 40.0) * 0.65 + noise_at(p / 13.0 + 0.37) * 0.35;
		float bank = clamp((n - 0.35) * 3.0 + dither * 0.25, 0.0, 1.0);
		float k = haze_amount * mix(1.0, floor(bank * 4.0 + 0.5) / 4.0, haze_patchy);
		c = mix(c, haze_color, k);
	}
	if (sway > 0.0) {
		// The eyelids: the edges darken and lift again, slowly, more the more tired.
		vec2 shape = vec2(crt_screen.x / crt_screen.y, 1.0);
		float d = length((sp - 0.5) * shape) / length(shape * 0.5);
		float lids = sway * (0.45 + 0.25 * sin(TIME * 0.6));
		c *= 1.0 - lids * smoothstep(0.35, 1.05, d);
	}
	if (trip > 0.0) {
		// The colours run round the wheel in waves from the middle and grow richer; the
		// edges glow, teal to violet and back.
		vec2 shape = vec2(crt_screen.x / crt_screen.y, 1.0);
		float d = length((sp - 0.5) * shape) / length(shape * 0.5);
		float turn = 0.25 * sin(TIME * 0.3) + 0.4 * sin(d * 7.0 - TIME * 1.5 + sp.x * 3.0);
		c = hue_turn(c, turn * trip);
		float cl = dot(c, vec3(0.299, 0.587, 0.114));
		c = mix(vec3(cl), c, 1.0 + 0.45 * trip);
		vec3 glow = mix(vec3(0.25, 0.95, 0.8), vec3(0.75, 0.35, 1.0), 0.5 + 0.5 * sin(TIME * 0.7));
		c = mix(c, glow, trip * (0.28 + 0.1 * sin(TIME * 1.7)) * smoothstep(0.5, 1.1, d));
	}
	if (dream > 0.0) {
		vec2 shape = vec2(crt_screen.x / crt_screen.y, 1.0);
		float d = length((sp - 0.5) * shape) / length(shape * 0.5);
		float soft = dream * smoothstep(0.12, 0.85, d);
		vec3 glow = vec3(0.0);
		vec3 blur = vec3(0.0);
		for (int i = 0; i < 8; i++) {
			float a = float(i) * 0.785398 + (i >= 4 ? 0.392699 : 0.0);
			vec2 way = vec2(cos(a), sin(a)) * TEXTURE_PIXEL_SIZE;
			vec3 s = texture(TEXTURE, uv + way * (i >= 4 ? 5.0 : 2.5)).rgb * exposure;
			glow += s * smoothstep(0.6, 1.0, max(s.r, max(s.g, s.b)));
			blur += texture(TEXTURE, uv + way * (i >= 4 ? 3.0 : 1.5) * (0.5 + 2.0 * soft)).rgb;
		}
		// The blur shifts the graded colour by how the picture round differs from the pixel.
		c += (blur / 8.0 - src) * exposure * min(1.0, soft * 1.4);
		c += glow / 8.0 * 0.45 * dream;
		float dl = dot(c, vec3(0.299, 0.587, 0.114));
		vec3 blue = vec3(0.55, 0.7, 1.0) * dl * 0.9 + vec3(0.01, 0.02, 0.05);
		c = mix(c, blue, 0.5 * dream);
		// The whole picture sinks towards a deep night blue.
		c = mix(c, vec3(0.02, 0.04, 0.12), 0.12 * dream);
		c *= 1.0 - dream * 0.15 * smoothstep(0.25, 1.05, d);
	}
	if (drunk > 0.0) {
		vec2 shape = vec2(crt_screen.x / crt_screen.y, 1.0);
		float d = length((sp - 0.5) * shape) / length(shape * 0.5);
		float soft = drunk * smoothstep(0.02, 0.7, d);
		vec3 blur = vec3(0.0);
		for (int i = 0; i < 8; i++) {
			float a = float(i) * 0.785398 + (i >= 4 ? 0.392699 : 0.0);
			vec2 way = vec2(cos(a), sin(a)) * TEXTURE_PIXEL_SIZE;
			blur += texture(TEXTURE, uv + way * (i >= 4 ? 4.0 : 2.0) * (0.75 + 3.0 * soft)).rgb;
		}
		c += (blur / 8.0 - src) * exposure * min(1.0, 0.35 * drunk + soft * 1.6);
	}
	float softer = max(soft_glow, spores.y);
	if (softer > 0.0) {
		// Soft everywhere, evenly more from the middle out to every edge of the screen (the user's asks 2026-12-22):
		// 0 in the middle, 1 at each edge whatever the screen's shape, the corners as the edges. The taps keep one
		// reach, so a regular pattern (roof tiles) blurs alike everywhere and only the amount changes.
		float r = clamp(length((UV - 0.5) * 2.0), 0.0, 1.0);
		float soft = softer * mix(0.45, 1.0, r);
		vec3 glow = vec3(0.0);
		vec3 blur = vec3(0.0);
		for (int i = 0; i < 8; i++) {
			float a = float(i) * 0.785398 + (i >= 4 ? 0.392699 : 0.0);
			vec3 s = texture(crt_view, uv + vec2(cos(a), sin(a)) * TEXTURE_PIXEL_SIZE * (i >= 4 ? 3.0 : 1.5) * mix(1.0, SPORES_REACH, spores.y)).rgb;
			blur += s;
			glow += s * smoothstep(0.55, 1.0, max(s.r, max(s.g, s.b)));
		}
		c += (blur / 8.0 - src) * exposure * min(1.0, soft * 0.85);
		c += glow / 8.0 * exposure * tint * 0.3 * softer * (0.6 + 0.4 * r);
	}
	if (death_look > 0) {
		c = death_grade(c, px, dither);
	}
	if (heart > 0.0) {
		c = (c - 0.45) * (1.0 + 0.6 * heart) + 0.45;
		c *= 1.0 - 0.4 * heart;
		c = mix(c, c * vec3(1.0, 0.75, 0.75), heart * 0.5);
	}
	ivec2 gb = ivec2(mod(glass, 4.0));
	float glass_dither = (float(m[gb.y * 4 + gb.x]) + 0.5) / 16.0 - 0.5;
	if (mist > 0.0) {
		c = mix(c, MIST * max(exposure, 0.35) * tint, floor(mist * 5.0 + glass_dither + 0.5) / 5.0 * 0.38);
	}
	if (frost_state.y > 0.0) {
		c = frosted(c, glass - view_margin, glass_size, ice, glass_dither, max(exposure, 0.35) * tint);
	}
	if (retro > 0) {
		// The dither by big pixels, on the world's grid as they are.
		ivec2 rb = ivec2(mod(floor(px / retro_px), 4.0));
		if (retro == 2 || retro == 3) {
			// Four colours lose a dark picture whole: by night its darks are lifted by the
			// sky's light (retro_lift, a gamma), so the ground still shows dim round a fire's
			// patch while the patch itself does not go all white.
			c = pow(max(c, vec3(0.0)), vec3(retro_lift));
		}
		c = retro_color(clamp(c, 0.0, 1.0), (float(m[rb.y * 4 + rb.x]) + 0.5) / 16.0);
	}
	if (crt_on) {
		c += crt_bloom(uv, TEXTURE_PIXEL_SIZE) * crt_glow * exposure * tint;
		// Scanlines, every other one darker by turns (interlace), on the screen's rows.
		float row = sp.y * crt_lines;
		float s = sin(row * 3.14159265);
		c *= 1.0 - crt_scan * s * s;
		c *= 1.0 - crt_interlace * float(mod(floor(row) + crt_field, 2.0) < 1.0);
		// The phosphor stripes: each column lights its own colour best; a stripe is wider
		// on a dense screen (a phone), else it is too fine to see.
		float stripe = max(1.0, floor(max(crt_screen.x, crt_screen.y) / 1100.0 + 0.5));
		float col = mod(floor(sp.x * crt_screen.x / stripe), 3.0);
		vec3 mask = vec3(1.0 - crt_mask);
		mask[int(col)] = 1.0;
		c *= mask * (1.0 + crt_mask * 0.6);
		vec2 cc = sp - 0.5;
		// Dark corners: 0 in the middle, 1 in a corner, by the screen's shape.
		vec2 shape = vec2(crt_screen.x / crt_screen.y, 1.0);
		float d = length(cc * shape) / length(shape * 0.5);
		c *= 1.0 - crt_vignette * smoothstep(0.3, 1.0, d);
		c *= 1.0 + crt_flicker * (sin(TIME * 71.0) + sin(TIME * 23.0) * 0.6);
		// The bright bar rolling slowly down.
		float bar = fract(sp.y - TIME * 0.06) - 0.5;
		c *= 1.0 + crt_roll * exp(-bar * bar * 60.0);
		float grain = crt_hash(floor(sp * crt_screen.xy / 2.0) + fract(TIME) * 91.0) - 0.5;
		c += grain * (crt_noise + band * 0.5);
		c *= edge;
	}
	if (photo_on) {
		c = photo_look(c, UV);
	}
	if (aod > 0.0) {
		c = aod < 0.5 ? c * (1.0 - 2.0 * aod) : vec3(aod_line(uv, TEXTURE_PIXEL_SIZE, TEXTURE) * (2.0 * aod - 1.0));
	}
	c *= 1.0 - MENU_DARK * menu_blur;
	COLOR = vec4(clamp(c, 0.0, 1.0), 1.0);
}
