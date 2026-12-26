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

// PROTOTYPE decor, 0 or 1 each.
uniform float clouds = 0.0;
uniform float rhumbs = 0.0;
uniform float folds = 0.0;
uniform float hatch = 0.0;
uniform float night = 0.0;
uniform float frost = 0.0;
// What lies where nothing is explored: 0 paper, 1 fog, 2 wood, 3 leather, 4 slate and chalk, 5 cross-stitch, 6 stars,
// 7 a slice of the earth on a dark table.
uniform int stuff = 0;
// The edge on the stars: 0 the first look (with constellations), 1 clean, 2 glow, 3 crumbling, 4 haze, 5 an island, 6 a gold line,
// 7 an island with stones adrift.
uniform int brink = 0;
const float NODE = 230.0;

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

// Puffs of cloud: how high the round tops over `p` stand, 0 to 1.
float puffs(vec2 p) {
	vec2 i = floor(p);
	float best = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 c = i + vec2(float(x), float(y));
			vec2 at = c + 0.2 + 0.6 * vec2(hash(c), hash(c + 71.0));
			best = max(best, 1.0 - length(p - at) / (0.65 + 0.5 * hash(c + 13.0)));
		}
	}
	return best;
}

// How far into the explored land map pixel `px` is past its ragged edge (under 0: not explored); `far` how far the
// other kind is.
float inside(vec2 px, float jag, out float far) {
	ivec2 mine = ivec2(floor(px / CHUNK));
	bool land = seen(mine);
	float sum = 0.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			ivec2 c = mine + ivec2(i, j);
			if (seen(c) != land) {
				vec2 low = vec2(c) * CHUNK;
				sum += exp(-0.7 * length(max(max(low - px, px - low - CHUNK), 0.0)));
			}
		}
	}
	far = sum > 0.0 ? max(-log(sum) / 0.7, 0.0) : 12.0;
	vec2 world = px + corner;
	float rag = smoothstep(0.2, 0.8, noise(world * 0.07) * 0.5 + noise(world * 0.19 + 23.0) * 0.32 + noise(world * 0.6 + 40.0) * 0.18);
	float e = far - 1.5 - jag * rag;
	return !land ? -far - 1.0 : e < 0.0 ? max(e, -0.9) : e;
}

vec2 star_at(vec2 c) {
	return (c + 0.15 + 0.7 * vec2(hash(c + 3.0), hash(c + 57.0))) * 34.0;
}

// As `inside`, one smooth distance through the ragged edge, under 0 outside.
float past_edge(vec2 px, float jag) {
	float far;
	inside(px, jag, far);
	vec2 world = px + corner;
	float rag = smoothstep(0.2, 0.8, noise(world * 0.07) * 0.5 + noise(world * 0.19 + 23.0) * 0.32 + noise(world * 0.6 + 40.0) * 0.18);
	return (seen(ivec2(floor(px / CHUNK))) ? far : -far) - 1.5 - jag * rag;
}

vec3 night_sky(vec2 fine, float dither) {
	float n = noise(fine * 0.012) * 0.6 + noise(fine * 0.035 + 7.0) * 0.4;
	vec3 c = mix(vec3(0.045, 0.06, 0.13), vec3(0.15, 0.15, 0.31), steps(smoothstep(0.35, 0.8, n), dither));
	float dust = noise(fine * 0.03 + 90.0);
	if (hash(fine + 0.5) > 0.9975 - 0.006 * dust * dust) {
		c = mix(c, vec3(0.8, 0.85, 1.0), 0.25 + 0.55 * hash(fine + 9.0));
	}
	vec2 g = floor(fine / 34.0);
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 k = g + vec2(float(i), float(j));
			float big = hash(k + 5.0);
			vec2 d = abs(fine - floor(star_at(k)) - 0.5);
			if (big > 0.45 && d.x + d.y < 0.6) {
				c = mix(vec3(0.97, 0.94, 0.8), vec3(0.75, 0.86, 1.0), step(0.5, hash(k + 2.0)));
			} else if (big > 0.8 && min(d.x, d.y) < 0.6 && d.x + d.y < 2.3) {
				c = mix(c, vec3(0.9, 0.92, 0.95), 0.6);
			}
		}
	}
	return c;
}

vec4 on_stars(vec2 px, vec2 world, vec2 fine, float dither) {
	vec3 c = night_sky(fine, dither);
	float e = past_edge(px, bite);
	if (brink == 1) {
		return e < 0.0 ? vec4(c, 1.0) : vec4(0.03, 0.04, 0.09, e < 1.2 ? 0.55 : 0.0);
	}
	if (brink == 2) {
		if (e < 0.0) {
			return vec4(mix(c, vec3(0.45, 0.70, 0.98), pow(clamp(1.0 + e / 8.5, 0.0, 1.0), 2.0) * 0.75), 1.0);
		}
		return vec4(0.62, 0.84, 1.0, (1.0 - smoothstep(0.0, 4.5, e)) * 0.5);
	}
	if (brink == 3) {
		// Crumbles into specks that turn to stars.
		float speck = hash(world + 2.0);
		float whole = smoothstep(-6.0, 7.0, past_edge(px, 3.0));
		if (whole > speck * 0.98 + 0.01 && seen(ivec2(floor(px / CHUNK)))) {
			return vec4(0.05, 0.06, 0.14, (1.0 - whole) * 0.45);
		}
		return vec4(mix(c, vec3(0.62, 0.74, 0.95), hash(world + 6.0) > 0.86 ? whole * 0.8 + 0.12 * step(0.02, whole) : 0.0), 1.0);
	}
	if (brink == 4) {
		// A haze of far clouds of stars drifts over the edge.
		vec2 q = fine * 0.022 + 0.5 * vec2(noise(fine * 0.03), noise(fine * 0.03 + 11.0));
		float n = noise(q) * 0.5 + noise(q * 2.4 + 3.0) * 0.32 + noise(q * 6.0) * 0.18;
		float s = past_edge(px, 4.0) + (n - 0.5) * 7.0;
		vec3 haze = mix(vec3(0.20, 0.17, 0.42), mix(vec3(0.58, 0.40, 0.72), vec3(0.35, 0.60, 0.85), noise(fine * 0.01 + 4.0)), smoothstep(0.25, 0.75, n));
		vec3 veil = mix(c, haze, steps(clamp(1.0 + (s + 2.0) / 7.5, 0.0, 1.0), dither) * 0.88);
		return vec4(veil, s < 0.0 || !seen(ivec2(floor(px / CHUNK))) ? 1.0 : steps(1.0 - smoothstep(0.0, 6.5, s), dither));
	}
	if (brink == 6) {
		if (e < 0.0) {
			return vec4(mix(c, vec3(0.9, 0.7, 0.35), e > -4.0 ? (1.0 + e / 4.0) * 0.22 : 0.0), 1.0);
		}
		return e < 1.3 ? vec4(0.95, 0.78, 0.42, 1.0) : vec4(0.04, 0.05, 0.12, e < 2.6 ? 0.45 : 0.0);
	}
	// An island adrift: its side under the southern edges, hanging down in points.
	if (e >= 0.0) {
		return vec4(1.0, 0.98, 0.85, past_edge(px + vec2(0.0, -1.5), bite) < 0.0 ? 0.3 : 0.0);
	}
	float hang = 9.0 + 9.0 * noise(vec2(world.x * 0.09, 3.0)) + 5.0 * noise(vec2(world.x * 0.35, 8.0)) + 1.5 * hash(vec2(world.x, 8.0));
	for (int k = 1; k <= 24; k++) {
		float d = float(k);
		if (d > hang) {
			break;
		}
		if (past_edge(px - vec2(0.0, d), bite) >= 0.0) {
			float t = d + 2.0 * noise(vec2(world.x * 0.2, 1.0)) + 0.8 * noise(world * 0.7);
			vec3 side = t < 2.2 ? vec3(0.27, 0.36, 0.17) : t < 6.5 ? vec3(0.42, 0.29, 0.19) : vec3(0.36, 0.35, 0.40);
			side *= 0.82 + 0.3 * hash(floor(world * vec2(0.5, 1.0)));
			return vec4(mix(side, vec3(0.10, 0.11, 0.24), 0.75 * d / hang), 1.0);
		}
	}
	if (brink == 7) {
		// Stones adrift near the edge, lit from the north-west.
		vec2 g = floor(world / 7.0);
		for (int j = -1; j <= 1; j++) {
			for (int i = -1; i <= 1; i++) {
				vec2 k = g + vec2(float(i), float(j));
				vec2 a = (k + 0.2 + 0.6 * vec2(hash(k + 1.0), hash(k + 31.0))) * 7.0;
				float near = clamp(1.0 + past_edge(a - corner, bite) / 15.0, 0.0, 1.0);
				if (!seen(ivec2(floor((a - corner) / CHUNK))) && hash(k + 12.0) < near * 1.3) {
					vec2 d = world - a;
					float r = 0.9 + 2.4 * hash(k + 44.0) * near;
					if (length(d * vec2(1.0, 1.25)) < r) {
						vec3 stone = hash(k + 3.0) > 0.5 ? vec3(0.40, 0.39, 0.45) : vec3(0.40, 0.29, 0.21);
						return vec4(stone * (d.x + d.y < 0.0 ? 1.15 : 0.68), 1.0);
					}
				}
			}
		}
	}
	return vec4(c, 1.0);
}

vec3 frosted(vec3 c, vec2 at, vec2 edge, float dither) {
	float ice = steps(1.0 - smoothstep(0.0, 60.0, min(edge.x, edge.y) + noise(at * 0.06) * 46.0 - 16.0), dither);
	vec2 q = vec2(at.x + at.y, at.x - at.y);
	float needles = min(step(0.72, noise(q * vec2(0.09, 0.5))) + step(0.72, noise(q * vec2(0.5, 0.09) + 7.0)), 1.0);
	c = mix(c, vec3(0.72, 0.80, 0.88), 0.22);
	return mix(c, vec3(0.93, 0.97, 1.0), ice * 0.55 + needles * ice * ice * 0.3);
}

float to_line(vec2 p, vec2 a, vec2 b) {
	vec2 d = b - a;
	return length(p - a - d * clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0));
}

// The material `stuff` at a pixel: `fine` the UI pixel in the world, `world` the map pixel, `local_px` with its part.
vec4 material_at(vec2 px, vec2 world, vec2 fine, vec2 part, float dither) {
	float far;
	float e = inside(px, stuff == 5 ? 2.0 : bite, far);
	bool out_ = e < 0.0;
	// Whether the land lies to the north-west, to the south-east: the lit and shaded side of an edge cut in.
	float f2;
	bool nw = inside(px - 1.0, stuff == 5 ? 2.0 : bite, f2) >= 0.0;
	bool se = inside(px + 1.0, stuff == 5 ? 2.0 : bite, f2) >= 0.0;
	if (stuff == 1) {
		vec2 q = fine * vec2(0.013, 0.024);
		q += 0.35 * vec2(noise(q * 1.7), noise(q * 1.7 + 19.0));
		float n = noise(q) * 0.45 + noise(q * 2.3 + 5.0) * 0.3 + noise(q * 5.1) * 0.17 + noise(q * 11.0) * 0.08;
		vec3 c = mix(vec3(0.20, 0.25, 0.30), vec3(0.56, 0.62, 0.65), steps(smoothstep(0.22, 0.78, n), dither));
		float lies = e < 0.0 ? 1.0 : 1.0 - smoothstep(0.0, 9.0, e + (n - 0.5) * 9.0);
		return vec4(c, steps(lies, dither) * (e < 0.0 ? 1.0 : 0.9));
	}
	if (stuff == 2) {
		float plank = floor(fine.x / 38.0);
		vec2 g = vec2(mod(fine.x, 38.0), fine.y + hash(vec2(plank, 4.0)) * 300.0);
		float bend = noise(vec2(g.x * 0.05 + plank * 9.0, g.y * 0.012)) * 9.0;
		float ring = fract((g.x + bend * 3.0) * 0.16 + noise(vec2(plank, g.y * 0.02)) * 2.0);
		float n = noise(vec2(fine.x * 0.8, fine.y * 0.05));
		vec3 c = mix(vec3(0.36, 0.23, 0.14), vec3(0.50, 0.33, 0.20), steps(ring * 0.6 + n * 0.4, dither));
		c *= 0.88 + 0.2 * hash(vec2(plank, 9.0));
		float joint = step(mod(g.y, 210.0), 1.0);
		if (g.x < 1.0 || joint > 0.0) {
			c *= 0.5;
		} else if (g.x < 2.0) {
			c *= 1.2;
		}
		if (out_) {
			return vec4(nw ? min(c * 1.5, vec3(1.0)) : se ? c * 0.8 : c, 1.0);
		}
		if (e < 3.2) {
			float deep = inside(px - 2.0, bite, f2) < 0.0 ? 0.62 : 0.0;
			return vec4(vec3(0.10, 0.06, 0.04), deep);
		}
		return vec4(0.0);
	}
	if (stuff == 3) {
		float n = noise(fine * 0.03) * 0.5 + noise(fine * 0.1) * 0.3 + noise(fine * 0.45) * 0.2;
		vec3 c = mix(vec3(0.33, 0.19, 0.12), vec3(0.55, 0.35, 0.21), steps(smoothstep(0.2, 0.8, n), dither));
		vec2 pore = floor(fine / 3.0);
		c *= hash(pore) > 0.82 && hash(fine) > 0.5 ? 0.82 : 1.0;
		if (out_) {
			if (nw || se) {
				return vec4(c * (nw ? 0.55 : 1.35), 1.0);
			}
			if (e < -3.0 && e > -4.4 && far < 4.0 && mod(world.x + 2.0 * world.y, 6.0) < 3.6) {
				return vec4(0.86, 0.74, 0.52, 1.0);
			}
			return vec4(c, 1.0);
		}
		return vec4(vec3(0.10, 0.05, 0.03), e < 1.4 ? 0.6 : e < 2.6 ? 0.25 : 0.0);
	}
	if (stuff == 4) {
		float n = noise(fine * vec2(0.02, 0.05)) * 0.6 + noise(fine * vec2(0.09, 0.3)) * 0.4;
		vec3 c = mix(vec3(0.15, 0.18, 0.20), vec3(0.25, 0.29, 0.31), steps(n, dither));
		float dust = smoothstep(0.5, 0.95, noise(fine * vec2(0.012, 0.03) + 60.0)) * 0.22;
		c = mix(c, vec3(0.8, 0.82, 0.8), dust);
		float broken = step(0.32, noise(fine * 0.45)) * (0.55 + 0.45 * hash(fine));
		vec2 g = mod(fine, 64.0);
		if (out_ && (g.x < 1.0 || g.y < 1.0)) {
			c = mix(c, vec3(0.85, 0.87, 0.84), 0.26 * broken);
		}
		float line = e >= 0.0 && e < 2.0 ? 0.95 : out_ && e < -4.0 && e > -5.2 ? 0.4 : 0.0;
		if (line > 0.0) {
			return vec4(mix(out_ ? c : vec3(0.3), vec3(0.93, 0.94, 0.9), line * broken), 1.0);
		}
		return vec4(c, out_ ? 1.0 : 0.0);
	}
	if (stuff == 5) {
		// A cross of thread in every map pixel, the linen in its corners; on bare linen only its weave.
		vec2 f = part - 0.5;
		float cross_ = min(abs(f.x - f.y), abs(f.x + f.y));
		vec2 w = floor(mod(part * 4.0 + world * 4.0, 2.0));
		vec3 linen = mix(vec3(0.66, 0.62, 0.53), vec3(0.79, 0.75, 0.66), w.x == w.y ? 1.0 : 0.25);
		linen *= 0.94 + 0.1 * noise(world * 0.12);
		if (out_) {
			if (e > -2.6 && e < -1.0 && far < 1.6) {
				return cross_ < 0.24 ? vec4(vec3(0.62, 0.16, 0.14) * (f.x * f.y > 0.0 ? 1.0 : 0.82), 1.0) : vec4(linen * 0.8, 1.0);
			}
			return vec4(linen, 1.0);
		}
		return cross_ < 0.24 ? vec4(f.x * f.y > 0.0 ? vec3(1.0) : vec3(0.0), 0.11) : vec4(linen * 0.5, 0.5);
	}
	if (stuff == 6 && brink > 0) {
		return on_stars(px, world, fine, dither);
	}
	if (stuff == 6) {
		float n = noise(fine * 0.012) * 0.6 + noise(fine * 0.035 + 7.0) * 0.4;
		vec3 c = mix(vec3(0.045, 0.06, 0.13), vec3(0.15, 0.15, 0.31), steps(smoothstep(0.35, 0.8, n), dither));
		float tiny = hash(fine + 0.5);
		if (tiny > 0.994) {
			c = mix(c, vec3(0.8, 0.85, 1.0), 0.35 + 0.5 * hash(fine + 9.0));
		}
		vec2 g = floor(fine / 34.0);
		for (int j = -1; j <= 1; j++) {
			for (int i = -1; i <= 1; i++) {
				vec2 k = g + vec2(float(i), float(j));
				vec2 a = floor(star_at(k)) + 0.5;
				bool group = noise(k * 0.45) > 0.5;
				if (group) {
					vec2 to = hash(k + 21.0) > 0.5 ? vec2(1.0, 0.0) : vec2(0.0, 1.0);
					if (noise((k + to) * 0.45) > 0.5 && to_line(fine, a, floor(star_at(k + to)) + 0.5) < 0.55) {
						c = mix(c, vec3(0.55, 0.65, 0.9), 0.35);
					}
				}
				vec2 d = abs(fine - a);
				if (group && (d.x + d.y < 1.3 || (hash(k + 5.0) > 0.6 && min(d.x, d.y) < 0.6 && d.x + d.y < 3.3))) {
					c = vec3(0.97, 0.94, 0.8);
				}
			}
		}
		if (out_) {
			return vec4(mix(c, vec3(0.42, 0.58, 0.85), steps(1.0 - smoothstep(0.0, 6.0, -e - 1.0), dither) * 0.5), 1.0);
		}
		return vec4(e < 1.4 ? vec3(0.72, 0.85, 1.0) : vec3(0.05, 0.07, 0.16), e < 1.4 ? 0.8 : (1.0 - smoothstep(1.4, 7.0, e)) * 0.45);
	}
	// The slice of the earth: under its southern edge its side is seen, turf, soil and rock.
	if (!out_) {
		return vec4(vec3(1.0, 0.98, 0.85), e < 1.4 && (inside(px - vec2(0.0, 1.5), bite, f2) < 0.0) ? 0.35 : 0.0);
	}
	float n = noise(fine * 0.03) * 0.6 + noise(fine * vec2(0.5, 0.06)) * 0.4;
	vec3 c = mix(vec3(0.10, 0.095, 0.11), vec3(0.16, 0.145, 0.15), steps(n, dither));
	float depth = 11.0 + 6.0 * noise(vec2(world.x * 0.12, 3.0)) + 2.0 * hash(vec2(world.x, 8.0));
	for (int k = 1; k <= 24; k++) {
		if (inside(px - vec2(0.0, float(k)), bite, f2) >= 0.0) {
			float d = float(k);
			if (d <= depth) {
				float s = d + 2.0 * noise(vec2(world.x * 0.2, 1.0)) + 0.8 * noise(world * 0.7);
				vec3 side = s < 2.2 ? vec3(0.27, 0.36, 0.17) : s < 6.5 ? vec3(0.41, 0.28, 0.18) : vec3(0.36, 0.35, 0.36);
				side *= 0.82 + 0.3 * hash(floor(world * vec2(0.5, 1.0)));
				if (s >= 2.2 && hash(world + 4.0) > 0.93) {
					side *= 1.35;
				}
				return vec4(side * (1.0 - 0.35 * d / depth), 1.0);
			}
			return vec4(c * (0.45 + 0.55 * smoothstep(depth, depth + 9.0, d)), 1.0);
		}
	}
	return vec4(c, 1.0);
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
	// The creases of a sheet folded in squares, a light and a dark side.
	if (folds > 0.0) {
		vec2 f = mod(fine, 96.0);
		if (f.x < 1.0 || f.y < 1.0) {
			sheet *= 0.80;
		} else if (f.x < 2.0 || f.y < 2.0) {
			sheet = min(sheet * 1.13, vec3(1.0));
		} else {
			vec2 g = floor(fine / 96.0);
			sheet *= mod(g.x + g.y, 2.0) < 0.5 ? 1.03 : 0.95;
		}
	}
	// Rhumb lines: sixteen ways out of each rose.
	if (rhumbs > 0.0) {
		vec2 g = floor(fine / NODE - vec2(0.11, 0.24) + 0.5);
		for (int j = -1; j <= 1; j++) {
			for (int i = -1; i <= 1; i++) {
				vec2 d = fine - (g + vec2(float(i), float(j)) + vec2(0.11, 0.24)) * NODE;
				float r = length(d);
				float a = atan(d.y, d.x) / (PI / 8.0);
				if (r > 15.0 && r < NODE * 1.42 && abs(a - round(a)) * (PI / 8.0) * r < 0.55) {
					sheet = mix(sheet, mod(round(a) + 16.0, 2.0) < 0.5 ? vec3(0.55, 0.22, 0.14) : vec3(0.27, 0.36, 0.30), 0.5 * (1.0 - smoothstep(NODE * 0.5, NODE * 1.4, r)));
				}
			}
		}
	}
	if (frost > 0.0) {
		float ice = 1.0 - smoothstep(0.0, 60.0, min(edge.x, edge.y) + noise(at * 0.06) * 46.0 - 16.0);
		float needles = step(0.72, noise(vec2(at.x + at.y, at.x - at.y) * vec2(0.09, 0.5))) + step(0.72, noise(vec2(at.x + at.y, at.x - at.y) * vec2(0.5, 0.09) + 7.0));
		sheet = mix(sheet, vec3(0.80, 0.86, 0.90), 0.38);
		sheet = mix(sheet, vec3(0.93, 0.97, 1.0), steps(ice, dither) * 0.55 + min(needles, 1.0) * steps(ice * ice, dither) * 0.3);
	}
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
	if (hatch > 0.0 && land && e >= 0.0) {
		// Not coloured in yet: the paint thins towards the edge and the pencil's strokes are left.
		float bare = 1.0 - smoothstep(1.0, 9.0, e + 4.0 * noise(world * 0.3) + (hash(vec2(floor((world.x + world.y) / 2.0), 3.0)) - 0.5) * 4.0);
		float thin = floor(bare * 3.0 + 0.5) / 3.0;
		COLOR = vec4(mix(sheet, COLOR.rgb, COLOR.a * (1.0 - thin)), max(COLOR.a, thin * 0.94));
		if (thin > 0.3 && mod(fine.x + fine.y, 5.0) < 1.0 && noise(fine * 0.11) > 0.35) {
			COLOR = vec4(mix(COLOR.rgb, ink, 0.55), max(COLOR.a, 0.6));
		}
		if (e < 1.4) {
			COLOR = vec4(sheet * 0.72, 1.0);
		}
	}
	if (clouds > 0.0) {
		// Clouds over what is not known, thinning over the land they meet.
		vec2 q = (fine + 9.0 * vec2(noise(fine * 0.05), noise(fine * 0.05 + 31.0))) * 0.034;
		float h = max(puffs(q), puffs(q * 1.9 + 11.0) * 0.8);
		float lift = max(puffs(q + vec2(0.0, 0.12)), puffs((q + vec2(0.0, 0.12)) * 1.9 + 11.0) * 0.8);
		float over = land ? 1.0 - far / 9.0 : 1.0 + min(far / 9.0, 1.0);
		float body = h + over * 0.75 - 0.75;
		if (body > 0.12) {
			float lit = clamp(0.62 + (h - lift) * 1.5 + (h - 0.45) * 0.55, 0.0, 1.0);
			vec3 c = mix(vec3(0.52, 0.58, 0.68), vec3(0.95, 0.95, 0.92), steps(lit, dither * 0.5));
			COLOR = vec4(mix(COLOR.rgb, c, body > 0.24 ? 1.0 : 0.6), body > 0.24 ? 1.0 : max(COLOR.a, 0.6));
		} else if (e < 1.4) {
			COLOR = vec4(0.38, 0.44, 0.55, 0.75 * min(1.0, over));
		} else {
			COLOR.a *= 0.4;
		}
	}
	if (stuff > 0) {
		vec2 whole = origin + (floor(local) + (stuff == 5 ? fract(local) : vec2(0.5))) / zoom;
		COLOR = material_at(px, world, fine + 0.5, fract(whole), dither);
		if (frost > 0.0 && COLOR.a > 0.5 && past_edge(px, bite) < 0.0) {
			COLOR.rgb = frosted(COLOR.rgb, at, edge, dither);
		}
	}
	if (night > 0.0 && !(stuff == 6 && past_edge(px, bite) < 0.0)) {
		// By a candle: warm in the middle, the corners in the dark.
		vec2 d = (at - clip.zw * vec2(0.5, 0.52)) / (0.62 * max(clip.z, clip.w * 0.62));
		float glow = steps(1.0 - smoothstep(0.15, 1.15, length(d)), dither);
		vec3 warm = mix(vec3(0.34, 0.27, 0.27), vec3(0.98, 0.84, 0.62), glow);
		float cover = COLOR.a;
		float dim = 1.0 - dot(warm, vec3(0.4, 0.4, 0.2));
		COLOR.a = 1.0 - (1.0 - cover) * (1.0 - dim * 0.62);
		COLOR.rgb = mix(vec3(0.10, 0.06, 0.05), COLOR.rgb * warm, cover / COLOR.a);
	}
	COLOR.a *= shown;
}
