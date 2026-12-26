// What keeps a torch's or a fire's light off a point (light_hidden, light_blocked): the
// blocks round the lights nearest the player (light_blocks; light_spots and the layout of
// both are in common.gdshaderinc, by fog_glow, which reads light_spots alone). Split off
// common.gdshaderinc (REND-7) so a shader that lights nothing by them does not pay for the
// sampler (MAX_SAMPLERS in tools/lint.py): include it after common.gdshaderinc.

global uniform sampler2D light_blocks : filter_nearest;

// True when (x, z) inside a cell (0..1) is in the triangle of one of the corners in
// mask k (NW, NE, SE, SW; half a cell along each side, see WorldData.in_corner).
bool in_cell_corners(int k, vec2 q) {
	// By how much it is past the long side of each, of those that are there.
	vec4 past = mix(vec4(-9.0), vec4(-q.x - q.y, q.x - q.y, q.x + q.y, q.y - q.x), notEqual(ivec4(k) & ivec4(1, 2, 4, 8), ivec4(0)));
	return any(greaterThan(past, vec4(-0.5, 0.5, 1.5, 0.5)));
}

// True when the way from p0 to p1 (in cells from the map's corner) through `cell` of
// light i's map passes through what fills it: a block, under its sloping top and
// beside its cut corners, or a corner filled into an open cell.
bool light_cell_blocks(int i, ivec3 cell, vec3 p0, vec3 p1) {
	if (any(lessThan(cell, ivec3(0))) || any(greaterThanEqual(cell, ivec3(LIGHT_MAP, LIGHT_LEVELS, LIGHT_MAP)))) {
		return false;
	}
	int x = i * LIGHT_MAP + cell.x;
	int bits = int(texelFetch(light_blocks, ivec2(x, (cell.y >> 3) * LIGHT_MAP + cell.z), 0).r * 255.0 + 0.5);
	bool solid = ((bits >> (cell.y & 7)) & 1) != 0;
	int shape = int(texelFetch(light_blocks, ivec2(x, (2 + cell.y) * LIGHT_MAP + cell.z), 0).r * 255.0 + 0.5);
	if (shape == 0 || (!solid && shape < 16)) {
		return solid;
	}
	int corners = shape >> 4;
	int high = ~shape & 15;
	vec3 o = vec3(cell);
	for (int s = 1; s <= 3; s++) {
		vec3 q = mix(p0, p1, float(s) * 0.25) - o;
		bool cut = in_cell_corners(corners, q.xz);
		if (!solid) {
			if (cut) {
				return true;
			}
			continue;
		}
		// The sloping top between its corners, high or low: a curved top, level at
		// each corner (near enough the patch it is drawn as).
		vec2 f = smoothstep(0.0, 1.0, clamp(q.xz, 0.0, 1.0));
		float top = mix(mix(float(high & 1), float((high >> 1) & 1), f.x),
			mix(float((high >> 3) & 1), float((high >> 2) & 1), f.x), f.y);
		if (!cut && q.y < top) {
			return true;
		}
	}
	return false;
}

// True when something stands in the way from world point p (unsheared) to light i of
// light_spots: cell by cell along it, from a little off p to a little short of the
// light (it may hang over a block's edge).
bool light_blocked(int i, vec3 p) {
	vec4 spot = texelFetch(light_spots, ivec2(i, 0), 0);
	vec4 m = texelFetch(light_spots, ivec2(i, 1), 0);
	vec3 corner = vec3(m.x, m.z, m.y);
	vec3 b = spot.xyz / CELL - corner;
	vec3 a = p / CELL - corner;
	vec3 d = b - a;
	float len = length(d);
	if (len < 1.0) {
		return false;
	}
	a += d * (0.25 / len);
	d *= 1.0 - 0.65 / len;
	ivec3 cell = ivec3(floor(a));
	ivec3 dir = ivec3(sign(d));
	vec3 inv = 1.0 / max(abs(d), vec3(1e-6));
	vec3 fa = fract(a);
	// How far along the way it leaves the cell across each axis: never where it does not move on it.
	vec3 next = mix(mix(fa, 1.0 - fa, greaterThan(d, vec3(0.0))) * inv, vec3(2.0), equal(d, vec3(0.0)));
	float t = 0.0;
	for (int k = 0; k < 3 * LIGHT_MAP; k++) {
		float t1 = min(min(next.x, next.y), min(next.z, 1.0));
		if (light_cell_blocks(i, cell, a + d * t, a + d * t1)) {
			return true;
		}
		if (t1 >= 1.0) {
			return false;
		}
		t = t1;
		ivec3 axis = next.x <= next.y && next.x <= next.z ? ivec3(1, 0, 0) : (next.y <= next.z ? ivec3(0, 1, 0) : ivec3(0, 0, 1));
		next += inv * vec3(axis);
		cell += dir * axis;
	}
	return false;
}

// True when a torch or a fire that lights a point drawn at `at` from the way `dir`
// (both sheared, in the world's axes) has something in the way to the world point p
// whose face points along `normal` (unsheared): the light does not reach it.
bool light_hidden(vec3 at, vec3 dir, vec3 p, vec3 normal) {
	int i = light_spot(at, dir);
	return i >= 0 && light_blocked(i, p + normal * 0.025);
}
