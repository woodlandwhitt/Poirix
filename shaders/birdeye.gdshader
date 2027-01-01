shader_type spatial;
// A bird's eye: amber, wet, and not interested in your reasons.
render_mode specular_schlick_ggx;
varying vec3 op;
void vertex() { op = normalize(VERTEX); }
void fragment() {
	float r = acos(clamp(op.z, -1.0, 1.0));
	float a = atan(op.y, op.x);
	float fibre = 0.72 + 0.28 * sin(a * 46.0 + sin(r * 26.0) * 2.4) * sin(a * 17.0 + 1.0);
	vec3 iris = mix(vec3(0.95, 0.66, 0.10), vec3(0.62, 0.20, 0.03), smoothstep(0.45, 0.95, r)) * fibre;
	vec3 c = mix(vec3(0.004), iris, smoothstep(0.40, 0.46, r));
	c = mix(c, vec3(0.012, 0.010, 0.010), smoothstep(0.92, 1.05, r));
	ALBEDO = c;
	EMISSION = c * 0.45;
	ROUGHNESS = 0.05;
	SPECULAR = 0.7;
}
