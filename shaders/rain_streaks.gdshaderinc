// The streaks of the rain drawn over the picture, in its own pixels: a front of rain (rain_wall.gdshader) and the edges a storm
// blurs (grade.gdshader).

// A number 0..1 of the whole numbers `p`. (Of whole numbers all through: one made with fract() stood in rows from column to column.)
float rain_hash(vec2 p) {
	uint h = uint(int(p.x)) * 73856093u ^ uint(int(p.y)) * 19349663u;
	h = (h ^ (h >> 13u)) * 1274126177u;
	return float((h >> 16u) & 1023u) / 1023.0;
}

// Whether a streak of layer `n` crosses pixel `px` at the second `now`: they fall along `way` (of length 1), `speed` pixels a second, one
// drop `tall` pixels long to `gap` pixels of a column, in a share `share` of the places.
float rain_streak(vec2 px, vec2 way, float now, float speed, float n, float gap, float tall, float share) {
	float column = floor(dot(px, vec2(way.y, -way.x)));
	float own = rain_hash(vec2(column, n * 17.0));
	float v = (dot(px, way) - now * speed * (0.85 + 0.3 * own)) / gap + own * 31.0;
	float cell = floor(v);
	return step(rain_hash(vec2(column + n * 91.0, mod(cell, 512.0))), share) * step(fract(v) * gap, tall);
}

// How much of a drop nearer the lens (NearFall) crosses pixel `px`, 0..1: soft at its sides and thinning out up its trail, `wide`
// pixels wide; the rest as in rain_streak.
float rain_near(vec2 px, vec2 way, float now, float speed, float n, float wide, float gap, float tall, float share) {
	float across = dot(px, vec2(way.y, -way.x)) / wide + n * 0.37;
	float column = floor(across);
	float own = rain_hash(vec2(column, n * 23.0));
	float v = (dot(px, way) - now * speed * (0.85 + 0.3 * own)) / gap + own * 31.0;
	float up = fract(v) * gap / tall;
	return step(rain_hash(vec2(column + n * 57.0, mod(floor(v), 512.0))), share) * smoothstep(0.0, 0.8, 1.0 - abs(fract(across) * 2.0 - 1.0))
			* smoothstep(0.0, 0.75, up) * smoothstep(1.0, 0.93, up);
}
