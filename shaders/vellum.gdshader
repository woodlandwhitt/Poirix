shader_type spatial;
// Skin of the page, stretched over a frame, with your own lines on it. Light comes through it.
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D page: source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D ink: filter_linear_mipmap, repeat_disable;
uniform float grow = 1.0;
uniform float fade = 0.0;
uniform float flutter = 0.0;
uniform float ink_glow = 0.0;
uniform vec3 through: source_color = vec3(1.0, 0.82, 0.58);
uniform float cut = 0.0;
varying vec3 wp;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float w = sin(TIME * 5.1 + wp.x * 2.3 + wp.z * 1.7) * 0.5 + sin(TIME * 8.7 + wp.y * 4.1) * 0.3;
	VERTEX += NORMAL * w * flutter * (0.3 + 0.7 * COLOR.r);
}
void fragment() {
	vec3 p = texture(page, UV * 1.3).rgb;
	float k = texture(ink, UV).r;
	float n = vn(UV * 22.0) * 0.7 + vn(UV * 61.0) * 0.3;
	float body = smoothstep(n, n + 0.12, grow * 2.24 - 1.12);
	float line = k * smoothstep(0.0, 0.35, grow);
	if (max(body, step(0.35, line)) < 0.5 || fade * 1.2 > n + 0.08) discard;
	vec3 c = mix(p, vec3(0.045, 0.030, 0.024), k * 0.94);
	float rim = (1.0 - body) + smoothstep(0.16, 0.0, n + 0.08 - fade * 1.2) * step(0.001, fade);
	ALBEDO = mix(c, vec3(0.03, 0.02, 0.02), clamp(1.0 - body, 0.0, 1.0));
	EMISSION = vec3(1.0, 0.6, 0.25) * rim * 1.8 * (0.4 + k) + vec3(0.35, 0.95, 0.85) * k * ink_glow;
	BACKLIGHT = through * 0.55 * (1.0 - k * 0.9) * p;
	ROUGHNESS = mix(0.72, 0.35, k * 0.6);
	SPECULAR = 0.3;
}
