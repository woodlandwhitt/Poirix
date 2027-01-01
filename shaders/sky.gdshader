shader_type sky;
// A sharp photographed sky to look at, and a small bright one for light and reflections.
uniform sampler2D seen: source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D glow: repeat_enable, filter_linear_mipmap;
uniform float yaw = 0.0;
uniform float gain = 1.0;
uniform float light = 1.0;
uniform vec3 tint: source_color = vec3(1.0);
uniform float white = 0.0;
uniform vec3 bounce: source_color = vec3(0.3);      // light coming back up off the ground
// Where the sky has been rubbed out: direction, and how wide. The strokes of the eraser show, and the paper under them.
uniform vec4 rub = vec4(0.0, 0.0, 1.0, 0.0);
uniform vec4 rub2 = vec4(0.0, 0.0, 1.0, 0.0);
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }
float erased(vec3 d, vec4 r) {
	if (r.w <= 0.0) return 0.0;
	vec3 c = normalize(r.xyz);
	vec3 x = normalize(cross(vec3(0.0, 1.0, 0.0), c)); vec3 y = cross(c, x);
	if (dot(d, c) < 0.1) return 0.0;
	vec2 p = vec2(dot(d, x), dot(d, y)) / r.w;
	vec2 q = vec2(p.x * 0.88 + p.y * 0.47, p.y * 0.88 - p.x * 0.47);
	float streak = vn(vec2(q.x * 2.1 + 3.0, q.y * 15.0)) * 0.6 + vn(vec2(q.x * 5.0, q.y * 42.0)) * 0.4;
	float reach = 1.0 - length(p * vec2(0.8, 1.0)) + (streak - 0.5) * 1.15;
	return smoothstep(0.02, 0.30, reach) * (0.72 + 0.28 * vn(q * vec2(9.0, 70.0)));
}
void sky() {
	vec3 d = EYEDIR;
	float a = atan(d.x, -d.z) + yaw;
	vec2 uv = vec2(fract(a / TAU + 0.5), acos(clamp(d.y, -1.0, 1.0)) / PI);
	vec3 c;
	if (AT_CUBEMAP_PASS) {
		c = min(textureLod(glow, uv, 0.0).rgb, vec3(24.0)) * light;
		c = mix(c, max(c, bounce), smoothstep(0.0, -0.25, d.y));
	} else {
		vec3 s = textureLod(seen, uv, 0.0).rgb;
		c = s / max(vec3(1.06) - s, vec3(0.05)) * 0.75;
		// Hold the glare round the sun: a lens would.
		float l = max(c.r, max(c.g, c.b));
		c *= gain * min(1.0, (1.0 + l * 0.22) / (1.0 + l * 0.75));
	}
	float e = max(erased(d, rub), erased(d, rub2));
	vec3 paper = vec3(0.94, 0.915, 0.86) * (0.96 + 0.05 * vn(d.xy * 160.0));
	COLOR = mix(mix(c * tint, paper, e), vec3(0.9, 0.9, 0.88), white);
}
