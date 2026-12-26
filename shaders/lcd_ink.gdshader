// The first pass of the LCD looks (Crt.LCD): the 3D view's small picture, drawn in flat tones (lcd_look in
// common.gdshaderinc: red how light, green and blue which thing), made black ink and white paper a pixel at a time. Lines
// where one thing meets another, dots by the tone; lcd.gdshader paints it on the screen.
shader_type canvas_item;

// The world pixel at the top left of the picture, so the dots stay on the ground as the view moves.
uniform vec2 view_origin = vec2(0.0);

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

bool mine(vec3 c) {
	return c.g > 0.97 && c.b > 0.5;
}

// Whether a line runs between a pixel and its neighbour: they are two things, and not one inked and the other paper,
// whose edge shows without it.
bool line(vec3 a, vec3 b) {
	vec2 d = abs(a.gb - b.gb);
	return max(d.x, d.y) > PART && (a.r < ALL) == (b.r < ALL) && max(a.r, b.r) > UNSEEN;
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
	if (mine(c)) {
		// The player: their dark parts ink and the rest paper in any light.
		ink = c.b < 0.8;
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
		if (line(c, r) || line(c, d)) {
			// Light on the dark, as at night, dark on the light.
			ink = c.r >= MOST;
		}
	}
	COLOR = vec4(vec3(ink ? 0.0 : 1.0), 1.0);
}
