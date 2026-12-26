// A meteor over the land (MeteorView), on one quad in the picture's own pixels, soft all through, as all that passes close
// before the eye is. In flight (`blast` 0) the quad lies along its way on the screen: the white-hot head, the burning tail
// behind it and the train of smoke it leaves, which spreads and thins out by its own age. Where it comes down before the eye
// (`blast` 1) the quad lies on the ground: the flash, the ring of dust that runs out over the land and the cloud over the
// crater. Over the hot stone in the crater (`blast` 2) it stands: the smoke that rises from there and leans with the wind.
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
uniform float head = 10.0;
uniform float tail = 230.0;
uniform float power = 1.0;
// How long the smoke lasts (seconds) and its colour, by the moon or the day.
uniform float lasts = 50.0;
uniform vec3 smoke SRGB = vec3(0.40, 0.43, 0.54);
// The rising smoke: how high it reaches (pixels) and how far aside its top leans, for each pixel up.
uniform float high = 250.0;
uniform float lean = 0.2;

// The point on the screen from the quad's own point (pixels: x right, y up), or on the ground from the crater's middle.
varying vec2 px;

// The colours of what glows, the hotter the whiter: ember, flame, white with a breath of green (iron and nickel burn so).
vec3 heat_color(float t) {
	vec3 c = mix(vec3(0.30, 0.05, 0.07), vec3(0.95, 0.34, 0.10), smoothstep(0.05, 0.38, t));
	c = mix(c, vec3(1.0, 0.74, 0.32), smoothstep(0.35, 0.62, t));
	return mix(c, vec3(0.97, 1.0, 0.93), smoothstep(0.6, 0.92, t));
}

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

// A flake of the meteor left glowing in the air: `at` along its way, `across` it (pixels), `behind` the head by so much. One in
// a square of the way at most, a point or two of the picture, dying from yellow to red as it drifts outwards.
float flake(float at, float across, float behind) {
	const float GRID = 11.0;
	float age = behind / speed;
	// The squares widen away from the way with age, so what is shed flies apart.
	float open = 0.55 + 1.5 * age;
	vec2 p = vec2(at, across / open);
	vec2 cell = floor(p / GRID);
	float luck = hash12(cell + 17.0);
	vec2 spot = (vec2(hash12(cell + 3.0), hash12(cell + 71.0)) * 0.7 + 0.15) * GRID;
	vec2 off = abs(p - cell * GRID - spot) * vec2(1.0, open);
	float life = 0.35 + 0.9 * hash12(cell + 131.0);
	float left = 1.0 - age / life;
	float size = luck < 0.12 ? 1.5 : 0.75;
	return step(luck, 0.42 - 0.05 * abs(cell.y)) * step(max(off.x, off.y), size) * step(0.0, behind) * max(left, 0.0);
}

void flight(vec2 p, out vec3 color, out float solid) {
	float at = dot(p, way);
	float across = dot(p, vec2(-way.y, way.x));
	float behind = gone - at;
	// The smoke: as old as the head is gone from there; it bends and spreads, thins out in rags.
	float age = behind / speed;
	color = vec3(0.0);
	solid = 0.0;
	if (age > 0.0 && at < stop) {
		float k = clamp(age / lasts, 0.0, 1.0);
		float wide = mix(5.0, 34.0, pow(k, 0.45));
		float bend = (noise_at(vec2(at * 0.0016, 0.13 + age * 0.0011)) - 0.5) * wide * 1.5;
		float n = puffs(vec2(at * 0.0055 - age * 0.0012, across * 0.0068 + 0.21));
		float rag = smoothstep(0.16, 0.66, n + 0.35 * exp(-age * 0.4));
		float a = exp(-pow(abs(across + bend) / wide, 2.0)) * rag * smoothstep(0.0, 0.25, age) * pow(1.0 - k, 1.2);
		float hot = exp(-age * 1.3);
		solid = a * mix(0.55, 0.8, hot);
		color = mix(smoke, vec3(1.0, 0.45, 0.16), hot) * solid;
	}
	if (gone >= stop || power <= 0.0) {
		return;
	}
	// The head: white-hot, melting into its glow.
	vec2 from = p - way * gone;
	float r = length(from);
	float t = 1.15 * exp(-pow(r / head, 1.6));
	// The tail: a tongue of flame narrowing backwards, torn by the air that runs along it.
	float k = clamp(behind / tail, 0.0, 1.0);
	float torn = noise_at(vec2(behind * 0.0045 - seconds * 0.55, across * 0.018 + 0.3));
	float fine = noise_at(vec2(behind * 0.012 - seconds * 1.4, across * 0.05 + 0.7));
	float wide = head * mix(1.15, 1.7, sqrt(k)) * (0.35 + 1.1 * torn);
	float flame = exp(-pow(abs(across + head * (fine - 0.5) * 1.6 * k) / wide, 1.7)) * pow(1.0 - k, 1.35) * step(0.0, behind);
	t = max(t, flame * (0.78 + 0.45 * fine) * (1.0 - 0.25 * k));
	t = max(t, 0.75 * flake(at, across, behind)) * power;
	// The light it gives the air: green-white round the head, orange along the tail.
	float halo = 0.75 * exp(-r / (head * 1.7)) * (1.0 - smoothstep(head * 4.0, head * 6.4, r));
	float along = 0.2 * exp(-abs(across) / (head * 1.8)) * (1.0 - k) * step(0.0, behind) * (1.0 - smoothstep(head * 4.0, head * 6.4, abs(across)));
	float fire = smoothstep(0.05, 0.42, t);
	color = mix(color, heat_color(t), fire) + (vec3(0.60, 1.0, 0.82) * halo + vec3(1.0, 0.5, 0.2) * along) * power * (1.0 - 0.7 * fire);
	solid = max(solid, fire);
}

void strike(vec2 p, out vec3 color, out float solid) {
	float r = length(p);
	float a = atan(p.y, p.x);
	// The flash: white at once, orange as it dies.
	float flash = exp(-seconds * 3.2);
	vec3 light = heat_color(0.35 + 0.65 * flash) * exp(-r / (30.0 + 150.0 * flash)) * flash * 1.5;
	// The ring of dust running out, thinning as it goes.
	float reach = head * 0.86 * (1.0 - exp(-seconds * 1.9));
	float n = puffs(p * 0.0052 * mix(1.0, 0.7, clamp(seconds / 3.0, 0.0, 1.0)) + vec2(0.0, seconds * 0.01));
	float wide = 14.0 + 46.0 * (1.0 - exp(-seconds * 1.4));
	float ring = exp(-pow((r - reach + (n - 0.5) * 60.0) / wide, 2.0)) * exp(-seconds * 1.05);
	// The cloud that stands over the crater and settles.
	float cloud = exp(-pow(r / (70.0 + 60.0 * (1.0 - exp(-seconds * 1.6))), 2.4)) * exp(-pow(seconds / 2.6, 1.8));
	float dust = clamp((ring * 1.25 + cloud * 1.5) * smoothstep(0.12, 0.62, n + 0.25 * exp(-seconds)), 0.0, 1.0);
	float glow = exp(-r / 90.0) * exp(-seconds * 0.9);
	solid = dust * 0.94;
	color = mix(smoke * vec3(1.05, 0.93, 0.80), vec3(1.0, 0.52, 0.22), clamp(glow * 1.3, 0.0, 0.85)) * solid + light;
	solid = max(solid, clamp(flash * exp(-r / 120.0) * 1.4, 0.0, 1.0));
}

// The smoke over the hot stone: a thin stream that widens as it climbs and is torn into rags at the top, lit red from below.
void plume(vec2 p, out vec3 color, out float solid) {
	float k = p.y / high;
	// It goes up some 20 pixels a second and swings from side to side the more the higher.
	float bend = (noise_at(vec2(p.y * 0.0036 - seconds * 0.04, 0.4)) - 0.5) * 70.0 * sqrt(k) + lean * p.y;
	float wide = mix(7.0, 42.0, pow(k, 0.7));
	float n = puffs(vec2((p.x - bend) * 0.0075 + 0.3, p.y * 0.0052 - seconds * 0.062));
	float rag = smoothstep(0.08 + 0.26 * k, 0.6 + 0.1 * k, n + 0.35 * exp(-k * 6.0));
	float a = exp(-pow(abs(p.x - bend) / wide, 2.4)) * rag * smoothstep(0.0, 0.03, k) * pow(1.0 - k, 0.9);
	float hot = exp(-p.y / 34.0);
	solid = a * 0.9 * power;
	color = mix(smoke, vec3(1.0, 0.42, 0.16), hot * 0.75) * solid;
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
