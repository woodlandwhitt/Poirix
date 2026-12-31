shader_type spatial;
// The page itself, for a floor. Past the last of it there is only light.
render_mode diffuse_burley, specular_disabled;
uniform sampler2D page: source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float r = 60.0;
varying vec3 wp;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 c = mix(texture(page, wp.xz * 0.09).rgb, texture(page, wp.zx * 0.021 + 0.4).rgb, 0.5);
	c = mix(c, vec3(0.93, 0.90, 0.84), 0.45);
	// Old construction lines, ruled and never rubbed out.
	vec2 q = vec2(wp.x * 0.8 + wp.z * 0.6, wp.z * 0.8 - wp.x * 0.6);
	float rule = smoothstep(0.02, 0.0, abs(fract(wp.x / 7.0) - 0.5) * 7.0 - 0.0) + smoothstep(0.02, 0.0, abs(fract(wp.z / 7.0) - 0.5) * 7.0) + smoothstep(0.018, 0.0, abs(length(wp.xz - vec2(0.0, -6.0)) - 9.0)) + smoothstep(0.018, 0.0, abs(length(wp.xz - vec2(0.0, -6.0)) - 14.5)) + smoothstep(0.02, 0.0, abs(q.x - 3.0));
	c = mix(c, vec3(0.36, 0.25, 0.17), clamp(rule, 0.0, 1.0) * 0.35 * (0.4 + 0.6 * vn(wp.xz * 1.5)));
	float d = length(wp.xz - vec2(0.0, -1.0)) + (vn(wp.xz * 0.9 + TIME * 0.2) - 0.5) * 2.6 + (vn(wp.xz * 4.0) - 0.5) * 0.7;
	float gone = smoothstep(r - 0.5, r + 0.6, d);
	float lip = smoothstep(1.4, 0.0, abs(d - r)) * step(d, r + 0.3) * step(r, 58.0);
	ALBEDO = mix(c * (1.0 - lip * 0.75), vec3(1.0), gone);
	EMISSION = vec3(0.98, 0.975, 0.95) * gone * 0.8;
	ROUGHNESS = 0.95;
}
