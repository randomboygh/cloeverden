// A meteor over the land (MeteorView), on one quad, all in whole pixels of the picture and a few flat tones, as the game's
// fires are drawn; what thins out goes speck by speck. In flight (`blast` 0) the quad lies along its way on the screen: the
// burning stone (a picture that turns), the tongues of flame behind it, its sparks and the train of smoke it leaves, which
// spreads and thins out by its own age. Where it comes down before the eye (`blast` 1) the quad lies on the ground: the
// burst, the ring of dust that runs out over the land and the cloud over the crater. Over the hot stone in the crater
// (`blast` 2) it stands: the smoke that rises from there and leans with the wind.
shader_type spatial;
render_mode world_vertex_coords, unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled;

#include "res://shaders/common.gdshaderinc"
#include "res://shaders/noise.gdshaderinc"

uniform float blast = 0.0;
// Seconds since it was first seen, or since it struck.
uniform float seconds = 0.0;
// Which way it flies on the screen (x right, y up), a unit long.
uniform vec2 way = vec2(1.0, 0.0);
// Pixels along that way from the quad's own point: where the quad begins and ends, how far the head has come, and where it
// goes out (it strikes there).
uniform vec2 span = vec2(-700.0, 700.0);
uniform float gone = 0.0;
uniform float stop = 1e6;
// Pixels it flies a second, how thick its head is and how long its tail (pixels), and how brightly it burns, 0..1.
uniform float speed = 200.0;
uniform float head = 13.0;
uniform float tail = 135.0;
uniform float power = 1.0;
// How long the smoke lasts (seconds) and its colour, by the moon or the day.
uniform float lasts = 50.0;
uniform vec3 smoke SRGB = vec3(0.40, 0.43, 0.54);
// The burning stone as it turns (tools/art/meteor/meteor.py): TURNS pictures STONE points a side, in r which tone of CRUST a point
// has (times 32, 0 out of the stone), in g how far out of the stone it lies (points, times 20).
uniform sampler2D stone : filter_nearest, repeat_disable;
// The rising smoke: how high it reaches (pixels) and how far aside its top leans, for each pixel up.
uniform float high = 250.0;
uniform float lean = 0.2;

const int STONE = 44;
const int TURNS = 12;
// The stone: its rim, three faces from the dark one to the light, the crust beside a crack, the crack and its middle (0..6).
vec3 crust(int i) {
	const vec3 CRUST[7] = { vec3(0.137, 0.094, 0.133), vec3(0.231, 0.165, 0.188), vec3(0.353, 0.251, 0.267), vec3(0.494, 0.361, 0.337),
		vec3(0.549, 0.188, 0.094), vec3(0.941, 0.439, 0.118), vec3(1.0, 0.847, 0.376) };
	return CRUST[i];
}

// The first four of those where the fire before the stone heats them; smoke and dust lit from below take them too.
vec3 heated(int i) {
	const vec3 HEATED[4] = { vec3(0.353, 0.125, 0.110), vec3(0.478, 0.173, 0.110), vec3(0.659, 0.267, 0.118), vec3(0.816, 0.392, 0.157) };
	return HEATED[i];
}

// The flame from its heart to its rags (0..5).
vec3 flame(int i) {
	const vec3 FLAME[6] = { vec3(1.0, 0.984, 0.886), vec3(1.0, 0.886, 0.478), vec3(1.0, 0.690, 0.235), vec3(0.957, 0.439, 0.122),
		vec3(0.753, 0.227, 0.110), vec3(0.431, 0.125, 0.141) };
	return FLAME[i];
}

// The point on the screen from the quad's own point (pixels: x right, y up), or on the ground from the crater's middle.
varying vec2 px;

// Puffs of two sizes, 0..1.
float puffs(vec2 at) {
	return noise_at(at) * 0.62 + noise_at(at * 2.7 + 0.37) * 0.38;
}

void vertex() {
	vec2 right = vec2(-view_up.y, view_up.x);
	vec3 foot = MODEL_MATRIX[3].xyz;
	if (blast > 1.5) {
		// It stands over the stone, with the depth of that.
		px = vec2((UV.x - 0.5) * 230.0 + lean * high * (1.0 - UV.y), (1.0 - UV.y) * high);
		VERTEX = shear(stand_tall(foot + vec3(right.x * px.x, px.y, right.y * px.x) / TEXELS, foot));
	} else {
		if (blast > 0.5) {
			// On the ground, `head` pixels round the crater.
			px = (UV - 0.5) * 2.0 * head;
		} else {
			float side = max(head * 6.5, 60.0);
			px = way * mix(span.x, span.y, UV.x) + vec2(-way.y, way.x) * mix(-side, side, UV.y);
		}
		VERTEX = shear(foot);
		VERTEX.xz += (right * px.x + view_up * px.y) / TEXELS;
		// Before all the land: the view is a straight look down on the sheared world.
		VERTEX.y = CAMERA_POSITION_WORLD.y - 1.5;
	}
}

// The noise a square of this scale a unit, 0..1.
float rough(vec2 at) {
	return noise_at(at * 0.085);
}

// The colour of flame as hot as `t`, one of six flat ones, as all the game's fire is drawn; below the last it is none.
vec4 flame_color(float t) {
	// How hot each of the colours begins.
	const float FROM[6] = { 0.80, 0.62, 0.46, 0.31, 0.19, 0.10 };
	for (int i = 0; i < 6; i++) {
		if (t > FROM[i]) {
			return vec4(flame(i), 1.0);
		}
	}
	return vec4(0.0);
}

// How hot the flame is `behind` the stone's middle and `across` from it (pixels): tongues that begin beside the stone, each
// as long as its own beat has it now, swinging as the air tears at them and ending in points, and the rags torn off them.
float tongues(float behind, float across) {
	// Each tongue's own luck: its length, its beat, its swing.
	const float LUCK[7] = { 0.13, 0.71, 0.38, 0.94, 0.52, 0.27, 0.83 };
	float t = 0.0;
	float beat = floor(seconds * 15.0);
	for (int i = 0; i < 7; i++) {
		float lane = float(i) - 3.0;
		float from = -head * (0.55 - 0.16 * abs(lane));
		float longest = tail * (1.0 - 0.17 * abs(lane)) * (0.81 + 0.19 * sin(beat * (1.1 + 1.3 * LUCK[i]) + LUCK[i] * 40.0));
		float k = (behind - from) / (longest - from);
		if (k <= 0.0 || k >= 1.0) {
			continue;
		}
		float swing = sin(behind * 0.075 - seconds * 24.0 + LUCK[i] * 6.3) * 4.2 + sin(behind * 0.17 - seconds * 39.0 + LUCK[i] * 9.0) * 1.6;
		float wide = head * 0.44 * pow(1.0 - k, 0.55) * sqrt(min((behind - from) / 13.0, 1.0));
		float d = abs(across - lane * head * 0.4 * (1.0 - 0.42 * k) - swing * k) / max(wide, 0.01);
		if (d < 1.0) {
			float torn = rough(vec2(behind * 0.06 - seconds * 13.0, across * 0.16 + float(i))) * 0.5 + 0.62;
			t = max(t, (1.0 - 0.55 * d * d) * (1.02 - 0.92 * k) * torn * 1.05);
		}
	}
	float far = behind / tail;
	if (far > 0.28 && far < 1.75) {
		float streak = rough(vec2(behind * 0.085 - seconds * 17.0 + 5.0, across * 0.21 + 11.0)) * 0.75
			+ rough(vec2(behind * 0.2 - seconds * 30.0, across * 0.3 + 21.0)) * 0.25;
		float aside = across / (head * (1.25 - 0.3 * min(far, 1.0)));
		if (streak > 0.6 + 0.17 * max(far - 0.3, 0.0) + 0.22 * aside * aside) {
			t = max(t, 0.49 - 0.26 * (far - 0.3));
		}
	}
	return t;
}

// A spark of it: `at` along its way, `across` it (pixels), `behind` the stone by so much. One in a square of the way at most, a
// point or two of the picture, dying from yellow to red as it drifts outwards; how much of its life is left, 0 for none here.
float spark(float at, float across, float behind) {
	const float GRID = 13.0;
	float age = behind / speed;
	// The squares widen away from the way with age, so what is shed flies apart.
	float open = 0.5 + age;
	vec2 cell = floor(vec2(at, across / open) / GRID);
	vec2 spot = (vec2(hash12(cell + 3.0), hash12(cell + 71.0)) * 0.7 + 0.15 + cell) * GRID * vec2(1.0, open);
	float luck = hash12(cell + 17.0);
	vec2 off = abs(vec2(at, across) - spot);
	float left = 1.0 - age / (0.35 + 0.8 * hash12(cell + 131.0));
	return behind > head && max(off.x, off.y) <= (luck < 0.1 ? 1.0 : 0.5) && luck < 0.72 - 0.16 * abs(cell.y + 0.5) ? max(left, 0.0) : 0.0;
}

// The burning stone itself, `q` pixels from its middle: a picture of it as it turns, its cracks aglow, its face to the wind
// white-hot. The colour, and how far out of the stone the point lies (pixels, 0 on it).
vec4 burning_stone(vec2 q) {
	ivec2 at = ivec2(floor(vec2(q.x, -q.y))) + STONE / 2;
	if (min(at.x, at.y) < 0 || max(at.x, at.y) >= STONE) {
		return vec4(0.0, 0.0, 0.0, 99.0);
	}
	vec4 of = texelFetch(stone, at + ivec2(int(seconds * 11.0) % TURNS * STONE, 0), 0);
	int tone = int(of.r * 255.0 / 32.0 + 0.5);
	if (tone == 0) {
		return vec4(0.0, 0.0, 0.0, of.g * 255.0 / 20.0);
	}
	float front = dot(q, way) / head;
	vec3 c = crust(tone - 1);
	if (front > 0.62) {
		c = flame(tone >= 4 ? 0 : 1);
	} else if (front > 0.34) {
		c = flame(tone >= 5 ? 1 : (tone >= 3 ? 2 : 3));
	} else if (front > 0.08 && tone <= 4) {
		c = heated(tone - 1);
	}
	return vec4(c, 0.0);
}

// Whether smoke or dust so thick (0..1) has a speck in the pixel `p`: thinning out it goes speck by speck, as the smoke of the
// game's fires and the dust of its trees are drawn, never as a veil.
bool speck(float thick, vec2 p) {
	return thick > hash12(p) * 0.55 + bayer4(p) * 0.45;
}

// One of three flat tones of smoke of colour `c`, in clots: `at` where they are, a clot some fifteen pixels wide.
vec3 clotted(vec3 c, vec2 at) {
	float n = rough(at * 0.11 + 31.0) * 0.65 + rough(at * 0.27 + 4.0) * 0.35;
	return c * (n > 0.56 ? 1.0 : (n > 0.42 ? 0.84 : 0.68));
}

void flight(vec2 p, out vec3 color, out float solid) {
	float at = dot(p, way);
	float across = dot(p, vec2(-way.y, way.x));
	float behind = gone - at;
	color = vec3(0.0);
	solid = 0.0;
	// The smoke: as old as the stone is gone from there. It bends and spreads and thins out speck by speck, as the smoke of
	// the game's fires is drawn.
	float age = behind / speed;
	if (behind > 0.0 && at < stop) {
		float wide = 7.0 + 20.0 * sqrt(min(age / 3.0, 9.0));
		float bend = (rough(vec2(at * 0.012, 2.0)) - 0.5) * wide * 0.9;
		float n = rough(vec2(at * 0.035 + 9.0, across * 0.05 + 3.0)) * 0.6 + rough(vec2(at * 0.09, across * 0.11 + 7.0)) * 0.4;
		float thick = exp(-pow(abs(across + bend) / wide, 2.4)) * clamp((n - 0.02 - 0.22 * min(age / 0.9, 1.0)) * 2.4, 0.0, 1.0)
			* clamp((behind - 30.0) / 60.0, 0.0, 1.0) * exp(-age * 7.0 / lasts);
		if (speck(thick, p)) {
			vec3 c = clotted(smoke, vec2(at, across));
			color = age < 0.45 ? heated(1) : (age < 0.75 ? mix(c, heated(1), 0.45) : c);
			solid = 1.0;
		}
	}
	if (gone >= stop || power <= 0.0) {
		return;
	}
	// The fire: it hugs the stone, thin before it, licks back over its sides and streams behind.
	vec2 q = p - floor(way * gone);
	vec4 body = burning_stone(q);
	float t = 0.0;
	if (body.a < 12.0) {
		float front = dot(q, way) / max(length(q), 0.01);
		float beat = floor(seconds * 15.0);
		float thick = 3.4 + 4.6 * clamp(0.55 - front, 0.0, 1.4) + 4.4 * (rough(q * 0.16 + beat * vec2(1.7, 0.9)) - 0.5);
		t = 1.02 - 0.95 * body.a / max(thick, 1.2);
	}
	if (abs(across) < head * 2.6 && behind > -head) {
		t = max(t, tongues(behind, across));
	}
	vec4 fire = flame_color(t);
	float left = spark(at, across, behind);
	if (left > 0.0) {
		fire = vec4(flame(left > 0.66 ? 1 : (left > 0.33 ? 2 : 4)), 1.0);
	}
	if (body.a == 0.0) {
		fire = vec4(body.rgb, 1.0);
	}
	if (fire.a > 0.0) {
		color = fire.rgb;
		solid = 1.0;
	}
}

void strike(vec2 p, out vec3 color, out float solid) {
	float r = length(p);
	color = vec3(0.0);
	solid = 0.0;
	// The ring of dust running out over the land, thinning as it goes, and the cloud that stands over the crater and settles.
	float reach = head * 0.86 * (1.0 - exp(-seconds * 1.9));
	float n = puffs(p * 0.0052 * mix(1.0, 0.7, clamp(seconds / 3.0, 0.0, 1.0)) + vec2(0.0, seconds * 0.01));
	float wide = 14.0 + 46.0 * (1.0 - exp(-seconds * 1.4));
	float ring = exp(-pow((r - reach + (n - 0.5) * 60.0) / wide, 2.0)) * exp(-seconds * 1.05);
	float cloud = exp(-pow(r / (70.0 + 60.0 * (1.0 - exp(-seconds * 1.6))), 2.4)) * exp(-pow(seconds / 2.6, 1.8));
	float dust = (ring * 1.25 + cloud * 1.5) * smoothstep(0.12, 0.62, n + 0.25 * exp(-seconds));
	if (speck(dust, p)) {
		float glow = exp(-r / 90.0) * exp(-seconds * 0.9) * 1.6 + (rough(p * 0.07 + 17.0) - 0.5) * 0.36 + (bayer4(p) - 0.5) * 0.1;
		// The clots of it swell as it runs out.
		vec3 c = clotted(smoke * vec3(1.05, 0.93, 0.80), p * mix(1.3, 0.6, 1.0 - exp(-seconds * 1.4)));
		color = glow > 0.62 ? heated(3) : (glow > 0.42 ? heated(2) : (glow > 0.27 ? mix(c, heated(2), 0.5) : c));
		solid = 1.0;
	}
	// The fire of it: a ball that bursts out white and is torn to red rags.
	float torn = rough(p * 0.045 + vec2(0.0, seconds * 0.9)) * 0.6 + rough(p * 0.12 - vec2(0.0, seconds * 1.7)) * 0.4;
	// Tongues of it dart out as it bursts.
	vec2 round_it = p / max(r, 1.0);
	float darts = rough(round_it * 5.0 + 40.0) + rough(round_it * 13.0 + 7.0) * 0.6 - 0.8;
	float heat = 1.55 * exp(-seconds * 1.9) - r / (55.0 + 75.0 * (1.0 - exp(-seconds * 6.0))) + (torn - 0.5) * (0.35 + 0.8 * min(seconds, 1.0))
		+ darts * 0.7 * exp(-seconds * 2.5) * smoothstep(8.0, 60.0, r);
	vec4 fire = flame_color(seconds < 1.6 ? heat : 0.0);
	if (fire.a > 0.0) {
		color = fire.rgb;
		solid = 1.0;
	}
}

// The smoke over the hot stone: a thin stream that widens as it climbs and falls apart into specks, lit red from below.
void plume(vec2 p, out vec3 color, out float solid) {
	float k = p.y / high;
	// It goes up some 20 pixels a second, its specks with it, and swings from side to side the more the higher.
	float up = floor(seconds * 20.0);
	float bend = (noise_at(vec2(p.y * 0.0036 - seconds * 0.04, 0.4)) - 0.5) * 70.0 * sqrt(k) + lean * p.y;
	float wide = mix(6.0, 38.0, pow(k, 0.7));
	float n = puffs(vec2((p.x - bend) * 0.0075 + 0.3, p.y * 0.0052 - seconds * 0.062));
	float rag = smoothstep(0.10 + 0.3 * k, 0.7 + 0.2 * k, n + 0.3 * exp(-k * 6.0));
	float thick = exp(-pow(abs(p.x - bend) / wide, 2.4)) * rag * smoothstep(0.0, 0.05, k) * pow(1.0 - k, 1.3) * power * 0.68;
	color = vec3(0.0);
	solid = 0.0;
	if (speck(thick, vec2(p.x, p.y - up))) {
		vec3 c = clotted(smoke, vec2(p.x - bend, p.y - up));
		float red = p.y + (rough(vec2(p.x, p.y - up) * 0.3) - 0.5) * 34.0;
		color = red < 9.0 ? heated(2) : (red < 24.0 ? mix(c, heated(1), 0.6) : c);
		solid = 1.0;
	}
}

void fragment() {
	vec2 p = floor(px) + 0.5;
	vec3 color;
	float solid;
	if (blast > 1.5) {
		plume(p, color, solid);
	} else if (blast > 0.5) {
		strike(p, color, solid);
	} else {
		flight(p, color, solid);
	}
	ALBEDO = color;
	ALPHA = solid;
	COMPAT_ALBEDO
}
