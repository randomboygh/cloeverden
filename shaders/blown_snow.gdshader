// The ground blizzard (BlownSnow): trickles of snow running over the ground with the wind. Each is a ribbon laid along
// the ground once, as it is born; how far along it the snow has run is worked out here by the time gone since.
shader_type spatial;
render_mode world_vertex_coords, unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled;

#include "res://shaders/common.gdshaderinc"
#include "res://shaders/noise.gdshaderinc"

// Seconds of the trickles' own clock.
uniform float now = 0.0;
// How lit the open sky is: the snow in the air is unshaded, as the weather's particles.
uniform float light = 1.0;
// How thick the trickles are, 0..1.
uniform float strength = 1.0;
// Which side of a ribbon the viewer is on, 1 or -1 (UV.y): the shade lies there.
uniform float near_side = 1.0;
// World units a trickle is taken nearer the camera in depth: over the short tufts it runs through.
const float LIFT = 0.12;
// The pace and the length are told in a byte as a share of this (BlownSnow.TOLD).
const float TOLD = 16.0;
// How far across a trickle its shade lies, as a share of half its width.
const float SHADE_OFF = 0.1;

varying vec3 world_pos;
// This point's place in the running snow, 0 its tail .. 1 its head, and the way the snow has run (world units).
varying vec2 run;
// The trickle's own random, and how thick it is.
varying flat vec2 own;

void vertex() {
	// UV: how far along the ribbon and across it (-1..1); UV2: when its snow sets out, its length; COLOR: its random, its
	// pace, the length of its snow, how thick it is.
	world_pos = VERTEX;
	VERTEX = shear(VERTEX);
	// After the shear the height changes only the depth: the same place on the screen.
	VERTEX.y += LIFT;
	own = COLOR.ra;
	run.y = (now - UV2.x) * COLOR.g * TOLD;
	float size = max(COLOR.b * TOLD, 0.1);
	run.x = (UV.x - run.y + size) / size;
}

// How thick the snow of a trickle is `far` along it and `across` it (-1..1), once it has run `way`: threads that part
// and join, the lines where a long drawn-out noise crosses its middle, thick and thin by the clots that run along them.
float snow_at(float far, float across, float way) {
	// A thread's width is told by how steeply the noise crosses, so that none swells into a white blot.
	vec2 wave = noise_slope(vec2((far - way * 0.85) * 0.006 + own.x, across * 0.09 + own.x * 7.3), vec2(0.0, 1.0));
	float line = abs(wave.x - 0.5) / max(abs(wave.y), 0.022);
	float clot = noise_at(vec2((far - way * 1.1) * 0.012 + own.x * 3.1, across * 0.03 + own.x));
	return sqrt(max(1.0 - across * across, 0.0)) * smoothstep(1.25, 0.2, line) * smoothstep(0.12, 0.55, clot);
}

void fragment() {
	if (run.x < 0.0 || run.x > 1.0 || gone_above(world_pos)) {
		discard;
	}
	// A head that thickens fast, a long tail that thins out; faded where the way begins and ends too.
	float thick = smoothstep(0.0, 0.5, run.x) * smoothstep(1.0, 0.8, run.x) * smoothstep(0.0, 1.6, UV.x) * smoothstep(0.0, 1.2, UV2.y - UV.x);
	thick *= own.y * strength;
	float dither = (bayer4(floor(grid_plane(world_pos) * TEXELS)) - 0.5) * 0.1;
	float snow = snow_at(UV.x, UV.y, run.y) * thick + dither;
	if (snow > 0.2) {
		ALBEDO = snow > 0.42 ? vec3(1.0) : vec3(0.90, 0.94, 1.0);
		ALPHA = snow > 0.42 ? 0.6 : 0.34;
	} else {
		// Its soft shade on the ground on the viewer's side: what tells it from a sunlit cover as white as itself. Round
		// it a thin haze of the snow in the air.
		float shade = snow_at(UV.x, UV.y + near_side * SHADE_OFF, run.y) * thick + dither;
		float haze = (1.0 - UV.y * UV.y) * thick + dither * 3.0;
		if (shade < 0.17 && haze < 0.45) {
			discard;
		}
		ALBEDO = shade < 0.17 ? vec3(0.62, 0.76, 0.95) : vec3(0.27, 0.47, 0.74);
		ALPHA = shade < 0.17 ? 0.13 : (shade > 0.4 ? 0.47 : 0.3);
	}
	ALBEDO *= light;
	COMPAT_ALBEDO
}
