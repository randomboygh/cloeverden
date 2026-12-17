shader_type canvas_item;
// The photo mode's frames over the whole screen (PhotoMode.FRAMES), drawn in the world's big
// pixels (`px` screen pixels each) so their edges are as blocky as the picture: 1 a polaroid's
// white card (a wider strip below for its caption), 2 a strip of film along the long sides with
// its holes, 3 an old photo (a cream card with worn, browned edges), 4 a dark vignette.
// 0 draws nothing. The frame lies round the picture's crop (`crop`: x, y, width, height in screen
// pixels, PhotoMode's aspect); outside it the screen is shaded while `mask` (not in the picture).
// Its own rect: no screen texture, so it costs one quad and no copy.

uniform int frame = 0;
// The rect's size in screen pixels, and the size of one of the world's pixels on the screen.
uniform vec2 size = vec2(1280.0, 720.0);
uniform float px = 2.0;
uniform vec4 crop = vec4(0.0, 0.0, 1280.0, 720.0);
uniform bool mask = true;

const vec3 CARD = vec3(0.95, 0.94, 0.90);
const vec3 FILM = vec3(0.07, 0.06, 0.06);
const vec3 HOLE = vec3(0.86, 0.84, 0.78);
const vec3 OLD = vec3(0.90, 0.84, 0.70);
const vec3 BROWN = vec3(0.32, 0.20, 0.09);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 at = UV * size - crop.xy;
	vec2 cells = floor(crop.zw / px);
	vec2 p = floor(at / px);
	float side = min(cells.x, cells.y);
	vec4 c = vec4(0.0);
	if (at.x < 0.0 || at.y < 0.0 || at.x >= crop.z || at.y >= crop.w) {
		// Outside the picture: shaded, a light line along the crop's edge (no `return` in fragment).
		bool edge = at.x >= -1.0 && at.y >= -1.0 && at.x < crop.z + 1.0 && at.y < crop.w + 1.0;
		c = mask ? (edge ? vec4(1.0, 1.0, 1.0, 0.6) : vec4(0.0, 0.0, 0.0, 0.6)) : vec4(0.0);
	} else if (frame == 1) {
		float b = max(2.0, floor(side * 0.045));
		float below = b * 3.5;
		if (p.x < b || p.y < b || p.x >= cells.x - b || p.y >= cells.y - below) {
			// A faint grain on the card.
			c = vec4(CARD * (0.985 + 0.03 * hash(p)), 1.0);
		} else if (p.x < b + 1.0 || p.y < b + 1.0 || p.x >= cells.x - b - 1.0 || p.y >= cells.y - below - 1.0) {
			// A thin shade inside the card's edge.
			c = vec4(0.0, 0.0, 0.0, 0.25);
		}
	} else if (frame == 2) {
		// Along the long sides: x and y swapped on a screen held upright.
		bool upright = cells.y > cells.x;
		vec2 q = upright ? p.yx : p;
		vec2 n = upright ? cells.yx : cells;
		float band = max(4.0, floor(n.y * 0.085));
		float y = q.y < band ? q.y : (q.y >= n.y - band ? n.y - 1.0 - q.y : -1.0);
		if (y >= 0.0) {
			c = vec4(FILM, 1.0);
			float hole_h = max(2.0, floor(band * 0.5));
			float hole_w = max(2.0, floor(band * 0.6));
			float step = hole_w * 2.0;
			float at = mod(q.x + floor(step * 0.25), step);
			float top = floor((band - hole_h) * 0.5);
			if (at < hole_w && y >= top && y < top + hole_h) {
				// Rounded corners: the hole's corner pixels stay dark (on holes big enough to show it).
				bool corner = hole_h >= 6.0 && (at == 0.0 || at == hole_w - 1.0) && (y == top || y == top + hole_h - 1.0);
				if (!corner) {
					c = vec4(HOLE, 1.0);
				}
			}
		}
	} else if (frame == 3) {
		float b = max(2.0, floor(side * 0.035));
		// Distance in big pixels to the nearest edge, made ragged by a little noise.
		float d = min(min(p.x, p.y), min(cells.x - 1.0 - p.x, cells.y - 1.0 - p.y));
		float wear = hash(floor(p / 2.0)) * 1.5;
		if (d < b - wear) {
			c = vec4(OLD * (0.9 + 0.1 * hash(p)), 1.0);
		} else {
			// Browned edges and corners of the print, and a few specks.
			vec2 uv = (p + 0.5) / cells - 0.5;
			float edge = smoothstep(0.25, 0.75, length(uv * vec2(1.0, cells.y / cells.x) * 1.4));
			float brown = clamp(edge * 0.75 + smoothstep(float(b) + 6.0, float(b), d) * 0.35, 0.0, 0.85);
			c = vec4(BROWN, brown);
			if (hash(p + 17.0) > 0.9985) {
				c = vec4(OLD, 0.7);
			}
		}
	} else if (frame == 4) {
		vec2 uv = (p + 0.5) / cells - 0.5;
		uv.x *= cells.x / cells.y;
		float r = length(uv) / length(vec2(0.5 * cells.x / cells.y, 0.5));
		// Steps of dark, as a pixel picture would draw it.
		float k = floor(smoothstep(0.45, 1.0, r) * 6.0) / 6.0;
		c = vec4(0.0, 0.0, 0.0, k * 0.9);
	}
	COLOR = c;
}
