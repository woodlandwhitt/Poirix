shader_type spatial;
// A carved head. "rubbed" takes away its mouth, "whole" takes away its face.
render_mode specular_schlick_ggx;
uniform sampler2D skin: source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D bumps: hint_normal, filter_linear_mipmap;
uniform vec3 low; uniform vec3 size = vec3(1.0);
uniform float rubbed = 0.0; uniform float whole = 0.0; uniform float lost = 0.0; uniform vec3 tint: source_color = vec3(1.0);
varying vec3 q; varying vec3 wp;
float hash(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
float vn(vec3 p) { vec3 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z); }
float gone_at(vec3 p) {
	// p runs 0 to 1 over the bust. The mouth sits low on the front of the face.
	vec3 m = (p - vec3(0.5, 0.575, 0.86)) / vec3(0.17, 0.052, 0.30);
	vec3 f = (p - vec3(0.5, 0.70, 0.80)) / vec3(0.27, 0.215, 0.34);
	return max(rubbed * smoothstep(1.25, 0.75, length(m)), whole * smoothstep(1.15, 0.80, length(f)));
}
void vertex() {
	q = (VERTEX - low) / size; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float g = gone_at(q);
	// Rubbed smooth: press the features back to a plain curve.
	vec3 c = vec3(0.5, 0.70, 0.45); vec3 d = q - c;
	float flat_z = c.z + 0.37 * sqrt(max(0.02, 1.0 - pow(d.x / 0.36, 2.0) - pow(d.y / 0.36, 2.0)));
	float z = mix(q.z, flat_z, g * step(0.5, q.z));
	VERTEX.z = low.z + z * size.z;
	vec3 n2 = normalize(vec3(d.x * 1.3, d.y * 0.9, 0.55));
	NORMAL = normalize(mix(NORMAL, n2, g * step(0.5, q.z)));
}
void fragment() {
	float g = gone_at(q) * step(0.45, q.z);
	vec3 c = texture(skin, UV).rgb * tint;
	c = mix(c, vec3(0.86, 0.84, 0.80), g);
	c *= 0.86 + 0.18 * vn(wp * 1.3);
	float n = vn(wp * 0.6) * 0.6 + vn(wp * 2.1) * 0.4;
	float w = smoothstep(n - 0.05, n + 0.12, lost * 1.15);
	ALBEDO = mix(c, vec3(0.93, 0.92, 0.89), w);
	EMISSION = vec3(0.9, 0.89, 0.86) * w * 0.5;
	NORMAL_MAP = mix(texture(bumps, UV).rgb, vec3(0.5, 0.5, 1.0), g); NORMAL_MAP_DEPTH = 0.9;
	ROUGHNESS = 0.42; SPECULAR = 0.5; SSS_STRENGTH = 0.15;
}
