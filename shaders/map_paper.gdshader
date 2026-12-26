shader_type canvas_item;
// The old paper of the maps (Minimap.draw_paper): laid over the ground wherever no chunk is explored, its edge over the
// explored land ragged, inked and a little burnt, the sheet darker towards the map's frame. Clipped as the ground is
// (map_ground.gdshader: `clip`, `radius`, `turn`, `pivot`).

// Map pixels along a chunk (Minimap.CHUNK_PX).
const float CHUNK = 8.0;

uniform vec4 clip = vec4(0.0, 0.0, 100000.0, 100000.0);
uniform float radius = 0.0;
uniform float turn = 0.0;
uniform vec2 pivot = vec2(0.0);
// The chunks explored, a pixel each (red over a half), from the chunk the map pixel (0, 0) of `origin` belongs to.
uniform sampler2D explored : filter_nearest, repeat_disable;
// The map pixel at the layer's (0, 0), counted from the mask's corner, that corner in map pixels (kept small), and
// the UI pixels per map pixel.
uniform vec2 origin = vec2(0.0);
uniform vec2 corner = vec2(0.0);
uniform float zoom = 1.0;
uniform vec3 paper : source_color = vec3(0.78, 0.68, 0.49);
uniform vec3 stain : source_color = vec3(0.60, 0.46, 0.28);
uniform vec3 ink : source_color = vec3(0.25, 0.16, 0.09);
// How much of the paper shows through the explored land.
uniform float wash = 0.0;
// How far into the explored land the ragged edge bites, in map pixels.
uniform float bite = 6.0;

varying vec2 local;
varying float shown;

void vertex() {
	local = VERTEX;
	shown = COLOR.a;
}

bool outside(vec2 d, float r) {
	vec2 q = r - d - 0.5;
	return d.x < r && d.y < r && dot(q, q) > r * r;
}

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1030));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// `v` in six steps, their borders frayed by `dither` (-0.5 to 0.5), as pixel art is shaded.
float steps(float v, float dither) {
	return clamp(floor(v * 6.0 + 0.5 + dither * 0.8) / 6.0, 0.0, 1.0);
}

bool seen(ivec2 c) {
	ivec2 s = textureSize(explored, 0);
	return c.x >= 0 && c.y >= 0 && c.x < s.x && c.y < s.y && texelFetch(explored, c, 0).r > 0.5;
}

void fragment() {
	vec2 upright = local;
	if (turn != 0.0) {
		vec2 d = local - pivot;
		upright = pivot + vec2(d.x * cos(turn) - d.y * sin(turn), d.x * sin(turn) + d.y * cos(turn));
	}
	vec2 at = floor(upright) - clip.xy;
	vec2 edge = min(at, clip.zw - 1.0 - at);
	if (at.x < 0.0 || at.y < 0.0 || edge.x < 0.0 || edge.y < 0.0 || outside(edge, radius)) {
		discard;
	}
	// The map pixel here, and the same counted over the whole world, for the patterns.
	vec2 px = floor(origin + (floor(local) + 0.5) / zoom) + 0.5;
	vec2 world = px + corner;
	ivec2 mine = ivec2(floor(px / CHUNK));
	// How far the nearest chunk of the other kind (explored or not) is, its corners rounded (a smooth least).
	bool land = seen(mine);
	float sum = 0.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			ivec2 c = mine + ivec2(i, j);
			if (seen(c) != land) {
				vec2 low = vec2(c) * CHUNK;
				vec2 q = max(max(low - px, px - low - CHUNK), 0.0);
				sum += exp(-0.7 * length(q));
			}
		}
	}
	float far = sum > 0.0 ? max(-log(sum) / 0.7, 0.0) : 12.0;
	float rag = noise(world * 0.07) * 0.5 + noise(world * 0.19 + 23.0) * 0.32 + noise(world * 0.6 + 40.0) * 0.18;
	rag = smoothstep(0.2, 0.8, rag);
	float e = land ? far - 1.5 - bite * rag : -far - 1.0;
	// The sheet: large stains, a fine grain and fibres, each a UI pixel.
	vec2 fine = floor((origin + corner) * zoom + local);
	vec2 wide = world * min(zoom, 1.0);
	float blot = noise(wide * 0.035) * 0.6 + noise(wide * 0.11 + 17.0) * 0.4;
	float grain = hash(fine) * 0.5 + noise(fine * vec2(0.08, 0.7)) * 0.25 + noise(fine * vec2(0.7, 0.08) + 9.0) * 0.25;
	float dither = hash(fine + 5.0) - 0.5;
	vec3 sheet = mix(paper, stain, steps(smoothstep(0.42, 0.85, blot), dither) * 0.55);
	sheet *= 0.93 + 0.14 * grain;
	// Darker and stained round the frame.
	float rim = min(edge.x, edge.y) + noise(at * 0.12) * 10.0 - 5.0;
	float worn = steps(1.0 - smoothstep(0.0, min(16.0, clip.z * 0.12), rim), dither);
	sheet = mix(sheet, stain * 0.75, worn * 0.6);
	if (e < 0.0) {
		// Unexplored: the sheet, shaded by the edge it is drawn up to.
		float near = land ? 1.0 : steps(1.0 - smoothstep(0.0, 9.0, far), dither);
		COLOR = vec4(mix(sheet, stain, near * 0.55), 1.0);
	} else if (e < 1.4) {
		COLOR = vec4(ink, 0.85);
	} else {
		float burn = floor((1.0 - smoothstep(1.4, 5.4, e)) * 3.0 + 0.5) / 3.0 * 0.5;
		float w = max(wash, worn * 0.25);
		float a = 1.0 - (1.0 - burn) * (1.0 - w);
		COLOR = vec4(mix(sheet, stain * 0.8, a > 0.0 ? burn / a : 0.0), a);
	}
	COLOR.a *= shown;
}
