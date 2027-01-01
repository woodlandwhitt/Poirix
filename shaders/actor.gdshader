shader_type spatial;
// A photographed person standing in the world: the solid part of them. actor_edge draws the wisps.
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled, shadows_disabled;
#include "res://shaders/actor.gdshaderinc"
