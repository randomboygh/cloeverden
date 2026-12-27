// The lilac palette's six tones (the user's picture 2026-12-27), 0 the darkest: the palette of grade.gdshader and the ink
// drawing of lcd_ink.gdshader.
vec3 lilac(int i) {
	// Local, not global: Godot 4.5 leaks a global const array's initializer on each parse.
	const vec3 LILAC[6] = vec3[](vec3(0.016, 0.016, 0.047), vec3(0.290, 0.141, 0.863), vec3(0.494, 0.424, 0.949),
		vec3(0.659, 0.557, 0.980), vec3(0.820, 0.686, 0.996), vec3(0.988, 0.890, 0.784));
	return LILAC[i];
}
