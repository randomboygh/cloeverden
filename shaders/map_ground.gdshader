shader_type canvas_item;
// The ground of the explored map (Minimap regions, drawn by Minimap.draw_ground): the
// explored land is painted a chunk at a time, so where it meets the unexplored its
// edge would turn in square corners; a corner of a chunk with no land on either side
// of it is rounded off, and a notch between two chunks of land filled round. All of it
// is kept inside `clip` (x, y, w, h in the layer's pixels), its corners rounded by
// `radius`, as the frame round the map. A layer turned round `pivot` by `turn` radians (the minimap turned with the
// camera) still clips to the upright `clip`; `plain` draws its colours as they are (the land claimed over it).

// Map pixels along a chunk (Minimap.CHUNK_PX) and the radius of a rounded corner.
const float CHUNK = 8.0;
const float ROUND = 5.0;

uniform vec4 clip = vec4(0.0, 0.0, 100000.0, 100000.0);
uniform float radius = 0.0;
uniform float turn = 0.0;
uniform vec2 pivot = vec2(0.0);
uniform bool plain = false;
// Under the ground (CaveMap): the land's pixels (alpha Minimap.PALE and over) are drawn faint, the caves' pixels
// (alpha CaveMap.code_of: 2 + 2 × level + rock, in 255ths) within WINDOW levels of `level`, the player's, and
// dimmed out to FAR levels from it.
uniform bool cave = false;
uniform float level = 0.0;
const float WINDOW = 4.0;
const float FAR = 10.0;
const float FAR_DIM = 0.45;
// How much of the land's colour shows under the caves, and how much lighter a cave level over the player's is
// (darker under it).
const float LAND_UNDER = 0.22;
const float LEVEL_SHADE = 0.07;
// The season over the land (Sky): the grass's tint, and the snow lying, so the map is white in winter as the
// world is (the user's pick 2026-12-05). The regions keep the summer colours of the tops.
global uniform vec3 grass_tint;
global uniform float snow_amount;
// The colour of snow on the map, before the shade of the ground's height.
const vec3 MAP_SNOW = vec3(0.84, 0.88, 0.94);
// Land a teammate passed that the player has not seen (alpha Minimap.PALE, under 1): washed this much towards a
// light grey of its own brightness.
const float PALE_WASH = 0.65;
// How many pixels round it the blur of that land reaches.
const int BLUR = 2;
// The blurred land is drawn in squares of this many map pixels, its neighbours taken this far apart.
const float BLOCK = 2.0;

varying vec2 local;
// How much of the layer shows, as its and the interface's modulate have it (HudFade): fragment() writes COLOR anew.
varying float shown;

void vertex() {
	local = VERTEX;
	shown = COLOR.a;
}

// Outside the circle of radius r touching both edges, `d` pixels from each.
bool outside(vec2 d, float r) {
	vec2 q = r - d - 0.5;
	return d.x < r && d.y < r && dot(q, q) > r * r;
}

// The ground's colour at `uv` of the region `tex` (pixels `ps` big): its chunks' corners rounded, the season's
// tint and snow over it; alpha 0 where nothing shows.
vec4 ground(sampler2D tex, vec2 ps, vec2 uv) {
	vec2 px = floor(uv / ps);
	vec2 in_chunk = mod(px, CHUNK);
	vec4 c = texture(tex, (px + 0.5) * ps);
	bool land = c.a > 0.5;
	for (int i = 0; i < 4; i++) {
		vec2 s = vec2(i % 2 == 0 ? -1.0 : 1.0, i < 2 ? -1.0 : 1.0);
		vec2 d = vec2(s.x < 0.0 ? in_chunk.x : CHUNK - 1.0 - in_chunk.x,
			s.y < 0.0 ? in_chunk.y : CHUNK - 1.0 - in_chunk.y);
		if (!outside(d, ROUND)) {
			continue;
		}
		vec4 across_x = texture(tex, (px + vec2(s.x * (d.x + 1.0), 0.0) + 0.5) * ps);
		vec4 across_y = texture(tex, (px + vec2(0.0, s.y * (d.y + 1.0)) + 0.5) * ps);
		if (land && across_x.a < 0.5 && across_y.a < 0.5) {
			c.a = 0.0;
			break;
		}
		if (!land && across_x.a > 0.5 && across_y.a > 0.5) {
			c = across_x;
			break;
		}
	}
	if (c.a < 0.5) {
		return vec4(0.0);
	}
	// A teammate's land not seen by the player (alpha under 1) is blurred in squares of BLOCK map pixels: an average
	// over BLUR squares round it, weighted by nearness (a tent), of the neighbours that show land (only there).
	if (c.a < 0.99) {
		vec3 sum = vec3(0.0);
		float weight = 0.0;
		for (int j = -BLUR; j <= BLUR; j++) {
			for (int i = -BLUR; i <= BLUR; i++) {
				vec4 n = texture(tex, (floor(px / BLOCK) * BLOCK + vec2(float(i), float(j)) * BLOCK + 0.5) * ps);
				float k = float((BLUR + 1 - abs(i)) * (BLUR + 1 - abs(j)));
				if (n.a > 0.5) {
					sum += n.rgb * k;
					weight += k;
				}
			}
		}
		c = vec4(sum / weight, 0.75);
	}
	// Green land takes the season's tint; snow lies on all land, less under the crowns (darker), not on water
	// (bluest) nor on sand and rock in the hot lands (no green and warm).
	float green = clamp((c.g - max(c.r, c.b)) * 6.0, 0.0, 1.0);
	bool water = c.b > c.r + 0.1 && c.b >= c.g;
	bool warm = c.r > c.b + 0.15 && green < 0.1;
	c.rgb = mix(c.rgb, c.rgb * grass_tint, green);
	float lum = dot(c.rgb, vec3(0.3, 0.59, 0.11));
	float snow = water || warm ? 0.0 : clamp(snow_amount * 1.5, 0.0, 1.0) * mix(0.75, 1.0, smoothstep(0.15, 0.35, lum));
	c.rgb = mix(c.rgb, MAP_SNOW * (0.72 + 0.5 * lum), snow);
	if (c.a < 0.99) {
		c.rgb = mix(c.rgb, vec3(0.22 + 0.6 * dot(c.rgb, vec3(0.3, 0.59, 0.11))), PALE_WASH);
	}
	c.a = 1.0;
	return c;
}

// A pixel `c` of the map under the ground (see `cave`) as it shows: alpha 0 where nothing does.
vec4 underground(vec4 c) {
	float code = floor(c.a * 255.0 + 0.5);
	if (code >= 150.0) {
		float lum = dot(c.rgb, vec3(0.3, 0.59, 0.11));
		return vec4(mix(c.rgb, vec3(lum), 0.6) * LAND_UNDER, 1.0);
	}
	if (code < 2.0) {
		return vec4(0.0);
	}
	float at = floor((code - 2.0) / 2.0);
	float d = at - level;
	if (abs(d) > FAR) {
		return vec4(0.0);
	}
	vec3 rgb = c.rgb * clamp(1.0 + d * LEVEL_SHADE, 0.6, 1.3);
	if (abs(d) > WINDOW) {
		float lum = dot(rgb, vec3(0.3, 0.59, 0.11));
		rgb = mix(rgb, vec3(lum), 0.5) * FAR_DIM;
	}
	return vec4(rgb, 1.0);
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
	if (cave && !plain) {
		COLOR = underground(texture(TEXTURE, (floor(UV / TEXTURE_PIXEL_SIZE) + 0.5) * TEXTURE_PIXEL_SIZE));
		if (COLOR.a < 0.5) {
			discard;
		}
		COLOR.a *= shown;
	} else if (!plain) {
		COLOR = ground(TEXTURE, TEXTURE_PIXEL_SIZE, UV);
		COLOR.a *= shown;
	}
}
