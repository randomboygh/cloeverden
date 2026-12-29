// A whale in the sea (WhaleModel): one mesh bent along its spine, so its whole body moves, from the head to the flukes.
// The spine is given in the world, a node each STEP pixels from the snout to the tail; every ring of the body stands across it.
// The flippers turn about their shoulders and bend at the wrist, the flukes give at their tips. What is over the water is
// drawn whole; what is under it takes the water's colour, step by step, and is lost in the deep. Drawn after the water, as
// sprite_water.gdshader.
// VERTEX: x to its right, y up, z from the snout to the tail, in pixels from the spine. UV: the skin's point. UV2: a flipper's x from the shoulder to the tip
// (0..1) and whose side it is (y: 1 its right, -1 its left; 0 the body, 2 the flukes, with x from the tail's middle to a tip).
shader_type spatial;
render_mode world_vertex_coords, blend_mix, depth_draw_always, cull_back, shadows_disabled;

#include "res://shaders/common.gdshaderinc"

const int NODES = 17;
// The spine (world units) from the snout to the tail and how far the body is rolled there (radians, w).
uniform vec4 spine[17];
// Its length in pixels, and how large it is drawn (a calf less).
uniform float length_px = 100.0;
uniform float size = 1.0;
// The way it goes over the sea (x, z), a unit long.
uniform vec2 way = vec2(1.0, 0.0);
// Its flippers, right and left: how far each is raised (radians, down below 0) and swept back.
uniform vec4 flippers = vec4(-0.5, 0.6, -0.5, 0.6);
// Where the shoulders are (pixels: aside, up, from the snout).
uniform vec3 shoulder = vec3(9.0, -6.0, 29.0);
// How far the flukes are pitched against the tail, and how far their tips lag (pixels).
uniform vec2 fluke = vec2(0.0, 0.0);
uniform float fluke_at = 94.0;
// Its skin (WhaleModel.SKINS).
uniform sampler2D skin : filter_nearest_mipmap SRGB_HINT;
uniform float water_line = 0.0;
uniform vec3 shallow SRGB = vec3(0.36, 0.62, 0.6);
uniform vec3 deep SRGB = vec3(0.13, 0.29, 0.42);
uniform vec3 foam SRGB = vec3(0.85, 0.93, 0.92);
// How deep it is still seen (world units).
uniform float seen = 4.4;

varying vec3 world_pos;
varying vec3 turned;
varying vec2 light_xz;
varying float clouds;

vec4 node(float at) {
	float k = clamp(at / length_px, 0.0, 1.0) * float(NODES - 1);
	int i = min(int(k), NODES - 2);
	float f = k - float(i);
	vec4 a = spine[max(i - 1, 0)];
	vec4 b = spine[i];
	vec4 c = spine[i + 1];
	vec4 d = spine[min(i + 2, NODES - 1)];
	return 0.5 * (2.0 * b + (c - a) * f + (2.0 * a - 5.0 * b + 4.0 * c - d) * f * f + (3.0 * b - a - 3.0 * c + d) * f * f * f);
}

vec2 spin(vec2 v, float a) {
	return vec2(v.x * cos(a) - v.y * sin(a), v.x * sin(a) + v.y * cos(a));
}

void vertex() {
	vec3 v = VERTEX;
	vec3 n = NORMAL;
	if (UV2.y == 2.0) {
		v.y += fluke.y * UV2.x * UV2.x;
		v.yz = spin(v.yz - vec2(0.0, fluke_at), fluke.x) + vec2(0.0, fluke_at);
		n.yz = spin(n.yz, fluke.x);
	} else if (UV2.y != 0.0) {
		vec2 f = UV2.y > 0.0 ? flippers.xy : flippers.zw;
		vec3 root = vec3(shoulder.x * UV2.y, shoulder.yz);
		vec3 q = v - root;
		q.x *= UV2.y;
		n.x *= UV2.y;
		// The wrist bends on as the arm does, a little behind it.
		float bend = smoothstep(0.35, 1.0, UV2.x) * f.x * 0.5;
		q.xy = spin(q.xy, f.x + bend);
		n.xy = spin(n.xy, f.x + bend);
		q.xz = spin(q.xz, f.y * (0.8 + 0.4 * UV2.x));
		n.xz = spin(n.xz, f.y);
		q.x *= UV2.y;
		n.x *= UV2.y;
		v = root + q;
	}
	vec4 at = node(v.z);
	vec3 ahead = normalize(node(v.z - 2.5).xyz - node(v.z + 2.5).xyz);
	vec3 right = vec3(-way.y, 0.0, way.x);
	right = normalize(right - ahead * dot(right, ahead));
	vec3 up = cross(right, ahead);
	vec2 r = vec2(cos(at.w), sin(at.w));
	vec3 side = right * r.x + up * r.y;
	up = up * r.x - right * r.y;
	// Past the last node (the flukes) it goes straight on.
	vec3 p = at.xyz + (side * v.x + up * v.y - ahead * max(v.z - length_px, 0.0)) * (size / TEXELS);
	turned = normalize(side * n.x + up * n.y - ahead * n.z);
	world_pos = p;
	VERTEX = shear(p);
	// What is under the water lies right under its surface, in depth only: the sea is shallower than a whale is high.
	if (p.y < water_line) {
		VERTEX.y = water_line - 0.03 - min((water_line - p.y) * 0.004, 0.4);
	}
	light_xz = VERTEX.xz;
	NORMAL = turned;
}

void fragment() {
	vec2 texel = light_texel(light_xz);
	float dither = bayer4(texel);
	vec3 col = texture(skin, UV).rgb;
	float under = water_line - world_pos.y;
	float alpha = 1.0;
	vec3 n = normalize(turned);
	// The wet back glints where it turns to the sky.
	if (under <= 0.0) {
		// Toward the eye: what turns away from it is the outline.
		vec3 eye = normalize(vec3(-view_up.x * view_slope, 1.0, -view_up.y * view_slope));
		float face = dot(n, eye);
		col *= face < 0.3 ? 0.62 : 1.0;
		// Foam where the water breaks on it, none over a back that only just comes out.
		if (under > -1.0 / TEXELS && n.y < 0.8) {
			col = mix(col, foam, step(dither, 0.6));
		}
	} else {
		float k = clamp(floor(under / seen * 8.0 + dither) / 8.0, 0.0, 1.0);
		// Through the water its white shines green; its dark back goes over into the deep's own shade, darker than the
		// water round it, so the whole of it is seen as a shadow long before it comes up.
		vec3 shade = mix(shallow, deep, clamp(0.3 + k, 0.0, 1.0)) * mix(0.62, 0.5, k);
		float light_part = dot(col, vec3(0.333));
		col = mix(col * vec3(0.42, 0.86, 0.92), mix(shade, shallow * 1.15, light_part * light_part * 0.8), clamp(0.2 + k * 1.3, 0.0, 1.0));
		alpha = 0.92 * (1.0 - smoothstep(0.3, 1.0, k));
		if (alpha <= 0.01) {
			discard;
		}
	}
	vec4 veiled = veil(world_pos, 0.0);
	ALBEDO = col * (1.0 - veiled.a);
	EMISSION = veiled.rgb;
	ALPHA = alpha;
	NORMAL = normalize((VIEW_MATRIX * vec4(under > 0.0 ? normalize(n + vec3(0.0, 0.8, 0.0)) : n, 0.0)).xyz);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	clouds = cloud_light(world_pos);
	COMPAT_COLORS
}

void light() {
	if (LIGHT_IS_DIRECTIONAL || dot(LIGHT_COLOR, LIGHT_COLOR) > 0.0) {
		vec3 lit = toon_light(NORMAL, LIGHT, LIGHT_COLOR, ATTENUATION, SPECULAR_AMOUNT, LIGHT_IS_DIRECTIONAL, clouds, light_texel(light_xz),
			light_reach);
		DIFFUSE_LIGHT += LIGHT_IS_DIRECTIONAL ? compat_sun(lit, ALBEDO) : lit;
	}
}
