// The photo mode's filter (PhotoMode.FILTERS: looks of the phone apps' filters), shared by
// grade.gdshader (the picture) and photo_thumb.gdshader (the filter strip's small pictures):
// a colour matrix by rows (sepia and hue turned into it by PhotoMode.look_uniforms),
// saturation, contrast round the middle grey, a gamma, a tint of the shadows and of the
// lights, a gain (brightness and a colour cast), a matte (the blacks lifted) and a vignette.
uniform bool photo_on = false;
uniform vec3 photo_r = vec3(1.0, 0.0, 0.0);
uniform vec3 photo_g = vec3(0.0, 1.0, 0.0);
uniform vec3 photo_b = vec3(0.0, 0.0, 1.0);
uniform float photo_sat = 1.0;
uniform float photo_contrast = 1.0;
uniform float photo_gamma = 1.0;
uniform vec3 photo_shadows = vec3(0.0);
uniform vec3 photo_lights = vec3(0.0);
uniform vec3 photo_gain = vec3(1.0);
uniform float photo_fade = 0.0;
uniform float photo_vignette = 0.0;

// Colour `c` in the look; `uv` 0..1 across the picture (the vignette).
vec3 photo_look(vec3 c, vec2 uv) {
	c = clamp(c, 0.0, 1.0);
	c = vec3(dot(photo_r, c), dot(photo_g, c), dot(photo_b, c));
	float l = dot(clamp(c, 0.0, 1.0), vec3(0.299, 0.587, 0.114));
	c = mix(vec3(l), c, photo_sat);
	c = (c - 0.5) * photo_contrast + 0.5;
	c = pow(clamp(c, 0.0, 1.0), vec3(photo_gamma));
	c += photo_shadows * (1.0 - l) * (1.0 - l) + photo_lights * l * l;
	c *= photo_gain;
	c = photo_fade + clamp(c, 0.0, 1.0) * (1.0 - photo_fade);
	vec2 d = uv - 0.5;
	c *= 1.0 - photo_vignette * smoothstep(0.2, 0.75, length(d) * 1.2);
	return c;
}
