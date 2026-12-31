shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float power = 0.0;
void fragment() {
	float edge = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 2.2);
	ALBEDO = vec3(1.0, 0.80, 0.52); ALPHA = edge * pow(UV.y, 1.6) * 0.20 * power;
}
