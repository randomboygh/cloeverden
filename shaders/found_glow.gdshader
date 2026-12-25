// The glow round a storage that holds what the search in the bag looks for (FoundGlow; the user's pick, 2026-12-25): a
// soft light on the picture that begins outside the dark contour every thing of voxels has (world.gdshader) and fades
// pixel by pixel. Its mesh is the strips of that contour (VoxelContour.lay) and, at both ends of each, a triangle for the
// half of the corner the outline may turn there; their outer corners are moved out of the thing as the contour's are,
// farther. What is copied from world.gdshader is held to it by tests/unit/shader_pairs_test.gd.
shader_type spatial;
render_mode world_vertex_coords, unshaded, depth_draw_never, cull_disabled, shadows_disabled, blend_premul_alpha;

#include "res://shaders/common.gdshaderinc"

uniform vec4 color SRGB = vec4(1.0, 0.84, 0.42, 1.0);
// From how many pixels of the picture out of the thing to how many it goes, and how much of it is left a pixel farther.
uniform float inner = 1.0;
uniform float outer = 6.0;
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

// As world.gdshader's.
vec2 contour_way(vec3 along, vec3 unseen, vec2 right) {
	vec2 run = shear(along).xz;
	vec2 away = shear(unseen).xz;
	vec2 o = vec2(dot(run, view_up), -dot(run, right));
	o *= o.x * dot(away, right) + o.y * dot(away, view_up) < 0.0 ? -1.0 : 1.0;
	return abs(o.y) > abs(o.x) * 0.99 ? vec2(0.0, sign(o.y)) : vec2(sign(o.x), 0.0);
}

void vertex() {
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
	vec2 o = contour_way(along, unseen, right);
	vec3 end = along * UV.y;
	vec2 next = dot(end, to_eye) > 0.02 ? contour_way(seen, unseen, right) : contour_way(unseen, end, right);
	// COLOR.g 1: a corner's triangle, with COLOR.r 1 on its vertex past the edge's end.
	bool corner = COLOR.g > 0.5;
	if (!shown || corner && next == o) {
		VERTEX = vec3(0.0);
		off = vec2(0.0);
	} else {
		off = vec2(UV.x > 0.5 ? outer : (corner ? 0.0 : inner), COLOR.r > 0.5 ? outer : 0.0);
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
	if (off.x < inner || from_edge > outer + 0.3) {
		discard;
	}
	float a = color.a * pow(fall, floor(from_edge - inner + 0.01));
	ALBEDO = color.rgb * a;
	ALPHA = a;
	COMPAT_ALBEDO
}
