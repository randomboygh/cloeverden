// The light a sky lantern throws on the ground, the steps of the land and the water under it (SkyLanternView), added to what
// is drawn there: the faces of the columns round it once more. No lamp is asked for it, so it costs only the points it
// lights, however many lanterns fly, and it is steady. On water it lies longer towards the viewer, as a reflection does.
shader_type spatial;
render_mode world_vertex_coords, unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled;

#include "res://shaders/common.gdshaderinc"

// The lantern's place over the ground (world units), and how far its light reaches there.
uniform vec3 center;
uniform float reach = 3.0;
// Its colour, as strong as it is now.
uniform vec3 light = vec3(0.0);
// The way from the world to the viewer along the ground (PixelView.up turned round).
uniform vec2 viewer_way = vec2(0.0, 1.0);
// The light fades in this many dithered steps.
const float STEPS = 12.0;
// How high over the ground it is taken in depth: over the grass and the feet (KiteView.GRASS_OVER).
const float LIFT = 0.3;

varying vec3 world_pos;

void vertex() {
	world_pos = VERTEX;
	VERTEX = shear(VERTEX);
	// After the shear the height changes only the depth: the same place on the screen.
	VERTEX.y += LIFT;
}

void fragment() {
	if (aod_flat > 0.0 || above_cut(world_pos)) {
		discard;
	}
	vec2 texel = floor(grid_plane(world_pos) * TEXELS);
	vec3 off = world_pos - center;
	float far = length(vec3(off.xz, off.y * 0.6)) / reach;
	float k = pow(clamp(1.0 - far, 0.0, 1.0), 1.4);
	if (UV.x > 0.5) {
		// The water: little of it but the lantern's own reflection, swaying slowly.
		float along = dot(off.xz, viewer_way);
		float row = floor(along * TEXELS * 0.5);
		float side = dot(off.xz, vec2(-viewer_way.y, viewer_way.x)) + 0.07 * sin(row * 1.3 + game_time * 0.9);
		float streak = clamp(1.0 - abs(side) / 0.34, 0.0, 1.0) * smoothstep(-0.35, 0.1, along) * (1.0 - smoothstep(0.4, reach, along));
		k = k * 0.45 + streak * 1.3;
	}
	float v = k * STEPS;
	k = (floor(v) + step(bayer4(texel), fract(v))) / STEPS;
	if (k <= 0.0) {
		discard;
	}
	// The ground's own grain shows in it.
	ALBEDO = light * k * (0.8 + 0.4 * hash12(floor(world_pos.xz * TEXELS) + floor(world_pos.y * TEXELS)));
}
