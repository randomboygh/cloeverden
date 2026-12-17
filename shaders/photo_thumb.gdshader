shader_type canvas_item;
// A small picture of the photo mode's filter strip (PhotoStrip): `region` (x, y, width, height
// in UV) of the world's image in the look of one filter (photo_look.gdshaderinc).

#include "res://shaders/photo_look.gdshaderinc"

uniform vec4 region = vec4(0.0, 0.0, 1.0, 1.0);

void fragment() {
	vec3 c = texture(TEXTURE, region.xy + UV * region.zw).rgb;
	COLOR = vec4(photo_on ? photo_look(c, UV) : c, 1.0);
}
