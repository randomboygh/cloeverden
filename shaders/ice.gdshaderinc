// The holes cut in the ice of frozen water and the ice a fire thaws round it (IceView,
// the user's ask of 2026-11-15): included after common.gdshaderinc by water.gdshader and
// sprite_water.gdshader (the fish under the ice), which IceView gives the same values.

// The holes near the view: xy the middle (world units), z 1 for an open one, 0.5 for one
// with a crust over it, 0 for none; w 1 for a hole with another beside it (IceView), torn
// as one with them: thin ice given way under the feet (Ice.break_at), not a round hole cut.
uniform vec4 ice_holes[12];
// Fires burning on or by the ice: xy where (world units), z how far round the frost and
// snow are melted off (world units), 0 for none.
uniform vec4 ice_thaw[4];

// The radius of a hole, and the ring of broken ice round it, in world units.
const float ICE_HOLE_R = 0.2;
const float ICE_RIM = 0.06;
// A torn hole: its column's square with rounded corners (ICE_TORN_ROUND), reaching
// ICE_TORN_OUT past it, its edge torn by a noise of ICE_TORN_RAG: the squares of the
// columns beside it run together into one ragged hole (the user 2026-12-04: one torn
// hole, not several round ones).
const float ICE_TORN_ROUND = 0.15;
const float ICE_TORN_OUT = 0.15;
const float ICE_TORN_RAG = 0.24;

// What of a hole is at `xz`: 1 its open water, 0.5 its crust, 0.25 its rim of broken ice
// (and the floes of it in a torn hole), 0 none.
float ice_hole(vec2 xz) {
	float out_k = 0.0;
	// The torn edge, the same for every torn hole so the ones beside each other join.
	vec2 t = floor(xz * TEXELS);
	float rag = ICE_TORN_OUT + (texture(cloud_noise, t / TEXELS / 0.8 + 0.23).r - 0.5) * ICE_TORN_RAG
		+ (texture(cloud_noise, t / TEXELS * 2.2 + 0.71).r - 0.5) * 0.12 + (hash12(t + 3.0) - 0.5) * 0.04;
	float torn = 0.0;
	for (int i = 0; i < 12; i++) {
		vec4 h = ice_holes[i];
		if (h.z <= 0.0) {
			continue;
		}
		if (h.w > 0.5) {
			vec2 d = abs(xz - h.xy) - (CELL * 0.5 - ICE_TORN_ROUND);
			float e = length(max(d, 0.0)) - ICE_TORN_ROUND - rag;
			if (e < 0.0) {
				torn = h.z;
			} else if (e < ICE_RIM) {
				out_k = 0.25;
			}
			continue;
		}
		float d = length(xz - h.xy);
		if (d < ICE_HOLE_R) {
			return h.z;
		}
		if (d < ICE_HOLE_R + ICE_RIM) {
			out_k = 0.25;
		}
	}
	if (torn > 0.0) {
		// Broken floes adrift in the open water of a torn hole, none in its crust.
		float floe = texture(cloud_noise, t / TEXELS * 2.7 + 0.61).r;
		return torn > 0.75 && floe > 0.62 ? 0.25 : torn;
	}
	return out_k;
}

// 1 where the ice at `xz` is clear and dark, the water under it seen: patches of it
// (about a fifth of the ice), and round a fire the heat thawed the frost off.
float ice_clear(vec2 xz) {
	vec2 t = floor(xz * TEXELS) / TEXELS;
	float clear = step(0.78, ground_patch(t, 41.0));
	for (int i = 0; i < 4; i++) {
		vec4 f = ice_thaw[i];
		if (f.z > 0.0 && length(t - f.xy) < f.z * (0.92 + 0.16 * hash12(floor(xz * TEXELS)))) {
			clear = 1.0;
		}
	}
	return clear;
}
