// One of the two passes of the tilt shift's blur (TiltShift) over the 3D view's small picture: a bell along `along`,
// the wider the farther a row is from the middle. Read through a linear filter: a tap is two pixels.
shader_type canvas_item;
render_mode unshaded;
#include "res://shaders/tilt.gdshaderinc"

uniform vec2 along = vec2(1.0, 0.0);
// How much richer the colours are, over the whole picture: a toy's paint (0 as they are).
uniform float rich = 0.0;
// Taps to each side; with TiltShift.LEVELS' widest sigma of 3.8 the bell is cut at 3 of it.
const int TAPS = 6;

void fragment() {
	vec3 c = texture(TEXTURE, UV).rgb;
	float sigma = tilt_sigma(UV.y);
	if (sigma > 0.15) {
		// By light, not by the coded colour: a lamp's glow stays bright as it spreads.
		vec3 sum = c * c;
		float total = 1.0;
		float k = -0.5 / (sigma * sigma);
		for (int i = 0; i < TAPS; i++) {
			// The pair of pixels `a` and `a` + 1 away, read between them by their weights.
			float a = float(2 * i + 1);
			float wa = exp(k * a * a);
			float wb = exp(k * (a + 1.0) * (a + 1.0));
			float w = wa + wb;
			if (w < 0.001) {
				break;
			}
			vec2 off = along * (a + wb / w) * TEXTURE_PIXEL_SIZE;
			vec3 l = texture(TEXTURE, UV - off).rgb;
			vec3 r = texture(TEXTURE, UV + off).rgb;
			sum += (l * l + r * r) * w;
			total += 2.0 * w;
		}
		c = sqrt(sum / total);
	}
	if (rich > 0.0) {
		c = mix(vec3(dot(c, vec3(0.299, 0.587, 0.114))), c, 1.0 + rich);
		c = clamp((c - 0.5) * (1.0 + rich * 0.27) + 0.5, 0.0, 1.0);
	}
	COLOR = vec4(c, 1.0);
}
