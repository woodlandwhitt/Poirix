shader_type spatial;
// A lamp for an eye: ink rings first, then fire behind glass.
render_mode specular_schlick_ggx;
uniform float open = 0.0;
varying vec3 op;
void vertex() { op = normalize(VERTEX); }
void fragment() {
	float r = length(op.xy) / max(0.2, op.z + 0.2);
	float a = atan(op.y, op.x);
	float ring = smoothstep(0.62, 0.55, r) - smoothstep(0.24, 0.18, r);
	float fibre = 0.6 + 0.4 * sin(a * 34.0 + sin(r * 30.0) * 2.0);
	float lit = smoothstep(0.35, 1.0, open);
	vec3 c = mix(vec3(0.42, 0.38, 0.30), vec3(0.22, 0.12, 0.05) * fibre, ring);
	c = mix(c, vec3(0.01), smoothstep(0.24, 0.20, r));
	ALBEDO = mix(vec3(0.02), c, smoothstep(0.0, 0.4, open));
	EMISSION = (vec3(1.0, 0.50, 0.14) * ring * fibre * 1.5 + vec3(1.0, 0.86, 0.6) * smoothstep(0.26, 0.05, r) * 5.0) * lit;
	ROUGHNESS = 0.06; SPECULAR = 0.8;
}
