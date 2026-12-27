shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
// A collectible card as a relief (docs/systems/cards.md): the ray goes cell by cell, a cell is a pixel of the card's
// art, through the frame, a plate with a height at each pixel, and past its window into the scene behind, a relief of
// the game's own depth. CardFace (src/client/ui/book/card_face.gd) gives it its pictures and its turn; they are drawn by
// tools/art/cards/make_cards.py.

// Four pictures of 248 side by side (the canvas and ROOM at its sides): normal, tone | material, foil, phase | height,
// kind, glow | ways to the window's edge. Under them the categories' signs, ten boxes of 26, that take the place of the empty box at `sign_at`.
uniform sampler2D frame : filter_nearest, repeat_disable;
// Panels side by side: what is seen | what is behind the thing that stands out, black where nothing does | how high
// each spot is and how far that thing stands out | the sketch's lines and tones. A mod's plain picture has the first only.
uniform sampler2D picture : filter_nearest, repeat_disable;
uniform sampler2D palette : filter_nearest, repeat_disable;    // seventeen rows a category: the materials' tones, the foils
uniform sampler2D words : filter_nearest, repeat_disable, hint_default_black;    // the names, white on black, 17 px each
uniform mat3 turn = mat3(1.0);    // the card's, y goes down
uniform vec2 middle;    // of the card, in the control's pixels
uniform float zoom = 1.0;    // of the control's pixels a pixel of the art
uniform vec3 lift;    // how far the card is moved, z towards the eye
uniform float moment;    // the clock the sparks go by
uniform float shine = -9.0;    // a sweep of light across the card, -1..2; off below -5
uniform float shown = 1.0;    // how far the card has come out of nothing
uniform vec4 lit = vec4(0.0);    // the light it has turned into, and how far
uniform int grade = 1;    // 1..5
uniform int category = 0;
uniform int fine = 1;    // the card's pixels to one of the picture
uniform int panels = 4;    // the picture has
uniform int name_row = 0;
uniform int samples = 1;    // a pixel: 1, 2 or 4
uniform int parts = 4;    // how many of the sketch's four lie together
uniform int part_from = 0;    // the first of them that is there (a part alone: CardMaking)
uniform ivec2 sign_at;
uniform float deep = 5.0;    // how deep the scene's ground lies
uniform float plate = 1.5;    // how thick the frame is at the window
uniform float high = 26.0;    // nothing of the card is higher
uniform float room = 3.0;    // how far the scene goes on behind the frame
uniform float raised = 0.0;    // how strongly the scene stands out
uniform float vivid = 1.0;
uniform float contrast = 1.0;
uniform float pop = -99.0;    // how far what stands out of the scene is moved from its place before the frame; off below -90
// A thing of a collection: what stands out of its picture has a relief of its own, light goes over it as the card turns.
uniform bool thing = false;
uniform float thick = 0.0;    // how much of its relief it keeps before the frame
uniform float gloss = 0.0;    // how it shines: a beetle's shell, a crystal
uniform float sheen = 0.0;    // how its colours change with the light: a wing, a scale, a pearl
uniform bool whole = false;    // the thing alone, without the card: a body with two sides alike, `high` its half, seen from all round
uniform vec4 box = vec4(-12.0, 0.0, 236.0, 312.0);    // the part of the canvas there is anything in: its left, top, right and foot
varying vec2 at;
// The sparks of this moment, the same for every pixel: across | down << 9 | how long the arms are << 18, 0 for none.
const int SPARKS = 6;
varying flat ivec4 sparks[SPARKS];

const ivec2 ORIGIN = ivec2(20, 30);    // the part of the canvas a picture covers
const ivec2 AREA = ivec2(184, 220);
const vec2 HALF = vec2(112.0, 156.0);
const int ROOM = 12;    // at the left and the right of the canvas, for the tips of the gem's crystals
const float FOOT = 15.0;    // no frame is thicker
const float EYE = 640.0;
const vec3 LAMP = vec3(-0.4357, -0.5873, 0.6820);

ivec4 fr(ivec2 c, int part) {
	ivec2 q = c - sign_at;
	c.x += ROOM;
	if (q.x >= 0 && q.y >= 0 && q.x < 26 && q.y < 26) {
		c = ivec2(q.x + category % 5 * 26, 312 + q.y + category / 5 * 26);
	}
	return ivec4(texelFetch(frame, c + ivec2(part * (224 + ROOM * 2), 0), 0) * 255.0 + 0.5);
}

bool inside(ivec2 c) {
	return c.x >= -ROOM && c.y >= 0 && c.x < 224 + ROOM && c.y < 312;
}

vec3 tone(int row, float t) {
	return texelFetch(palette, ivec2(clamp(int(t * 8.0), 0, 7), row + category * 17), 0).rgb;
}

vec3 rainbow(float h) {
	return texelFetch(palette, ivec2(int(fract(h) * 16.0), 11 + clamp(grade, 3, 5) + category * 17), 0).rgb;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// The picture's pixel under the cell `c`, and one of its panels there.
ivec2 spot(ivec2 c) {
	return clamp((c - ORIGIN) / fine, ivec2(0), AREA / fine - 1);
}

vec3 panel(ivec2 s, int part) {
	return texelFetch(picture, clamp(s, ivec2(0), AREA / fine - 1) + ivec2(part * (AREA.x / fine), 0), 0).rgb;
}

int grey(ivec2 s, int part) {
	return int(panel(s, part).r * 255.0 + 0.5);
}

// What is seen at a pixel of the picture: the scene as it is, or without what stands out of it.
vec3 scene(ivec2 s, bool behind) {
	if (behind && panels > 1) {
		vec3 b = panel(s, 1);
		if (b.r + b.g + b.b > 0.001) {
			return b;
		}
	}
	return panel(s, 0);
}

bool same(vec3 a, vec3 b) {
	vec3 d = abs(a - b);
	return d.r + d.g + d.b < 0.102;
}

// The scene's colour at a cell. One pixel of a picture kept at half its size is four cells: their slants are kept
// smooth (Scale2x, near colours taken as one).
vec3 colour(ivec2 c, bool behind) {
	ivec2 s = spot(c);
	vec3 p = scene(s, behind);
	if (fine == 2) {
		ivec2 d = ((c - ORIGIN) & ivec2(1)) * 2 - 1;
		vec3 a = scene(s + ivec2(d.x, 0), behind);
		vec3 b = scene(s + ivec2(0, d.y), behind);
		if (same(a, b) && !same(a, scene(s - ivec2(0, d.y), behind)) && !same(b, scene(s - ivec2(d.x, 0), behind))) {
			p = a;
		}
	}
	return p;
}

int out_of(ivec2 s) {
	return s == clamp(s, ivec2(0), AREA / fine - 1) ? grey(s, 2) / 61 : 0;
}

// How far what stands out of the scene does so at a cell, 1..3; 0 where nothing does.
int stands(ivec2 c) {
	ivec2 s = (c - ORIGIN) >> (fine - 1);
	int p = out_of(s);
	if (fine == 2) {
		ivec2 d = ((c - ORIGIN) & ivec2(1)) * 2 - 1;
		int a = out_of(s + ivec2(d.x, 0));
		bool here = a > 0;
		if (here == (out_of(s + ivec2(0, d.y)) > 0) && here != (p > 0)
				&& here != (out_of(s - ivec2(0, d.y)) > 0) && here != (out_of(s - ivec2(d.x, 0)) > 0)) {
			p = here ? 1 : 0;
		}
	}
	return p;
}

float relief(ivec2 c) {
	if (panels < 3) {
		return -deep;
	}
	int g = grey(spot(c), 2);
	// Behind a thing that is not in its place but before the frame the ground is flat.
	return -deep + (thing && g > 60 && pop > -90.0 ? 0.0 : float(g % 61 - 30) * raised);
}

// How high the thing itself is at a cell, 0 past its edge.
float tall(ivec2 c) {
	int g = grey(spot(c), 2);
	return g > 60 ? float(g % 61 - 30) : 0.0;
}

// Half of how thick the thing alone is at a cell where it is `t` high, 0 past its edge: thin at a wing, round at a body.
float thickness(ivec2 c, float t) {
	return inside(c) && stands(c) > 0 ? 0.75 + t * mix(0.2, 0.75, smoothstep(5.0, 16.0, t)) : 0.0;
}

float half_of(ivec2 c) {
	return thickness(c, tall(c));
}

// The thing's colour `col` as it is seen along `V`: painted lit from the lamp, it keeps to it as it turns, and shines.
// `far` -1: it is its back that is seen.
vec3 lively(ivec2 c, vec3 col, vec3 V, float far) {
	int by = whole ? 4 : 2;
	vec3 n = normalize(vec3(tall(c - ivec2(by, 0)) - tall(c + ivec2(by, 0)), tall(c - ivec2(0, by)) - tall(c + ivec2(0, by)), 2.5 * float(by)));
	vec3 Nv = normalize(turn * vec3(n.xy, n.z * far));
	vec3 Hh = normalize(LAMP + turn * V);
	float near = max(dot(Nv, Hh), 0.0);
	float light = 1.0 + 0.9 * (dot(Nv, LAMP) - dot(n, LAMP));
	col *= whole ? clamp(light, 0.55, 1.4) : light;
	if (sheen > 0.0) {
		vec2 way = (LAMP + turn * V).xy + Nv.xy * 1.1;
		float ph = dot(way, vec2(0.8, 0.6)) * 1.6 + float(c.x + c.y) / 190.0;
		float bright = 0.5 + 0.5 * cos(TAU * ph);
		vec3 f = rainbow(ph * 0.7);
		float amount = floor(sheen * smoothstep(0.55, 0.98, near) * 6.0 + 0.5) / 6.0;
		col = mix(col, col * (0.72 + 0.75 * bright) * (0.55 + 0.75 * f), amount) + f * amount * bright * 0.10;
	}
	float spot_of = floor(smoothstep(0.945, 0.998, near) * 4.0 + 0.5) / 4.0;
	return clamp(col + (1.0 - col) * spot_of * gloss * vec3(1.0, 0.98, 0.92), 0.0, 1.0);
}

// The room the metal mirrors: a paler sky above, a long lamp across it and one small bright one.
float mirrored(vec3 r) {
	float sky = smoothstep(0.75, -0.85, r.y);
	float strip = smoothstep(0.17, 0.05, abs(dot(r.xy, vec2(0.62, 0.78)) + 0.10));
	float key = smoothstep(0.80, 0.965, dot(r, vec3(-0.5014, -0.6217, 0.6017)));
	float low = smoothstep(0.84, 0.97, dot(r, vec3(0.6612, 0.4208, 0.6211)));
	return 0.13 + 0.40 * sky + 0.27 * strip + 0.55 * key + 0.24 * low;
}

// The frame's colour: the material `m` with the normal `n`, seen along `V`.
vec3 metalish(int m, vec3 n, vec3 V, float T, float foil, float phase, float glow) {
	vec3 Nv = normalize(turn * n);
	vec3 Vv = turn * V;
	vec3 r = reflect(-Vv, Nv);
	float ndl = dot(Nv, LAMP);
	vec3 Hh = normalize(LAMP + Vv);
	float spec = max(dot(Nv, Hh), 0.0);
	float t;
	bool metal = m == 3 || m == 5 || m == 6 || m == 13;
	if (metal) {
		t = mirrored(r) + 0.06;
		t = (t < 0.62 ? t : 0.62 + (t - 0.62) * 0.42) + T * 0.62;
	} else if (m == 7) {
		t = (grade == 4 ? 0.20 : 0.30) + T * 0.62 + 0.24 * ndl + 0.50 * smoothstep(0.93, 0.995, spec);
	} else if (m == 8) {
		// A cut stone: each face gives back the room, and through it the light of the face behind.
		float through = max(dot(normalize(vec3(-Nv.xy, Nv.z)), LAMP), 0.0);
		t = -0.02 + 0.86 * mirrored(r) + 0.24 * through * through + T * 0.74 + 0.45 * smoothstep(0.95, 0.995, spec);
	} else if (m == 4) {
		t = 0.34 + T * 0.62 + 0.30 * ndl;
	} else {
		t = 0.40 + T * 0.62 + 0.36 * (ndl - 0.45) + (m == 1 || m == 10 ? 0.16 : 0.0);
	}
	vec3 col = tone(m, clamp(t, 0.0, 0.999));
	// The foil: a grating. Its hue goes by the way of the light, its own turn gives each spot its own moment.
	if (foil > 0.0 && grade >= 3) {
		float a = phase * TAU;
		vec2 way = (LAMP + Vv).xy + Nv.xy * 0.8;
		float k = grade == 3 ? 1.5 : grade == 4 ? 2.2 : 3.0;
		float ph = dot(way, vec2(cos(a), sin(a))) * k + phase * (grade == 3 ? 1.0 : 2.0);
		float near = pow(max(dot(normalize(vec3(Nv.xy * 0.6, 1.0)), Hh), 0.0), grade == 3 ? 9.0 : 6.0);
		float fl = smoothstep(0.15, 0.95, 0.5 + 0.5 * cos(TAU * (ph * 0.5 + 0.13)));
		float amount = foil * (grade == 3 ? 0.30 + 1.2 * near : grade == 4 ? 0.10 + 1.15 * near : 0.22 + 1.05 * near) * (0.22 + 0.78 * fl);
		amount = floor(clamp(amount, 0.0, 1.0) * 6.0 + 0.5) / 6.0;
		vec3 f = rainbow(ph);
		if (metal) {
			// On bare metal the foil tints what the metal mirrors.
			col = mix(col, min(col * (0.40 + 1.05 * f), 1.0), amount) + f * amount * 0.10;
		} else {
			vec3 add = 1.0 - (1.0 - col) * (1.0 - f * amount * 0.9);
			col = mix(col, mix(add, f * (0.35 + 0.8 * dot(col, vec3(0.35, 0.5, 0.15))), 0.35), amount);
		}
	}
	return col + glow * 0.35 * col;
}

vec3 paper(ivec2 c) {
	vec2 p = vec2(c);
	float n = noise(p / 22.0) * 0.55 + noise(p / 7.0 + 31.0) * 0.3 + hash(p) * 0.15;
	return n < 0.16 ? vec3(0.722, 0.604, 0.400) : n < 0.34 ? vec3(0.804, 0.698, 0.494) : n < 0.56 ? vec3(0.863, 0.773, 0.576) : vec3(0.910, 0.839, 0.663);
}

// The picture as a hand draws it: charcoal on paper, or water colours over the same lines.
vec3 by_hand(ivec2 c) {
	vec3 base = paper(c);
	ivec2 s = spot(c);
	ivec2 q = (c - ORIGIN) & ivec2(fine - 1);
	int ink;
	if (panels > 3) {
		ink = grey(s, 3);
		ink = ink / 16 * 16 + (ink >> (q.x + q.y * 2) & 1);
	} else {
		vec3 p = scene(s, false);
		vec3 e = abs(p - scene(s + 1, false));
		float l = dot(p, vec3(0.3, 0.59, 0.11));
		ink = (l < 0.1 ? 0 : l < 0.16 ? 1 : l < 0.24 ? 2 : l < 0.34 ? 3 : l < 0.45 ? 4 : 5) * 16 + (e.r + e.g + e.b > 0.32 ? 1 : 0);
	}
	int dark = ink / 16;
	bool line = (ink & 1) == 1;
	vec2 p = vec2(c);
	if (grade == 1) {
		float d = float(min(min(c.x - 26, c.y - 36), min(197 - c.x, 241 - c.y))) + (noise(p / 6.0 + 57.0) - 0.5) * 22.0;
		vec3 coal = vec3(0.416, 0.322, 0.220);
		if (line && d > 2.0) {
			return vec3(0.200, 0.145, 0.110);
		}
		if (d <= 5.5) {
			return base;
		}
		if (dark == 0) {
			return vec3(0.200, 0.145, 0.110);
		}
		int a = (c.x + c.y) % 4;
		if (dark == 1 || (dark == 2 && a % 2 == 0) || (dark <= 3 && (c.x - c.y + 400) % 4 == 0)) {
			return coal;
		}
		return a == 0 && dark <= 4 ? vec3(0.588, 0.475, 0.310) : base;
	}
	vec3 m = clamp(colour(c, false) * (panels > 3 ? 1.0 + float(grey(ivec2(0), 3)) / 200.0 : 1.0), 0.0, 1.0);
	float g = dot(m, vec3(0.3, 0.59, 0.11));
	m = clamp((g + (m - g) * 1.18 - 0.4314) * 1.04 + 0.4314, 0.0, 1.0);
	m = mix(m, floor(m * 9.0 + 0.5) / 9.0, 0.6);
	float wet = noise(p / 9.0 + 83.0);
	m = (m * 0.84 + base * 0.16) * (wet < 0.4 ? 0.94 : wet < 0.62 ? 0.99 : 1.04);
	return line ? m * 0.45 + vec3(0.110, 0.080, 0.061) : m;
}

vec3 graded(vec3 c) {
	c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, vivid);
	return max((c - 0.43) * contrast + 0.43, 0.0);
}

// A pale thing keeps its shades and room for its shine: its lights are pressed together instead of cut off at white.
vec3 pressed(vec3 c) {
	float most = max(c.r, max(c.g, c.b));
	return most > 0.6 ? c * (0.6 + 0.3 * (1.0 - exp((0.6 - most) / 0.3))) / most : c;
}

float star(vec2 d, float a) {
	d = abs(d);
	float arm = max(step(d.x, 0.5) * step(d.y, a), step(d.y, 0.5) * step(d.x, a));
	return max(arm * (1.0 - 0.55 * max(d.x, d.y) / max(a, 1.0)), step(d.x + d.y, a * 0.45));
}

// Is there a letter at a pixel of the name's own box, 184 by 16? Its row 16 is a line as long as the name.
bool written(ivec2 q, int lowest) {
	return q.x >= 0 && q.x < 184 && q.y >= 0 && q.y <= lowest && texelFetch(words, q + ivec2(0, name_row * 17), 0).r > 0.5;
}

// The name laid on the frame at the cell `c`: 1 a letter, 2 its shade on the plate, 3 the stroke under it, 0 nothing.
int lettered(ivec2 c) {
	ivec2 q = c - ivec2(20, grade == 1 ? 246 : grade == 2 ? 246 : grade == 3 ? 246 : grade == 4 ? 243 : 247);
	if (grade == 4) {
		float u = (float(c.x) - 111.5) / 100.0;
		q.y -= int(floor(5.5 - 5.0 * u * u));
	}
	if (q.y < -1 || q.y > 19) {
		return 0;
	}
	if (written(q, 15)) {
		return 1;
	}
	if (grade == 1) {
		bool long = written(ivec2(q.x - 8, 16), 16) || written(ivec2(q.x + 8, 16), 16);
		return long && q.y == 18 + int(floor(sin(float(c.x) / 17.0) * 1.2 + 0.5)) && hash(vec2(c)) < 0.9 ? 3 : 0;
	}
	bool under = written(q - ivec2(0, 1), 15);
	if (grade >= 4) {
		under = under || written(q + ivec2(0, 1), 15) || written(q - ivec2(1, 0), 15) || written(q + ivec2(1, 0), 15);
	}
	return under ? 2 : 0;
}

// The part of the sketch a cell lies on, 0..3 in the order they come; how far from where it is torn off goes to `edge`.
int part_of(ivec2 c, out float edge) {
	vec2 p = vec2(c);
	vec2 d = p - vec2(112.0 + (noise(vec2(p.y / 7.0, 3.0)) - 0.5) * 12.0, 150.0 + (noise(vec2(p.x / 7.0, 9.0)) - 0.5) * 12.0);
	edge = min(abs(d.x), abs(d.y));
	return d.x < 0.0 ? (d.y < 0.0 ? 0 : 3) : (d.y < 0.0 ? 2 : 1);
}

vec4 trace(vec2 px) {
	vec3 ro = (vec3(0.0, 0.0, EYE) - lift) * turn;    // the eye and the ray as the card sees them
	vec3 rd = vec3(px, -EYE) * turn;
	float back = 1.0;
	if (whole) {
		// Its two sides are alike: a ray that comes from behind is one from before it, the other way round.
		back = rd.z > 0.0 ? -1.0 : 1.0;
		ro.z *= back;
		rd.z = -max(abs(rd.z), 0.5);
	}
	if (rd.z > -1e-4) {
		return vec4(0.0);
	}
	vec2 slope = rd.xy / -rd.z;    // how far aside for a unit of depth
	vec2 p = ro.xy + slope * (ro.z - high) + HALF;
	// Past the card on the same side at its top and at its foot: it is not met.
	vec2 low = p + slope * (high + (whole ? high : FOOT));
	if (any(lessThan(max(p, low), box.xy)) || any(greaterThan(min(p, low), box.zw))) {
		return vec4(0.0);
	}
	vec2 sg = vec2(slope.x < 0.0 ? -1.0 : 1.0, slope.y < 0.0 ? -1.0 : 1.0);
	vec2 inv = 1.0 / max(abs(slope), vec2(1e-5));
	// It begins where it comes over the card: from its side, when the card stands nearly edge-on, that is far down.
	vec2 aside = max(box.xy - p, p - box.zw) * inv;
	float skip = max(max(aside.x, aside.y) - 1e-3, 0.0);
	float top = high - skip;
	p += slope * skip;
	ivec2 c = ivec2(floor(p));
	vec2 f = fract(p);
	vec2 tm = vec2(sg.x > 0.0 ? 1.0 - f.x : f.x, sg.y > 0.0 ? 1.0 - f.y : f.y) * inv;
	float zin = top;
	int side = 0;    // 0 the top, 1 a wall across x, 2 across y
	int kind = 0;    // 1 the frame, 2 the scene, 3 what stands out of it, 4 the dark behind the frame
	float h = 0.0;
	bool into = false;    // through the window: what is met no more is the dark in there
	for (int i = 0; i < 300; i++) {
		float zout = top - min(tm.x, tm.y);
		if (whole) {
			// Most of the way is beside it: whether there is anything here is asked only where it could be so thick.
			float t = tall(c);
			h = 0.75 + max(t, 0.0) * 0.75;
			h = zin > -h && zout <= h ? thickness(c, t) : 0.0;
			if (h > 0.0 && zin > -h && zout <= h) {
				kind = 3;
				side = zin > h ? 0 : side;
				break;
			}
			if (zout < -high || any(greaterThan((vec2(c) + 0.5) * sg, max(box.xy * sg, box.zw * sg)))) {
				return vec4(0.0);
			}
		} else if (!inside(c)) {
			if (zout < -8.0) {
				return into ? vec4(tone(9, 0.05), 1.0) : vec4(0.0);
			}
		} else {
			ivec4 k = fr(c, 2);
			float torn;
			if (parts - part_from < 4) {
				int own = part_of(c, torn);
				if (own >= parts || own < part_from) {
					k = ivec4(0);
				}
			}
			if (pop > -90.0 && zin > 8.0 + pop && zout <= 11.0 + pop + 30.0 * thick) {
				// No higher than this at the cell: most of the way down to it needs no look at its edge.
				float most = 12.0 + pop + (thing ? max(tall(c), 0.0) * thick : 0.0);
				int o = zout <= most ? stands(c) : 0;
				if (o > 0) {
					float foot = 5.0 + float(o) + pop;
					// Where the frame lies over it, it does not come through the frame.
					h = foot + 3.0 + (thing && (pop > 0.0 || k.g <= 200) ? tall(c) * thick : 0.0);
					if (zin <= h && zin > foot) {
						kind = 3;
						break;
					}
					if (zin > h && zout <= h) {
						kind = 3;
						side = 0;
						break;
					}
				}
			}
			if (k.g > 200) {
				h = float(k.r) / 3.0 - 48.0;
				if (zin > -plate - 0.01) {
					if (zin <= h) {
						kind = 1;
						break;
					}
					if (zout <= h) {
						kind = 1;
						side = 0;
						break;
					}
				}
			}
			if (k.g == 0 && zin < 0.0 && zout < -9.0) {
				return into ? vec4(tone(9, 0.05), 1.0) : vec4(0.0);
			}
			into = into || k.g > 0 && k.g <= 200 && zout < -plate;
			if (zout < -plate && k.g > 0) {
				// Behind the frame: the scene, as far as the room there goes.
				if (k.g > 200 && float(fr(c, 3).r) * 0.25 > room) {
					return vec4(tone(9, 0.05), 1.0);
				}
				h = relief(c);
				if (zin <= h) {
					kind = 2;
					break;
				}
				if (zout <= h) {
					kind = 2;
					side = 0;
					break;
				}
			}
		}
		if (zout < -90.0) {
			return into ? vec4(tone(9, 0.05), 1.0) : vec4(0.0);
		}
		if (tm.x < tm.y) {
			c.x += int(sg.x);
			zin = top - tm.x;
			tm.x += inv.x;
			side = 1;
		} else {
			c.y += int(sg.y);
			zin = top - tm.y;
			tm.y += inv.y;
			side = 2;
		}
	}
	if (kind == 0) {
		return into ? vec4(tone(9, 0.05), 1.0) : vec4(0.0);
	}
	float z = side == 0 ? h : zin;
	vec3 V = normalize(ro - vec3(vec2(c) + 0.5 - HALF, z));
	V.z *= back;
	vec3 Lc = LAMP * turn;
	vec3 col;
	if (kind == 1) {
		ivec4 a = fr(c, 0);
		ivec4 b = fr(c, 1);
		int m = b.r / 8;
		vec3 n = vec3((vec2(a.rg) - 128.0) / 127.0, 0.0);
		n.z = sqrt(max(0.05, 1.0 - dot(n.xy, n.xy)));
		n = normalize(n);
		float T = (float(a.b) - 128.0) / 127.0;
		if (side == 0 || h - z < 1.6) {
			vec2 foil = vec2(b.gb) / 255.0;
			float glow = float(fr(c, 2).b) / 255.0;
			int l = lettered(c);
			if (l == 1) {
				n = vec3(0.0, 0.0, 1.0);
				bool upper = c.y < (grade == 4 ? 250 + int(floor(5.5 - 5.0 * pow((float(c.x) - 111.5) / 100.0, 2.0))) : 255);
				m = grade == 1 ? 2 : grade == 2 ? 3 : grade == 4 ? 6 : 5;
				T = grade == 1 ? -0.3 : grade < 4 ? 0.62 : grade == 4 ? (upper ? 0.72 : 0.5) : (upper ? 0.8 : 0.55);
				foil = grade == 5 ? vec2(0.35, float(c.x) / 120.0) : vec2(0.0);
				glow = grade == 5 ? 0.35 : 0.0;
			} else if (l == 2) {
				T -= 0.35;
			} else if (l == 3) {
				m = 2;
				T = 0.05;
			}
			float torn;
			if (parts - part_from < 4 && part_of(c, torn) < 4 && torn < 1.5) {
				m = 10;
				T = 0.0;
			}
			col = metalish(m, n, V, T, foil.x, foil.y, glow);
		} else if (grade == 1) {
			col = tone(10, side == 2 && sg.y > 0.0 ? 0.55 : 0.30);
		} else {
			// A wall: lit by the way it faces, darker the deeper it goes, ringed by the moulding's steps.
			vec3 wn = side == 1 ? vec3(-sg.x, 0.0, 0.35) : vec3(0.0, -sg.y, 0.35);
			int own = m == 7 || m == 2 ? (grade == 2 ? 3 : grade == 3 ? 5 : grade == 4 ? 6 : m) : m;
			float ring = grade == 3 || grade == 4 ? step(fract((z + 40.0) / 5.0), 0.24) : 0.0;
			col = metalish(own, normalize(wn), V, -0.10, 0.0, 0.0, 0.0) * (0.80 - 0.42 * clamp((h - z) / 14.0, 0.0, 1.0)) * (1.0 - 0.45 * ring);
		}
	} else {
		if (whole && (side != 0 || dot(slope, slope) > 1.0)) {
			// Its edge has the colour of the body behind the dark outline.
			vec2 on = normalize(slope);
			ivec2 e = c + ivec2(floor(on * 6.0 + 0.5));
			c = half_of(c - ivec2(floor(on * 3.0 + 0.5))) == 0.0 && half_of(e) > 0.0 ? e : c;
		}
		col = grade < 3 ? by_hand(c) : graded(colour(c, kind == 2 && pop > -90.0));
		bool its = thing && grade >= 3 && out_of(spot(c)) > 0;
		col = its ? lively(c, pressed(col), V, whole && z < 0.0 ? -back : back) : min(col, 1.0);
		if (side != 0 && !whole && h - z > (its ? 4.0 : 1.0)) {
			col *= side == 1 ? (sg.x > 0.0 ? 0.74 : 0.58) : (sg.y > 0.0 ? 0.80 : 0.52);
		}
		if (kind == 2) {
			// The frame's shade on the scene, soft in three steps, and the dark along the window's edge.
			float s = 0.0;
			for (int i = 1; i <= 3; i++) {
				ivec2 e = ivec2(floor(vec2(c) + 0.5 + Lc.xy / max(Lc.z, 0.3) * (-z) * (0.16 + 0.15 * float(i))));
				s += !inside(e) || fr(e, 2).g != 128 ? 1.0 : 0.0;
			}
			float edge = fr(c, 2).g == 128 ? float(fr(c, 3).g) * 0.25 : 0.0;
			col *= 1.0 - (grade == 1 ? 0.10 : 0.155) * s;
			col *= 1.0 - (grade == 1 ? 0.10 : 0.26) * (1.0 - smoothstep(0.0, 9.0, edge));
		} else {
			col = min(col * 1.10 + 0.02, 1.0);
		}
		if (grade >= 4) {
			// A breath of the foil on the scene's own lights.
			float cell = grade == 5 ? hash(vec2(floor((float(c.x) + float(c.y) * 0.6) / 17.0), floor(float(c.y) / 17.0))) : 0.0;
			float ph = dot((LAMP + turn * V).xy, vec2(cos(cell * 6.28), sin(cell * 6.28))) * 2.6 + cell + float(c.x + c.y) / 130.0;
			float am = (grade == 5 ? 0.26 : 0.12) * smoothstep(0.42, 0.95, dot(col, vec3(0.35, 0.5, 0.15)));
			col = 1.0 - (1.0 - col) * (1.0 - rainbow(ph) * am);
		}
	}
	if (pop > -90.0 && kind != 3) {
		// The shade of what stands out of the scene.
		ivec2 e = ivec2(floor(vec2(c) + 0.5 + Lc.xy / max(Lc.z, 0.3) * min(9.0 + pop - z, 26.0) * 0.42));
		if (inside(e) && out_of(spot(e)) > 0) {
			col *= 0.66;
		}
	}
	if (grade == 3 && kind == 2) {
		// A pane of glass over the silver card's window: a long streak that goes against the turn.
		vec2 g = ro.xy + slope * ro.z + HALF;
		vec3 r = reflect(-(turn * V), turn * vec3(0.0, 0.0, 1.0));
		float s = (g.x - 112.0) + (g.y - 140.0) * 0.55 + r.x * 260.0 + r.y * 120.0;
		col += (smoothstep(15.0, 13.0, abs(s)) * 0.13 + smoothstep(4.0, 3.0, abs(s - 24.0)) * 0.10) * vec3(0.85, 0.95, 1.0);
	}
	if (shine > -5.0) {
		// The sweep of light when a card is made.
		col += smoothstep(26.0, 0.0, abs(float(c.x) * 0.5 + float(c.y) * 0.35 - shine * 230.0)) * 0.75 * vec3(1.0, 0.96, 0.85);
	}
	if (grade >= 4 && side == 0 && kind != 2) {
		// Sparks: small stars, four looked at together.
		for (int i = 0; i < SPARKS; i++) {
			ivec4 arms = sparks[i] >> ivec4(18);
			ivec4 off = max(abs((sparks[i] & ivec4(511)) - ivec4(c.x)), abs((sparks[i] >> ivec4(9) & ivec4(511)) - ivec4(c.y)));
			if (any(lessThan(off, arms + min(arms, ivec4(1))))) {
				for (int j = 0; j < 4; j++) {
					if (arms[j] > 0) {
						col = mix(col, vec3(1.0, 1.0, 0.94), star(vec2(c - ivec2(sparks[i][j] & 511, sparks[i][j] >> 9 & 511)), float(arms[j])));
					}
				}
			}
		}
	}
	return vec4(clamp(col, 0.0, 1.0), 1.0);
}

// Spark `i` as it is packed: each has a spot of its own on the frame, its own angle and its own moment.
int spark(int i) {
	vec2 q = vec2(hash(vec2(float(i), 3.0)), hash(vec2(float(i), 7.0)));
	float an = hash(vec2(float(i), 11.0)) * TAU;
	vec2 way = vec2(cos(an), sin(an));
	ivec2 to = ivec2(floor(112.0 + way * mix(vec2(72.0, 92.0), vec2(94.0, 134.0), q)) + vec2(0.0, 44.0));
	float w = 0.5 + 0.5 * sin(moment * (1.3 + q.x) + q.y * 40.0 + dot((turn * vec3(0.0, 0.0, 1.0)).xy, way) * 24.0);
	return to.x | to.y << 9 | int(floor(pow(w, 7.0) * (grade == 5 ? 7.0 : 5.0))) << 18;
}

void vertex() {
	at = VERTEX;
	int many = grade == 5 ? 22 : grade == 4 ? 12 : 0;
	for (int i = 0; i < SPARKS; i++) {
		for (int j = 0; j < 4; j++) {
			int n = i * 4 + j;
			sparks[i][j] = n < many ? spark(n) : 0;
		}
	}
}

void fragment() {
	vec2 px = vec2(abs(dFdx(at.x)), abs(dFdy(at.y)));    // a pixel of the screen
	vec4 sum = vec4(0.0);
	for (int i = 0; i < samples; i++) {
		vec2 o = samples == 1 ? vec2(0.0) : samples == 2 ? vec2(float(i) * 0.5 - 0.25)
				: vec2(float(i & 1), float(i >> 1)) * 0.5 - 0.25 + vec2(float(i >> 1) - 0.5, 0.5 - float(i & 1)) * 0.25;
		sum += trace((at + o * px - middle) / zoom);
	}
	COLOR = vec4(mix(sum.rgb, lit.rgb * sum.a, lit.a), sum.a) / float(samples) * shown;
}
