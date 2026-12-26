// The scaling up of the graded small picture while the tilt shift is on (TiltShift, CameraRig._place_grade): square
// pixels where it is sharp, melted together where it is blurred. One linear tap a screen pixel.
shader_type canvas_item;
render_mode unshaded;
#include "res://shaders/tilt.gdshaderinc"

uniform sampler2D picture : filter_linear;

void fragment() {
	COLOR = vec4(texture(picture, tilt_uv(UV, TEXTURE_PIXEL_SIZE)).rgb, 1.0);
}
