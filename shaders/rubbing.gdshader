shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
uniform vec3 paper: source_color = vec3(0.95, 0.93, 0.89);
uniform float k = 0.5;
varying vec3 wp;
float hash(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
float vn(vec3 p) { vec3 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; VERTEX += NORMAL * 0.002; }
void fragment() {
	vec3 q = vec3(wp.x * 0.8 + wp.y * 0.6, (wp.y * 0.8 - wp.x * 0.6) * 5.0, wp.z);
	float n = vn(wp * 0.55) * 0.55 + vn(q * 1.4) * 0.30 + vn(wp * 5.0) * 0.15;
	float a = smoothstep(1.0 - k - 0.04, 1.0 - k + 0.10, n);
	ALBEDO = paper; ALPHA = a;
}
