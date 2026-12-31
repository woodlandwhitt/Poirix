shader_type spatial;
render_mode cull_disabled, diffuse_burley;
varying float k;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }
void vertex() {
	k = UV.y; vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.x += sin(TIME * 1.3 + w.x * 2.0 + UV.y * 3.0) * 0.16 * k; VERTEX.z += cos(TIME * 1.1 + w.z * 2.0 + UV.y * 2.5) * 0.12 * k;
}
void fragment() {
	float edge = abs(UV.x - 0.5) * 2.0 + (vn(vec2(UV.x * 3.0, UV.y * 14.0)) - 0.5) * 0.9;
	if (edge > mix(0.9, 0.35, k)) discard;
	ALBEDO = mix(vec3(0.035, 0.045, 0.018), vec3(0.11, 0.085, 0.025), vn(UV * vec2(4.0, 20.0)));
	ROUGHNESS = 0.22; SPECULAR = 0.6; BACKLIGHT = vec3(0.10, 0.09, 0.02);
}
