// A picture out of focus: each point is what the picture has within some pixels round it, weighed by how solid that is.
// For what flies high over the ground (sprite_soft.gdshader, flock_shade.gdshader).

// By how many pixels each side the quad is larger than the frame drawn on it: no blur goes farther.
const float SOFT_REACH = 6.0;

// The frame `frame` (its place in the picture `sheet` and its size there, the size negative along x for a mirrored one) of
// `size` pixels at `at` (0..1 over the frame, past it on the quad's margin), out of focus by `by` pixels: the colour and how
// solid it is.
vec4 soft_frame(sampler2D sheet, vec4 frame, vec2 size, vec2 at, float by) {
	// Where round the point the picture is looked at, in shares of `by`: points spread evenly over a disc.
	const vec2 disc[16] = vec2[](
		vec2(0.177, 0.0), vec2(-0.226, 0.207), vec2(0.035, -0.394), vec2(0.285, 0.371),
		vec2(-0.522, -0.092), vec2(0.495, -0.315), vec2(-0.165, 0.616), vec2(-0.316, -0.608),
		vec2(0.685, 0.25), vec2(-0.712, 0.294), vec2(0.343, -0.734), vec2(0.254, 0.809),
		vec2(-0.765, -0.443), vec2(0.897, -0.197), vec2(-0.548, 0.779), vec2(-0.126, -0.976));
	vec4 sum = vec4(0.0);
	for (int i = 0; i < 16; i++) {
		vec2 p = at + disc[i] * by / size;
		vec2 in_frame = step(vec2(0.0), p) * step(p, vec2(1.0));
		vec4 c = textureLod(sheet, frame.xy + clamp(p, 0.0, 1.0) * frame.zw, 0.0);
		c.a *= in_frame.x * in_frame.y;
		sum += vec4(c.rgb * c.a, c.a);
	}
	return vec4(sum.rgb / max(sum.a, 0.001), sum.a / 16.0);
}
