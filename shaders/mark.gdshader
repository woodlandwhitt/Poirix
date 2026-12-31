shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 ink: source_color = vec3(0.05, 0.03, 0.03);
uniform float k = 0.0;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float r = length(p) + (vn(UV * 11.0) - 0.5) * 0.16;
	float ring = smoothstep(0.06, 0.0, abs(r - 0.88)) * 0.8;
	float fill = smoothstep(k * 0.9 + 0.02, k * 0.9 - 0.08, r) * 0.62;
	ALBEDO = ink; ALPHA = clamp(max(ring, fill), 0.0, 0.9) * step(r, 0.98);
}
