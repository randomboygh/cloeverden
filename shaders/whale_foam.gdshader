// The froth a whale leaves on the sea (WhaleFx): one flat sheet over the water about it. Where froth lies is told by a few spots
// and by the line its body cuts the surface by; what it looks like is one tile (tools/art/whales/make_foam.py): thick froth stands
// in round lumps, some pixels high, lit on top and blue at its foot, thinner froth opens into a lace that breaks up into threads.
shader_type spatial;
render_mode world_vertex_coords, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

#include "res://shaders/common.gdshaderinc"

const int SPOTS = 48;
const int NODES = 17;
// How high the thickest froth stands, in pixels.
const int HIGH = 8;
// Where froth lies: x, z (world units), how wide, how thick (0..1).
uniform vec4 spots[48];
uniform int count = 0;
// Where the body cuts the surface: x, z, half its width there (0: it does not), how thick the froth is by it.
uniform vec4 body[17];
// How far from the body its froth goes (world units).
uniform float reach = 1.0;
uniform sampler2D froth : filter_nearest;
uniform vec3 top SRGB = vec3(0.74, 0.80, 0.83);
uniform vec3 mid SRGB = vec3(0.55, 0.67, 0.76);
uniform vec3 foot SRGB = vec3(0.38, 0.54, 0.68);

varying vec3 world_pos;
// How thick the froth is by the spots, how far off the body's side this is, and how thick the body's froth is here.
varying vec3 lies;
varying float clouds;

// The tile at pixel `p` of the water, wrapped by hand.
vec2 froth_at(vec2 p) {
	return texelFetch(froth, ivec2(p) & ivec2(255), 0).rg;
}

void vertex() {
	float thick = 0.0;
	for (int i = 0; i < count; i++) {
		vec2 d = VERTEX.xz - spots[i].xy;
		float k = max(1.0 - dot(d, d) / (spots[i].z * spots[i].z), 0.0);
		thick += spots[i].w * k * k;
	}
	float off = 100.0;
	float by = 0.0;
	for (int i = 0; i < NODES - 1; i++) {
		vec4 a = body[i];
		vec4 b = body[i + 1];
		if (a.z + b.z > 0.0) {
			vec2 way = b.xy - a.xy;
			float f = clamp(dot(VERTEX.xz - a.xy, way) / max(dot(way, way), 0.0001), 0.0, 1.0);
			float d = distance(VERTEX.xz, a.xy + way * f) - mix(a.z, b.z, f);
			if (d < off) {
				off = d;
				by = mix(a.w, b.w, f);
			}
		}
	}
	lies = vec3(thick, off, by);
	world_pos = VERTEX;
	VERTEX = shear(VERTEX);
}

void fragment() {
	float edge = clamp(1.0 - max(lies.y, 0.0) / reach, 0.0, 1.0) * lies.z;
	float thick = min(lies.x + edge, 0.9);
	if (thick < 0.03) {
		discard;
	}
	vec2 at = floor(world_pos.xz * TEXELS);
	// It gathers and thins out by drifts wider than its bubbles.
	thick *= 0.62 + 0.76 * noise_at(at / 900.0 + vec2(game_time * 0.0015, 0.0));
	// From the highest a lump nearer the viewer may stand down to the water: what is seen here first.
	float shown = -1.0;
	float up = 0.0;
	vec2 here = vec2(0.0);
	for (int k = HIGH; k >= 0; k--) {
		vec2 q = floor(world_pos.xz * TEXELS - view_up * float(k));
		vec2 t = froth_at(q);
		float whole = thick * 0.92 - t.r * (1.15 - 0.3 * t.g);
		if (whole > 0.0) {
			float high = floor(min(whole * 4.0, 1.0) * smoothstep(0.15, 0.8, thick) * t.g * float(HIGH + 1));
			if (high >= float(k)) {
				shown = high - float(k);
				up = high;
				here = q;
				break;
			}
		}
	}
	if (shown < 0.0) {
		discard;
	}
	// Its top, the side of a lump that is turned to the viewer, then its foot down to the water.
	float round_off = froth_at(floor(here + view_up * 3.0)).g - froth_at(here).g;
	vec3 col = shown >= 2.0 ? foot : (shown >= 1.0 || (up > 0.0 && round_off > 0.1) ? mid : top);
	ALBEDO = col;
	// Thin froth lets the water through, by steps.
	ALPHA = up > 0.0 ? 0.95 : (thick > 0.45 ? 0.75 : (thick > 0.2 ? 0.58 : 0.4));
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	clouds = cloud_light(world_pos);
	COMPAT_COLORS
}

void light() {
	if (LIGHT_IS_DIRECTIONAL || dot(LIGHT_COLOR, LIGHT_COLOR) > 0.0) {
		vec3 lit = toon_light(NORMAL, LIGHT, LIGHT_COLOR, ATTENUATION, SPECULAR_AMOUNT, LIGHT_IS_DIRECTIONAL, clouds, light_texel(world_pos.xz),
			light_reach);
		DIFFUSE_LIGHT += LIGHT_IS_DIRECTIONAL ? compat_sun(lit, ALBEDO) : lit;
	}
}
