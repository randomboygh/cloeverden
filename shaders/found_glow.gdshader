// The glow round a storage that holds what the search in the bag looks for (FoundGlow; the user's pick, 2026-12-25): a
// soft light on the picture that begins outside the dark contour every thing of voxels has (world.gdshader) and fades
// pixel by pixel. Its mesh is the strips of that contour (VoxelContour.lay) and, at both ends of each, a triangle for the
// half of the corner the outline may turn there; they are moved out of the thing as the contour's are, farther. What is
// copied from world.gdshader is held to it by tests/unit/view/shader_pairs_test.gd.
//
// Drawn as many times as it is pixels wide (a MultiMesh's instances, all in one place), a ring each from the thing's edge
// outwards, and a pixel keeps the first ring that comes to it, by a mark of its own in the stencil buffer. The strips of
// a round thing lie over one another at every step of it: added up, they made a kiln shine twice as bright as a chest.
shader_type spatial;
render_mode world_vertex_coords, unshaded, depth_draw_never, cull_disabled, shadows_disabled, blend_premul_alpha;
stencil_mode read, write, compare_not_equal, 8;

#include "res://shaders/common.gdshaderinc"

uniform vec4 color SRGB = vec4(1.0, 0.84, 0.42, 1.0);
// How many of the rings next to the thing are left as they are, for its dark contour, and how much of the light is left a
// ring farther.
uniform float inner = 1.0;
uniform float fall = 0.62;
// 1 for a storage something hides from the eye: drawn over all of it.
uniform float over_all = 0.0;

// As world.gdshader's.
const int CONTOUR_DOWN = 8;
const int CONTOUR_LOOKS = 16;
const int CONTOUR_STEPPED = 512;
// How far under the eye (world units, past the near plane) what is drawn over all is.
const float UNDER_EYE = 1.5;

// Pixels out of the thing's edge, and past the edge's end where the outline turns a corner.
varying vec2 off;
// The ring drawn: the pixels from this many out of the thing to one more.
varying flat float ring;

// As world.gdshader's.
vec2 contour_way(vec3 along, vec3 unseen, vec2 right) {
	vec2 run = shear(along).xz;
	vec2 away = shear(unseen).xz;
	vec2 o = vec2(dot(run, view_up), -dot(run, right));
	o *= o.x * dot(away, right) + o.y * dot(away, view_up) < 0.0 ? -1.0 : 1.0;
	return abs(o.y) > abs(o.x) * 0.99 ? vec2(0.0, sign(o.y)) : vec2(sign(o.x), 0.0);
}

void vertex() {
	ring = float(INSTANCE_ID);
	VERTEX = shear(VERTEX);
	// Which strips are shown in this view, and which way out of the thing each goes: as world.gdshader's contour.
	int word = int(UV2.y + 0.5);
	bool foot = (word & CONTOUR_DOWN) != 0;
	float way = float(word & 7) * PI * 0.25;
	vec3 seen = normalize(NORMAL);
	vec3 unseen = normalize(mat3(MODEL_MATRIX) * (foot ? vec3(0.0, -1.0, 0.0) : vec3(sin(way), 0.0, -cos(way))));
	vec2 right = vec2(-view_up.y, view_up.x);
	vec3 to_eye = vec3(0.0, 1.0, 0.0) - vec3(view_up.x, 0.0, view_up.y) * (view_slope / view_squash);
	bool top = seen.y > 0.5;
	vec2 over = top ? unseen.xz : -seen.xz;
	float look = clamp(round(atan(dot(over, right), dot(over, view_up)) / (PI * 0.25)), top ? -2.0 : -1.0, top ? 2.0 : 1.0);
	bool shown = view_slope > 0.01 && aod_flat <= 0.0 && (word & (CONTOUR_LOOKS << int(look + 2.5))) != 0
		&& dot(seen, to_eye) > 0.02 && dot(unseen, to_eye) < 0.02;
	shown = shown && ((word & CONTOUR_STEPPED) == 0 || (foot ? view_slope < 1.01 : view_slope > 0.99));
	vec3 along = cross(seen, unseen);
	vec3 end = along * UV.y;
	bool on = dot(end, to_eye) > 0.02;
	vec2 o = vec2(0.0);
	vec2 next = vec2(0.0);
	for (int k = 0; k < 2; k++) {
		o = next;
		next = contour_way(k == 0 ? along : (on ? seen : unseen), k == 0 || on ? unseen : end, right);
	}
	// COLOR.g 1: a corner's triangle, with COLOR.r 1 on its vertex past the edge's end.
	bool corner = COLOR.g > 0.5;
	if (!shown || corner && next == o) {
		VERTEX = vec3(0.0);
		off = vec2(0.0);
	} else {
		off = vec2(UV.x > 0.5 ? ring + 1.0 : (corner ? 0.0 : ring), COLOR.r > 0.5 ? ring + 1.0 : 0.0);
		vec2 to = (right * o.x + view_up * o.y) * off.x + (right * next.x + view_up * next.y) * off.y;
		VERTEX.xz += to / TEXELS;
		// The view is a straight look down on the sheared world, so a higher point is only nearer the eye: over what
		// stands flush beside the thing, the wall behind it and the ground before its foot.
		float rise = max(dot(to, view_up), 0.0);
		VERTEX.y += ((rise + 0.5) / max(view_slope, 0.3) + 0.15 + (foot ? 0.0 : 1.0)) / TEXELS;
		if (over_all > 0.5) {
			VERTEX.y = CAMERA_POSITION_WORLD.y - UNDER_EYE;
		}
	}
}

void fragment() {
	float from_edge = length(off);
	if (from_edge < ring || from_edge > ring + 1.0) {
		discard;
	}
	float a = ring < inner ? 0.0 : color.a * pow(fall, ring - inner);
	ALBEDO = color.rgb;
	COMPAT_ALBEDO
	ALBEDO *= a;
	ALPHA = a;
}
