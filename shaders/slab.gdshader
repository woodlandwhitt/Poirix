shader_type spatial;
render_mode diffuse_burley;
uniform sampler2D skin: source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bumps: hint_normal, repeat_enable, filter_linear_mipmap;
uniform float k = 0.0;
varying vec3 wp; varying vec3 on;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; on = NORMAL; }
void fragment() {
	float n = vn(wp.xz * 3.0) * 0.6 + vn(wp.xz * 9.0) * 0.4;
	// A faint drawn outline always, so you can almost see where the floor would be.
	vec2 e = min(UV, 1.0 - UV);
	float line = smoothstep(0.035, 0.0, min(e.x, e.y)) * step(0.5, on.y) * step(0.45, n);
	if (k * 1.2 < n && line * (1.0 - k) < 0.4) discard;
	vec2 uv = abs(on.y) > 0.5 ? wp.xz * 0.6 : (wp.xy + wp.zy) * 0.6;
	float edge = smoothstep(0.14, 0.0, k * 1.2 - n) * step(k, 0.99);
	ALBEDO = texture(skin, uv).rgb * vec3(0.62, 0.64, 0.70) * step(n, k * 1.2);
	NORMAL_MAP = texture(bumps, uv).rgb;
	EMISSION = vec3(1.0, 0.62, 0.28) * edge * 1.6 * step(0.01, k) + vec3(0.30, 0.42, 0.55) * line * (1.0 - k) * 0.30;
	ROUGHNESS = 0.32;
}
