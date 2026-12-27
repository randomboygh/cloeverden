// The first pass of the LCD looks (Crt.LCD): the 3D view's small picture, drawn in flat tones (lcd_look in
// common.gdshaderinc: red how light, green and blue which thing), made black ink and white paper a pixel at a time. Lines
// where one thing meets another, dots by the tone; lcd.gdshader paints it on the screen.
shader_type canvas_item;

// The world pixel at the top left of the picture, so the dots stay on the ground as the view moves.
uniform vec2 view_origin = vec2(0.0);
// The ink drawing (Crt.INK_DRAWING): in the lilac palette's colours, which lcd.gdshader leaves as they are.
uniform bool lilac_on = false;
// How dark it is where the player stands (CameraRig._turn_lcd), 0 by day .. 1 at night and in a cave: the unlit ground is
// black then, while by day what is all ink (the plants) is violet.
uniform float night = 0.0;

// The tones under which a pixel is all ink, 3/4, 1/2, 1/4 and 1/8 of it; over the last bare paper.
const float ALL = 0.14;
const float MOST = 0.27;
const float HALF = 0.5;
const float QUARTER = 0.68;
const float FEW = 0.88;
// Two flat colours part by more than this in a channel (they step by a fifteenth).
const float PART = 0.03;
// Where both sides of a line are darker than this no light comes at all (deep in a cave): the dark hides it.
const float UNSEEN = 0.07;
// The drawing's own: under these a pixel is lilac whole, and violet over it by half and whole.
const float LILAC_ALL = 0.36;
const float VIOLET = 0.2;
// The dark no light comes to at all is black, and lighter than that violet with black dots; its lines show in a fainter light than the LCD's.
const float DARKEST = 0.08;
const float LILAC_UNSEEN = 0.03;
#include "res://shaders/lilac.gdshaderinc"

bool mine(vec3 c) {
	return c.g > 0.97 && c.b > 0.5;
}

// Whether a line runs between a pixel and its neighbour: they are two things, and not one inked and the other paper,
// whose edge shows without it.
bool line(vec3 a, vec3 b) {
	vec2 d = abs(a.gb - b.gb);
	return max(d.x, d.y) > PART && (a.r < ALL) == (b.r < ALL) && max(a.r, b.r) > (lilac_on ? LILAC_UNSEEN : UNSEEN);
}

// The drawing's tone (lilac()) of a pixel as light as `r` at the world's pixel `w`: cream paper, lilac dots thicker in the
// shade, violet where hardly any light comes and black in the dark; `edge`: a line runs there, black on
// the shaded side of things and violet between lit ones; `beside`: how light the darker side of the line is.
int drawn(float r, vec2 w, bool edge, float beside) {
	if (edge) {
		return r < ALL ? 2 : (beside < FEW ? 0 : 1);
	}
	vec2 two = mod(w, 2.0);
	vec2 four = mod(w, 4.0);
	bool quarter = two == vec2(0.0);
	bool half_of = two.x == two.y;
	if (r < ALL) {
		if (night < 0.5) {
			return 1;
		}
		return r > DARKEST ? (half_of ? 1 : 0) : (quarter && r > LILAC_UNSEEN ? 1 : 0);
	}
	if (r < LILAC_ALL) {
		return r < VIOLET || (r < MOST && half_of) ? 3 : 4;
	}
	bool dot_here = r < HALF ? half_of : (r < QUARTER ? quarter : r < FEW && (four == vec2(0.0) || four == vec2(2.0)));
	return dot_here ? 4 : 5;
}

void fragment() {
	ivec2 size = textureSize(TEXTURE, 0);
	ivec2 p = ivec2(floor(UV * vec2(size)));
	ivec2 last = size - ivec2(1);
	vec3 c = texelFetch(TEXTURE, clamp(p, ivec2(0), last), 0).rgb;
	vec3 r = texelFetch(TEXTURE, clamp(p + ivec2(1, 0), ivec2(0), last), 0).rgb;
	vec3 d = texelFetch(TEXTURE, clamp(p + ivec2(0, 1), ivec2(0), last), 0).rgb;
	vec3 l = texelFetch(TEXTURE, clamp(p - ivec2(1, 0), ivec2(0), last), 0).rgb;
	vec3 u = texelFetch(TEXTURE, clamp(p - ivec2(0, 1), ivec2(0), last), 0).rgb;
	bool ink;
	int tone = 5;
	if (mine(c)) {
		// The player: their dark parts ink and the rest paper in any light.
		ink = c.b < 0.8;
		tone = ink ? 0 : 5;
	} else if (mine(r) || mine(d) || mine(l) || mine(u)) {
		// A rim of paper round them, so they are never lost in the dots.
		ink = false;
	} else {
		vec2 w = floor(view_origin + vec2(p) + 0.5);
		vec2 two = mod(w, 2.0);
		vec2 four = mod(w, 4.0);
		bool quarter = two == vec2(0.0);
		if (c.r < ALL) {
			ink = true;
		} else if (c.r < MOST) {
			ink = !quarter;
		} else if (c.r < HALF) {
			ink = two.x == two.y;
		} else if (c.r < QUARTER) {
			ink = quarter;
		} else if (c.r < FEW) {
			ink = four == vec2(0.0) || four == vec2(2.0);
		} else {
			ink = false;
		}
		bool edge = line(c, r) || line(c, d);
		tone = drawn(c.r, w, edge, min(c.r, min(r.r, d.r)));
		if (edge) {
			// Light on the dark, as at night, dark on the light.
			ink = c.r >= MOST;
		}
	}
	COLOR = vec4(lilac_on ? lilac(tone) : vec3(ink ? 0.0 : 1.0), 1.0);
}
