// The interface's glass over the screen itself, where no world is drawn under it (the main menu's
// painted landscape, MenuBackdrop): the screen read once a frame (hint_screen_texture) instead of
// the world's picture; GlassBox gives it shift 0 and scale 1, so the same body maps it alike.
shader_type canvas_item;
render_mode blend_mix;

uniform sampler2D world : hint_screen_texture, filter_nearest, repeat_disable;
uniform sampler2D world_soft : hint_screen_texture, filter_linear, repeat_disable;

#include "res://shaders/ui_glass.gdshaderinc"
