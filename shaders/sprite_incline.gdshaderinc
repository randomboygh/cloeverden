// How much nearer the camera than its feet's middle a beast's picture is drawn over ground that rises under its length
// (Incline, PixelView.incline_sprite): at its middle and at each end of the picture, straight between them. Packed into the
// first two numbers of the sprite's z axis, which the flat quad does not use, in steps of 1/16 of a world unit (an instance
// uniform reads as 0 in the web build).

// The lift at a corner `across` world units right of the foot on the screen, for a sprite of matrix `m`.
float incline_lift(mat4 m, float across) {
	vec2 told = m[2].xy;
	if (told == vec2(0.0)) {
		return 0.0;
	}
	float first = floor(told.x * 65536.0 + 0.5);
	float left = floor(first / 64.0);
	float middle = first - left * 64.0;
	float right = floor(told.y * 1024.0 + 0.5);
	return (abs(across) < 0.02 ? middle : (across > 0.0 ? right : left)) / 16.0;
}
