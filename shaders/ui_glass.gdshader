// A frame of the interface as a lens of pixel glass over the world (the «Стекло» style of the HUD,
// GlassBox): the world's small picture seen through it, bent at the rim towards the middle,
// frosted inside, its colours parting at the very edge, a rim lit from the sun's or the moon's side
// and a shadow a pixel under it. Drawn by GlassBox as one rect grown by GROW UI pixels round the
// frame; everything is worked out per UI pixel, so the shape, the bend and the rim keep the
// interface's pixel grid whatever the screen's scale.
shader_type canvas_item;
render_mode blend_mix;

// The world's picture (CameraRig.graded_vp) twice: as it is and filtered for the frost.
uniform sampler2D world : filter_nearest, repeat_disable;
uniform sampler2D world_soft : filter_linear, repeat_disable;
// Where the world's picture stands on the screen: its top left (CameraRig.container.position) and
// screen pixels per picture pixel.
uniform vec2 shift = vec2(0.0);
uniform float view_scale = 1.0;
// Towards the light on the screen (y down) and how bright the rim is from it (the moon less).
uniform vec2 light_dir = vec2(-0.6, -0.8);
uniform float light_power = 1.0;
// The light's colour on the glint (warm at sunset, blue under the moon).
uniform vec3 light_color : source_color = vec3(1.0);
// The shape: its corners' radius in UI pixels (a half of the shorter side makes a capsule).
uniform float radius = 6.0;
// GlassBox.KINDS: 0 clear, 1 amber (the action), 2 sunken (a slot), 3 sunken and lit (the chosen slot),
// 4 milky (the stick's knob), 5 a window's sheet (denser: frosted wide and darkened, so long text reads).
uniform int kind = 0;
// Drawn inside a window: what it sees is the window's sheet over the world (window_sheet), not the
// world itself, so a row or a slot on a window lies on that window's glass.
uniform bool inside = false;
// The amber look's colour (the action button; a red or green button's own colour).
uniform vec3 tint_color : source_color = vec3(0.91, 0.62, 0.2);
// Pressed: darker, and the lens a pixel flatter.
uniform bool pressed = false;

// UI pixels the drawn rect is grown by round the frame, for the shadow.
const float GROW = 2.0;
// How far (UI pixels) the rim reaches in at most, as a share of the shape's shorter half, and how
// much of that the world is moved by at the very edge.
const float BAND_MOST = 16.0;
const float BAND_SHARE = 0.5;
const float LENS_SHARE = 1.4;
// How much further the red, and how much less far the blue, are moved than the green (the colours
// parting at the rim).
const float SPREAD = 0.5;

varying vec2 local;
varying flat vec2 origin;
varying flat float ui_px;

void vertex() {
	local = VERTEX;
	mat4 m = CANVAS_MATRIX * MODEL_MATRIX;
	origin = (m * vec4(0.0, 0.0, 0.0, 1.0)).xy;
	ui_px = length(m[0].xy);
}

float rounded(vec2 p, vec2 half_size, float r) {
	vec2 q = abs(p) - half_size + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

vec3 seen(vec2 ui_at) {
	vec2 px = (origin + ui_at * ui_px - shift) / view_scale;
	return texture(world, px / vec2(textureSize(world, 0))).rgb;
}

vec3 frosted(vec2 ui_at) {
	vec2 size = vec2(textureSize(world_soft, 0));
	vec2 px = (origin + ui_at * ui_px - shift) / view_scale;
	vec3 c = texture(world_soft, (px + vec2(-1.0, -1.0)) / size).rgb;
	c += texture(world_soft, (px + vec2(1.0, -1.0)) / size).rgb;
	c += texture(world_soft, (px + vec2(-1.0, 1.0)) / size).rgb;
	c += texture(world_soft, (px + vec2(1.0, 1.0)) / size).rgb;
	return c * 0.25;
}

// The world frosted wide (a window's sheet): nine filtered samples WIDE picture pixels apart.
const float WIDE = 3.0;
vec3 frosted_wide(vec2 ui_at) {
	vec2 size = vec2(textureSize(world_soft, 0));
	vec2 px = (origin + ui_at * ui_px - shift) / view_scale;
	vec3 c = vec3(0.0);
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			c += texture(world_soft, (px + vec2(float(x), float(y)) * WIDE) / size).rgb;
		}
	}
	return c / 9.0;
}

// A window's sheet at `ui_at`: the world frosted wide, darkened towards a warm dark tint, more over a
// bright ground, so the window's light letters read whatever lies under it.
const vec3 SHEET_TINT = vec3(0.07, 0.055, 0.045);
vec3 window_sheet(vec2 ui_at) {
	vec3 c = frosted_wide(ui_at);
	float bright = dot(c, vec3(0.3, 0.55, 0.15));
	return mix(c, SHEET_TINT, 0.5 + 0.3 * smoothstep(0.25, 0.85, bright));
}

void fragment() {
	// The drawn rect in UI pixels, from how UV and the position change across a screen pixel.
	vec2 full = vec2(dFdx(local.x) / dFdx(UV.x), dFdy(local.y) / dFdy(UV.y));
	vec2 start = local - UV * full;
	vec2 cell = floor(UV * full + 0.001) + 0.5;
	vec2 half_size = full * 0.5 - GROW;
	float r = min(radius, min(half_size.x, half_size.y));
	vec2 p = cell - full * 0.5;
	float d = rounded(p, half_size, r);
	vec4 outc = vec4(0.0);
	if (d >= 0.0) {
		// The shadow: the shape a pixel lower, faint, outside it only.
		float below = rounded(p - vec2(0.0, 1.0), half_size, r);
		if (below < 0.0) {
			outc = vec4(0.0, 0.0, 0.0, 0.22);
		}
	} else {
		float e = 0.5;
		vec2 n = vec2(rounded(p + vec2(e, 0.0), half_size, r) - rounded(p - vec2(e, 0.0), half_size, r),
			rounded(p + vec2(0.0, e), half_size, r) - rounded(p - vec2(0.0, e), half_size, r));
		n = n / max(length(n), 0.0001);
		bool sunk = kind == 2 || kind == 3;
		bool sheet = kind == 5;
		float band = sunk ? 3.0 : clamp(BAND_SHARE * min(half_size.x, half_size.y), 3.0, sheet ? 8.0 : BAND_MOST);
		float t = clamp(1.0 + d / band, 0.0, 1.0);
		float lens = (sunk ? 2.0 : band * LENS_SHARE) - (pressed ? 1.0 : 0.0);
		// Whole UI pixels: the world inside moves in steps of the interface's pixels.
		float bend = floor(lens * t * t + 0.5);
		vec2 at = start + cell;
		vec3 c;
		vec3 soft;
		if (inside) {
			// On a window: the window's sheet seen through it, already frosted and darkened.
			c = window_sheet(at + n * bend);
			soft = c;
		} else {
			// The colours part by at least a pixel on the rim's outer pixels.
			float spread = max(floor(bend * SPREAD + 0.5), t > 0.75 ? 1.0 : 0.0);
			c.r = seen(at + n * (bend + spread)).r;
			c.g = seen(at + n * bend).g;
			c.b = seen(at + n * max(bend - spread, 0.0)).b;
			if (sheet) {
				// A window: dense in the middle, the bent world clearer only at its rim.
				soft = window_sheet(at + n * bend);
				c = mix(soft, c * 0.85, 0.6 * t * t);
			} else {
				float frost = sunk ? 0.4 : 0.55;
				soft = frosted(at + n * bend);
				c = mix(c, soft, frost * (1.0 - t));
				// Over a bright ground the glass darkens a little, so the white letters on it read (the
				// style's own adaptive tint); over a dark one it stays clear.
				float bright = dot(soft, vec3(0.3, 0.55, 0.15));
				c *= 1.0 - smoothstep(0.35, 0.9, bright) * (kind == 1 ? 0.3 : 0.5);
			}
		}
		vec3 tint = vec3(1.0);
		float tint_mix = 0.1;
		float lift = 0.035;
		if (kind == 1) {
			tint = tint_color;
			tint_mix = 0.62;
			lift = 0.0;
		} else if (kind == 4) {
			// Milky: the stick's knob, over the base's glass.
			tint_mix = 0.38;
			lift = 0.06;
		} else if (sunk) {
			tint = vec3(0.0);
			tint_mix = inside ? 0.35 : 0.22;
			lift = 0.0;
		} else if (sheet) {
			tint_mix = 0.0;
			lift = 0.0;
		} else if (inside) {
			// A clear pane on a window: lighter than the sheet under it.
			tint_mix = 0.14;
			lift = 0.05;
		}
		if (pressed) {
			tint_mix += 0.12;
			tint = tint * 0.7;
		}
		c = mix(c, tint, tint_mix) + lift;
		// The rim: its outer pixel lit from the light's side and the side across, a faint
		// pixel inside it; the dim part of the outer one dithered.
		float facing = dot(n, normalize(light_dir));
		float toward = pow(max(facing, 0.0), 4.0);
		float away = pow(max(-facing, 0.0), 4.0);
		float a = 0.0;
		if (d > -1.0) {
			// A faint line all round, a bright glint where the rim faces the light and a weaker one
			// across, where the light comes out of the glass again.
			a = 0.14 + (0.86 * toward + 0.4 * away) * light_power;
			if (toward + away < 0.1 && mod(cell.x + cell.y, 2.0) > 1.0) {
				a *= 0.5;
			}
			if (sunk) {
				// A sunken slot is lit on the far side: its near rim is in shade.
				a = 0.1 + 0.5 * away * light_power;
			} else if (sheet) {
				a = 0.12 + (0.6 * toward + 0.3 * away) * light_power;
			}
		} else if (d > -2.0) {
			// The glint two pixels thick where it is brightest.
			a = sunk ? 0.0 : 0.7 * smoothstep(0.5, 0.9, toward) * light_power;
		} else if (d > -3.0) {
			a = sunk ? 0.0 : 0.3 * smoothstep(0.75, 0.95, toward) * light_power;
		}
		// The glint in the light's colour, the soft line round white.
		vec3 rim = kind == 3 ? vec3(1.0, 0.78, 0.35) : mix(vec3(1.0), light_color, clamp(abs(facing) * 1.5 - 0.3, 0.0, 1.0));
		if (kind == 3 && d > -2.0) {
			a = max(a, 0.85);
		}
		c = mix(c, rim, a);
		outc = vec4(c, 1.0);
	}
	COLOR = vec4(outc.rgb, outc.a * COLOR.a);
}
