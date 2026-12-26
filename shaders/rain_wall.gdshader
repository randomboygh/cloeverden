// The front of a downpour coming over the land with the wind (RainWall): the shafts of rain as they stand over the ground
// behind the front's line, thickest right behind it, the spray along its foot, the first drops ahead of it and the wet
// ground under it. One rectangle over the 3D view, in the view's own pixels, drawn only while a front crosses it.
shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;

// A pixel (x, y, 1) times this: how far ahead of the front's line the ground there lies along the wind (world units, below 0
// behind it), and where it lies along the line.
uniform vec3 ahead_of = vec3(0.0);
uniform vec3 along_of = vec3(0.0);
// Where the line is along the wind, for what stays with the ground.
uniform float place = 0.0;
// How much farther ahead lies what stands a world unit over the ground and shows at the same pixel.
uniform float lifted = 0.0;
// The way the drops fall on the picture, and how many pixels a second.
uniform vec2 falls = vec2(0.0, 1.0);
uniform float pace = 200.0;
uniform float time = 0.0;
// How lit the sky is, how thick all of it, and how much of the wet ground is still to be drawn here (the ground's own wet
// comes for the whole view at once).
uniform float light = 1.0;
uniform float amount = 1.0;
uniform float damp = 1.0;

// How high the shafts are seen (world units), how far behind the line the thick of them reaches, what is left farther back.
const float HIGH = 9.0;
const float THICK = 4.5;
const float REST = 0.3;
const int STEPS = 5;

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1130));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x * 7.13 + p.y * 3.7);
}

float smooth_noise(float x) {
	float i = floor(x);
	float f = x - i;
	return mix(hash(vec2(i, 7.0)), hash(vec2(i + 1.0, 7.0)), f * f * (3.0 - 2.0 * f));
}

// Whether a streak of the layer `n` crosses pixel `px`: columns `wide` pixels wide, one drop to `gap` pixels of a column.
float streak(vec2 px, float n, float gap, float tall, float share) {
	float column = floor(dot(px, vec2(falls.y, -falls.x)));
	float own = hash(vec2(column, n * 17.0));
	float v = (dot(px, falls) - time * pace * (0.85 + 0.3 * own)) / gap + own * 31.0;
	float cell = floor(v);
	return step(hash(vec2(column + n * 91.0, mod(cell, 512.0))), share) * step(fract(v) * gap, tall);
}

void fragment() {
	vec2 px = floor(FRAGCOORD.xy) + 0.5;
	float ahead = dot(ahead_of, vec3(px, 1.0));
	float along = dot(along_of, vec3(px, 1.0));
	// The line is ragged, and its rags travel.
	float rag = (smooth_noise(along * 0.55 + time * 0.25) - 0.5) * 2.0 + (smooth_noise(along * 1.9 - time * 0.6) - 0.5) * 0.7;
	float foot = ahead + rag;
	float mass = 0.0;
	for (int i = 0; i < STEPS; i++) {
		float d = -(foot + lifted * HIGH * (float(i) + 0.5) / float(STEPS));
		mass += smoothstep(0.0, 0.7, d) * (REST + (1.0 - REST) * exp(-max(d - 0.7, 0.0) / THICK));
	}
	mass *= amount / float(STEPS);

	// The ground: wet behind the line, single drops ahead of it.
	vec2 texel = floor(vec2(ahead + place, along) * 8.0);
	float drop = hash(mod(texel, 1024.0));
	float wet = step(0.0, -foot) + step(foot, 3.5) * step(drop, 0.3 * (1.0 - foot / 3.5) * (1.0 - foot / 3.5)) * step(0.0, foot);
	// The cloud it falls from darkens the land a little before it comes.
	float dark = max(0.24 * wet * damp, 0.17 * damp * (1.0 - smoothstep(0.0, 9.0, foot)));

	// The veil of the shafts, in steps as the rest of the picture, uneven across them.
	float bands = 0.75 + 0.5 * smooth_noise(dot(px, vec2(falls.y, -falls.x)) * 0.06 + time * 0.8);
	float veil = clamp(mass * 0.76 * bands, 0.0, 0.8);
	float spray = smoothstep(-1.6, -0.3, foot) * (1.0 - smoothstep(-0.1, 0.5, foot)) * amount;
	veil = max(veil, spray * 0.42);

	float line = streak(px, 1.0, 26.0, 9.0, 0.75 * mass);
	line = max(line, 0.75 * streak(px, 2.0, 17.0, 5.0, 0.8 * mass));
	// Drops breaking on the ground along the foot.
	float splash = step(hash(vec2(floor(px.x * 0.5) + floor(time * 11.0) * 37.0, floor(px.y))), spray * 0.16);

	vec3 grey = vec3(0.50, 0.56, 0.63) * light;
	vec3 white = vec3(0.80, 0.88, 0.97) * light;
	vec3 rgb = grey * veil;
	float a = 1.0 - (1.0 - dark) * (1.0 - veil);
	float lit = max(line * 0.55, splash * 0.8);
	rgb = mix(rgb, white, lit);
	a = mix(a, 1.0, lit);
	COLOR = vec4(rgb, a);
}
