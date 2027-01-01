shader_type spatial;
// The white: where the drawing has been rubbed out. Bright, soft-edged, crumbling like eraser dust.
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_opaque;
uniform float solid = 1.0;
uniform float scale = 0.05;
uniform float bottom = 0.0;
varying vec3 wp; varying vec3 vn_;
float hash(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
float vn(vec3 p) { vec3 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; vn_ = normalize(NORMAL); }
void fragment() {
	vec3 p = wp * scale + vec3(0.0, -TIME * 0.02, TIME * 0.012);
	float n = vn(p) * 0.5 + vn(p * 2.7) * 0.3 + vn(p * 7.0) * 0.2;
	float rim = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float a = smoothstep(0.30, 0.75, rim * 0.85 + (n - 0.5) * 0.9) * solid;
	ALBEDO = mix(vec3(0.80, 0.80, 0.79), vec3(0.985, 0.98, 0.96), smoothstep(0.2, 0.9, rim + n * 0.4));
	ALPHA = a;
}
