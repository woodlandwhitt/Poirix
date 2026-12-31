shader_type spatial;
render_mode specular_schlick_ggx;
uniform float lit = 0.0;
void fragment() {
	float b = abs(fract(UV.y * 11.0) - 0.5) * 2.0;
	float eye = smoothstep(0.35, 0.0, abs(UV.y - 0.5));
	ALBEDO = vec3(0.42, 0.52, 0.48) * (0.5 + 0.5 * b);
	EMISSION = vec3(1.0, 0.74, 0.38) * lit * (0.6 + 5.0 * eye + 1.5 * b);
	ROUGHNESS = 0.05 + 0.15 * b; METALLIC = 0.3; SPECULAR = 0.9;
}
