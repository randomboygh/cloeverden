// The view in layers' section through the rock (solid_at, layer_fills) and the things of the
// player's room it leaves whole (layer_keeps_thing, layer_keeps_light): which cells round the player are solid
// (solid_map). Split off common.gdshaderinc (REND-7) so a shader that draws neither does not
// pay for the sampler (MAX_SAMPLERS in tools/lint.py): include it after common.gdshaderinc.
// layer_alpha and cut_hides stay there.

// The cells round the player that are solid (see SolidMap): one texel per column of a
// SolidMap.SIZE square from solid_origin.xz, 32 bits for the levels from solid_origin.y,
// eight in each of r, g, b, a.
global uniform sampler2D solid_map : filter_nearest;
global uniform vec3 solid_origin;

// Whether the cell `c` (whole cells) is solid by solid_map; true outside it.
bool solid_cell(vec3 c) {
	c -= solid_origin;
	if (any(lessThan(c, vec3(0.0))) || any(greaterThanEqual(c, vec3(64.0, 32.0, 64.0)))) {
		return true;
	}
	vec4 t = texelFetch(solid_map, ivec2(c.xz), 0);
	int lv = int(c.y);
	float byte = lv < 8 ? t.r : (lv < 16 ? t.g : (lv < 24 ? t.b : t.a));
	return ((int(byte * 255.0 + 0.5) >> (lv & 7)) & 1) != 0;
}

// Whether the cell holding `p` is solid.
bool solid_at(vec3 p) {
	return solid_cell(floor(p / CELL));
}

// The most cells the view in layers looks through behind a face it leaves out (from
// the top of solid_map at most: about two a level down to the player and on).
const int LAYER_FILL_STEPS = 48;
// Shorter than this (world units, about half a pixel) the line through an open cell
// only grazes its corner (see layer_fills).
const float LAYER_GRAZE = 0.03;

// In the view in layers, whether the texel (`dither`: its bayer4) of a face the layers leave out, at
// `p` a hair inside its solid cell, is to be drawn as the rock's section instead: the
// line of sight goes on through solid cells the layers leave out at this texel too
// (solid_map) until it comes to a solid cell they keep, which has no face there, so
// the background would show. Where it comes to an open cell first, what lies beyond
// shows, and the face goes. `beside`: `p` is in the cell next to the one asked about, which is to be such a cell itself,
// solid and left out at some texels.
bool layer_fills(vec3 p, float dither, bool beside) {
	vec3 way = -toward_camera();
	vec3 own = floor(p / CELL);
	// Above solid_map all counts as solid and left out: start where the line comes into it.
	float top = (solid_origin.y + 32.0) * CELL;
	if (p.y > top) {
		p += way * ((p.y - top) / -way.y + 0.001);
	}
	vec3 c = floor(p / CELL);
	vec3 step_by = sign(way);
	// Along an axis the line hardly moves on it never comes to a next cell.
	bvec3 still = lessThan(abs(way), vec3(1e-5));
	vec3 safe = mix(way, vec3(1e-5), still);
	vec3 delta = abs(CELL / safe);
	vec3 next = mix(((c + max(step_by, vec3(0.0))) * CELL - p) / safe, vec3(1e9), still);
	for (int i = -1; i < LAYER_FILL_STEPS; i++) {
		if (i < 0 && !beside) {
			continue;
		}
		// Where the line comes into this cell.
		float in_at = min(next.x, min(next.y, next.z));
		if (i >= 0) {
			vec3 axis = next.x < next.y && next.x < next.z ? vec3(1.0, 0.0, 0.0) : (next.y < next.z ? vec3(0.0, 1.0, 0.0) : vec3(0.0, 0.0, 1.0));
			next += delta * axis;
			c += step_by * axis;
		}
		// The cell the line comes to, or first (-1) the one beside itself.
		vec3 at = i < 0 ? own : c;
		bool solid = solid_cell(at);
		float share = layer_alpha(at);
		if (i < 0) {
			if (!solid || share >= 1.0) {
				return false;
			}
			continue;
		}
		if (!solid) {
			// Only grazing an open cell's corner (in a diagonal view the lines of a row
			// of pixels run within a hair of the corners of a diagonal rock face): what
			// lies beyond has no face on this line either, so it goes on.
			if (min(next.x, min(next.y, next.z)) - in_at > LAYER_GRAZE) {
				return false;
			}
			continue;
		}
		if (dither < share) {
			return true;
		}
	}
	return true;
}

// The most levels a thing's column is looked down for a floor (layer_room).
const int LAYER_ROOM_STEPS = 24;

// Whether the cell `c` (whole cells) is over the player's own floor in the view in layers: nothing solid under it
// down to the line the layers start at. A storey up has its floor there.
bool layer_room(vec3 c) {
	float line = layer_view.z + layer_line;
	for (int i = 0; i < LAYER_ROOM_STEPS; i++) {
		c.y -= 1.0;
		if (c.y < line - 0.5) {
			return true;
		}
		if (solid_cell(c)) {
			return false;
		}
	}
	return false;
}

// Whether a thing (what is set down or hung, no part of the rock or a building) of the cell `c` (whole cells) is drawn
// whole where the layers thin out its cell. The layers count a wall's face as the wall's own cell, but what hangs on it
// as the open cell before it, a slice nearer: a mirror or a lamp lost its top while the wall behind it stayed. So a
// thing in the player's room that is not in front of them stays; one on a storey up goes with its floor.
bool layer_keeps_thing(vec3 c) {
	return layer_room(c) && layer_front(c) < 0.5;
}

// The same for a light at `p`. It stays in front of them too, hung from a ceiling the layers left out: drawn in part it
// was scraps. Higher than an ordinary room it must be under a roof, and not over a storey above the player (a torch
// outside an upper storey's wall).
bool layer_keeps_light(vec3 p) {
	vec3 c = floor(p / CELL);
	bool near = layer_front(c) < 0.5 || c.y < layer_view.z + layer_line + 1.5;
	// Of its own column, then of the player's at its height: whether it is over the player's floor, and under a roof.
	bool room = false;
	bool under = false;
	for (int k = 0; k < 2; k++) {
		room = layer_room(k == 0 ? c : vec3(layer_view.y, c.y, layer_view.w));
		under = roofed(k == 0 ? p.xz : (layer_view.yw + 0.5) * CELL, p.y);
		if (k == 0 && (near || !room || !under)) {
			return room && (near || under);
		}
	}
	return room || !under;
}
