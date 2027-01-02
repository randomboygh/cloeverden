// A whale in the sea (WhaleModel): one mesh bent along its spine, so its whole body moves, from the head to the flukes.
// The spine is given in the world, a node each STEP pixels from the snout to the tail; every ring of the body stands across it.
// The flippers turn about their shoulders and bend at the wrist, the flukes give at their tips. What is over the water is
// drawn whole; what is under it takes the water's colour, step by step, and is lost in the deep. Drawn after the water, as
// sprite_water.gdshader.
// VERTEX: x to its right, y up, z from the snout to the tail, in pixels from the spine. UV: the skin's point. UV2: a flipper's x from the shoulder to the tip
// (0..1) and whose side it is (y: 1 its right, -1 its left; 0 the body, 2 the flukes, with x from the tail's middle to a tip); 10 more
// in y: the outline, the body once more inside out and a pixel wider, dark over the water and none beneath it.
// Its light goes by steps with ragged edges and its wet back glints in short dashes, as the other animals are drawn.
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
uniform vec2 heading = vec2(1.0, 0.0);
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
uniform vec3 ink SRGB = vec3(0.045, 0.055, 0.09);
uniform vec3 foam SRGB = vec3(0.85, 0.93, 0.92);
// How deep it is still seen (world units).
uniform float seen = 4.4;

varying vec3 world_pos;
varying vec3 turned;
varying vec2 light_xz;
varying float clouds;
varying float inked;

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
	inked = step(5.0, UV2.y);
	float part = UV2.y - inked * 10.0;
	if (part == 2.0) {
		v.y += fluke.y * UV2.x * UV2.x;
		v.yz = spin(v.yz - vec2(0.0, fluke_at), fluke.x) + vec2(0.0, fluke_at);
		n.yz = spin(n.yz, fluke.x);
	} else if (part != 0.0) {
		vec2 f = part > 0.0 ? flippers.xy : flippers.zw;
		vec3 root = vec3(shoulder.x * part, shoulder.yz);
		vec3 q = v - root;
		q.x *= part;
		n.x *= part;
		// The wrist bends on as the arm does, a little behind it.
		float bend = smoothstep(0.35, 1.0, UV2.x) * f.x * 0.5;
		q.xy = spin(q.xy, f.x + bend);
		n.xy = spin(n.xy, f.x + bend);
		q.xz = spin(q.xz, f.y * (0.8 + 0.4 * UV2.x));
		n.xz = spin(n.xz, f.y);
		q.x *= part;
		n.x *= part;
		v = root + q;
	}
	if (part == 0.0 && v.z > fluke_at) {
		// The end of its tail turns with the flukes that grow from it.
		v.yz = spin(v.yz - vec2(0.0, fluke_at), fluke.x) + vec2(0.0, fluke_at);
		n.yz = spin(n.yz, fluke.x);
	}
	vec4 at = node(v.z);
	// (Past the last node both would be that node, and the flukes' ends without a way to go: lost.)
	float on = min(v.z, length_px);
	vec3 ahead = normalize(node(on - 2.5).xyz - node(on + 2.5).xyz);
	vec3 right = vec3(-heading.y, 0.0, heading.x);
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
	} else {
		// And what is high over it lies lower in depth: a leap goes higher than the camera's near plane.
		VERTEX.y = water_line + min(p.y - water_line, 6.0) + max(p.y - water_line - 6.0, 0.0) * 0.12;
	}
	if (inked > 0.5) {
		// A pixel out, the way it is turned on the screen.
		vec2 across = vec2(-view_up.y, view_up.x);
		vec2 to = vec2(dot(turned.xz, across), dot(turned.xz, view_up) + turned.y * view_slope);
		to /= max(length(to), 0.001);
		VERTEX.xz += (across * to.x + view_up * to.y) * 1.15 / TEXELS;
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
	if (inked > 0.5) {
		if (under > 0.0) {
			discard;
		}
		col = ink;
	} else if (under <= 0.0) {
		vec3 eye = normalize(vec3(-view_up.x * view_slope, 1.0, -view_up.y * view_slope));
		// Clusters of the skin's points, a few pixels each: the steps' edges run by them.
		vec2 cell = floor(UV * vec2(210.0, 170.0));
		float rag = fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453) - 0.5;
		float face = dot(n, eye) + rag * 0.07;
		float up = n.y * 0.75 + n.x * -0.3 - dot(n.xz, view_up) * -0.25 + rag * 0.08;
		float pale = smoothstep(0.25, 0.5, dot(col, vec3(0.333)));
		vec3 cold = mix(vec3(0.5, 0.58, 0.74), vec3(0.52, 0.64, 0.78), pale);
		if (face < 0.3) {
			col *= cold * 0.8;
		} else if (up < 0.12) {
			col *= mix(cold, vec3(1.0), 0.3);
		} else if (up < 0.42) {
			col *= mix(cold, vec3(1.0), 0.65);
		} else if (up > 0.86) {
			col *= mix(vec3(1.32, 1.3, 1.24), vec3(1.0), pale);
		}
		// The sky on its wet back: short dashes along it, that come and go.
		float along = UV.x * 40.0 + fract(sin(floor(UV.y * 420.0) * 91.7) * 437.5);
		vec2 dash = vec2(floor(along), floor(UV.y * 420.0));
		float own = fract(sin(dot(dash, vec2(39.346, 11.135))) * 24634.6345);
		float when = fract(own * 7.0 + game_time * 0.22);
		if (own > 0.955 && when < 0.55 && up > 0.72 && fract(along) < 0.75 * (1.0 - when)) {
			col = mix(col, vec3(0.78, 0.9, 0.97), 0.5);
		}
		// Foam where the water breaks on it, in lobes that wash up and down.
		vec2 lobe = floor(world_pos.xz * 4.0);
		float wash = fract(sin(dot(lobe, vec2(17.13, 61.7))) * 9631.17);
		float high = (1.0 + 2.6 * (0.5 + 0.5 * sin(game_time * 1.7 + wash * 6.283)) * wash) / TEXELS;
		if (under > -high) {
			col = under > -high * 0.5 ? foam : mix(col, foam, 0.55);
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
