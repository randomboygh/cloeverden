// The second pass of the LCD looks (Crt.LCD): the ink of lcd_ink.gdshader painted on the screen, once per screen
// pixel, as a pocket game's screen shows it: two colours, a soft shadow under the ink, down and to the right, and a
// little grain of the glass.
shader_type canvas_item;

// The two colours: of the bare glass and of the ink.
uniform vec3 paper = vec3(0.729, 0.765, 0.627);
uniform vec3 ink = vec3(0.110, 0.129, 0.078);
// 1 inverted: the ink light and the glass dark.
uniform float inverted = 0.0;
// The ink drawing (Crt.INK_DRAWING): lcd_ink.gdshader gives its colours, shown as they are, without shadow or grain.
uniform bool lilac_on = false;
// Behind a system menu and on the way to the always-on screen, as in grade.gdshader, 0..1.
uniform float menu_blur = 0.0;
uniform float aod = 0.0;
const float MENU_DARK = 0.3;
// How far the shadow falls, in the picture's pixels, and how dark it is on light glass and on dark, and how much the
// light ink lights the dark glass there.
const float FALL = 0.5;
const float SHADE = 0.4;
const float SHADE_DARK = 0.45;
const float SHINE = 0.1;
const float GRAIN = 0.02;
#include "res://shaders/photo_look.gdshaderinc"

float inked(sampler2D tex, ivec2 p, ivec2 last) {
	return 1.0 - texelFetch(tex, clamp(p, ivec2(0), last), 0).r;
}

void fragment() {
	ivec2 size = textureSize(TEXTURE, 0);
	ivec2 last = size - ivec2(1);
	vec2 at = UV * vec2(size);
	float a = inked(TEXTURE, ivec2(floor(at)), last);
	// The ink blurred, at the point the shadow falls from: the four pixels round it.
	vec2 q = at - FALL - 0.5;
	ivec2 i = ivec2(floor(q));
	vec2 f = smoothstep(0.1, 0.9, fract(q));
	float shade = mix(mix(inked(TEXTURE, i, last), inked(TEXTURE, i + ivec2(1, 0), last), f.x),
		mix(inked(TEXTURE, i + ivec2(0, 1), last), inked(TEXTURE, i + ivec2(1, 1), last), f.x), f.y);
	bool dark = inverted > 0.5;
	vec3 glass = dark ? ink : paper;
	vec3 mark = dark ? paper : ink;
	glass += (fract(sin(dot(floor(FRAGCOORD.xy / 2.0), vec2(12.9898, 78.233))) * 43758.5453) - 0.5) * GRAIN;
	glass *= 1.0 - (dark ? SHADE_DARK : SHADE) * shade;
	glass += dark ? mark * SHINE * shade : vec3(0.0);
	vec3 c = lilac_on ? texelFetch(TEXTURE, clamp(ivec2(floor(at)), ivec2(0), last), 0).rgb : mix(glass, mark, a);
	if (photo_on) {
		c = photo_look(c, UV);
	}
	c *= (1.0 - MENU_DARK * menu_blur) * max(1.0 - 2.0 * aod, 0.0);
	COLOR = vec4(clamp(c, 0.0, 1.0), 1.0);
}
