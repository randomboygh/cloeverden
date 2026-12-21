// A frame of the interface as a lens of pixel glass over the world (the «Стекло» style of the HUD,
// GlassBox): the world's small picture seen through it, bent at the rim towards the middle,
// frosted inside, its colours parting at the very edge, a rim lit from the sun's or the moon's side
// and a shadow a pixel under it. Drawn by GlassBox as one rect grown by GROW UI pixels round the
// frame; everything is worked out per UI pixel, so the shape, the bend and the rim keep the
// interface's pixel grid whatever the screen's scale.
shader_type canvas_item;
render_mode blend_mix;

// The world's picture (CameraRig.graded_vp) twice: as it is and filtered for the frost.
uniform sampler2D world : filter_nearest, repeat_disable;
uniform sampler2D world_soft : filter_linear, repeat_disable;

#include "res://shaders/ui_glass.gdshaderinc"
