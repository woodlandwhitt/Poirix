shader_type spatial;
// The soft edge of a photographed person: hair, wool, stray light.
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled, shadows_disabled, depth_draw_never, blend_mix;
#define EDGE
#include "res://shaders/actor.gdshaderinc"
