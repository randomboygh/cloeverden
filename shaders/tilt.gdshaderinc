// The tilt shift (the setting «Tilt shift», src/client/view/camera/tilt_shift.gd): how much the picture is blurred at its
// height, shared by the blur's own passes, the scaling up and the grade.

// x the blur's reach at the top and the bottom edge (its sigma, in the picture's pixels, 0 off), y how far from the
// middle, 0..1 of the way to an edge, the picture stays sharp, z where the blur is whole, w 1 where the blurred
// pixels melt together on the screen (0 under a palette or big pixels, which keep theirs).
uniform vec4 tilt = vec4(0.0);

// The blur's sigma at the picture's height `y` (0..1), in the picture's pixels.
float tilt_sigma(float y) {
	return tilt.x * smoothstep(tilt.y, tilt.z, abs(y - 0.5) * 2.0);
}

// Where to read the picture through a linear filter, so its pixels stay square where it is sharp and melt together
// as it blurs, in one tap.
vec2 tilt_uv(vec2 uv, vec2 texel) {
	float melt = clamp(tilt_sigma(uv.y) * tilt.w, 0.001, 1.0);
	vec2 p = uv / texel - 0.5;
	vec2 base = floor(p);
	return (base + 0.5 + clamp((p - base - 0.5) / melt + 0.5, 0.0, 1.0)) * texel;
}
