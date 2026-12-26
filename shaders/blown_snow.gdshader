// The ground blizzard (BlownSnow): trickles of snow running over the ground with the wind. Each is a ribbon laid along
// the ground once, as it is born; how far along it the snow has run is worked out here by the time gone since.
shader_type spatial;
render_mode world_vertex_coords, unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled;

#include "res://shaders/common.gdshaderinc"
#include "res://shaders/noise.gdshaderinc"

// Seconds of the trickles' own clock.
uniform float now = 0.0;
// How lit the open sky is, and its colour.
uniform vec3 light = vec3(1.0);
// How thick the trickles are, 0..1.
uniform float strength = 1.0;
// How far nearer the camera a trickle is taken in depth (world units): over the short tufts it runs through.
uniform float lift = 0.12;

// Two pixels of the ground toward the viewer as a share of a trickle's half width, across the wind.
uniform float near_side = 0.16;

varying vec3 world_pos;
// Where the snow has run to: this point's place in the trickle, 0 its tail .. 1 its head.
varying float along;
varying flat vec4 own;
// How far across the trickle (of its half) its shade lies, toward the camera's side of it.
varying float shade_side;

void vertex() {
	world_pos = VERTEX;
	VERTEX = shear(VERTEX);
	VERTEX.y += lift;
	// COLOR: its own random, its pace, its length, how thick it is.
	own = COLOR;
	shade_side = near_side;
	float run = (now - UV2.x) * COLOR.g * 16.0;
	float size = COLOR.b * 16.0;
	along = (UV.x - run + size) / size;
}

// How thick the snow of a trickle is at `across` it (-1..1), `t` the way it has run.
float snow_at(float far, float across, float t) {
	float edge = 1.0 - across * across;
	if (edge <= 0.0) {
		return 0.0;
	}
	// Threads that part and join: the lines where a long drawn-out noise crosses its middle, thick and thin by the
	// clots that run along them.
	// Their width is told by how steeply the noise crosses, so that none swells into a white blot.
	vec2 wave = noise_slope(vec2((far - t * 0.85) * 0.006 + own.r, across * 0.09 + own.r * 7.3), vec2(0.0, 1.0));
	float line = abs(wave.x - 0.5) / max(abs(wave.y), 0.022);
	float clot = noise_at(vec2((far - t * 1.1) * 0.012 + own.r * 3.1, across * 0.03 + own.r));
	return sqrt(edge) * smoothstep(1.25, 0.2, line) * smoothstep(0.12, 0.55, clot);
}

void fragment() {
	if (along < 0.0 || along > 1.0 || gone_above(world_pos)) {
		discard;
	}
	float t = now * own.g * 16.0;
	// A head that thickens fast, a long tail that thins out; faded where the way begins and ends too.
	float d = smoothstep(0.0, 0.5, along) * smoothstep(1.0, 0.8, along) * smoothstep(0.0, 1.6, UV.x) * smoothstep(0.0, 1.2, UV2.y - UV.x);
	d *= own.a * strength;
	float dither = (bayer4(floor(grid_plane(world_pos) * TEXELS)) - 0.5) * 0.1;
	float v = snow_at(UV.x, UV.y, t) * d + dither;
	if (v > 0.2) {
		// The snow in the air, whiter where it is thick.
		float thick = v > 0.42 ? 1.0 : 0.0;
		ALBEDO = mix(vec3(0.90, 0.94, 1.0), vec3(1.0), thick) * light;
		ALPHA = mix(0.5, 0.85, thick);
	} else {
		// Its soft shade on the ground on the near side: what tells it from a sunlit cover as white as itself.
		float shade = snow_at(UV.x, UV.y + shade_side, t) * d + dither;
		float veil_thick = (1.0 - UV.y * UV.y) * d + dither * 3.0;
		if (shade < 0.17 && veil_thick < 0.45) {
			discard;
		}
		ALBEDO = (shade < 0.17 ? vec3(0.62, 0.76, 0.95) : vec3(0.27, 0.47, 0.74)) * light;
		ALPHA = shade < 0.17 ? 0.2 : (shade > 0.4 ? 0.62 : 0.38);
	}
	COMPAT_ALBEDO
}
