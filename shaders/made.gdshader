shader_type spatial;
// Something that was a drawing a moment ago: it arrives along the ink, from a point outward.
render_mode cull_disabled, diffuse_burley;
uniform sampler2D skin: source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bumps: hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D arm: repeat_enable, filter_linear_mipmap;
uniform vec3 tint: source_color = vec3(1.0);
uniform float scale = 0.7;
uniform float metal = 0.0;
uniform vec3 from_point;
uniform float reach = 1000.0;
uniform float fade = 0.0;
uniform float glow = 0.0;
varying vec3 op;
varying vec3 on;
varying vec3 wp;
varying float pick;
float hash(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
float vn(vec3 p) {
	vec3 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
void vertex() {
	op = VERTEX; on = NORMAL; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	pick = hash(floor(MODEL_MATRIX[3].xyz * 7.0));
}
void fragment() {
	float e = reach - distance(wp, from_point) + (vn(wp * 5.0) - 0.5) * 1.1;
	float gone = fade * 1.3 - vn(wp * 6.0);
	if (e < 0.0 || gone > 0.0) discard;
	vec3 a = abs(on);
	vec2 uv = (a.y > a.x && a.y > a.z ? op.xz : (a.x > a.z ? op.zy : op.xy)) * scale + pick * 3.7;
	vec3 c = texture(skin, uv).rgb * tint * (0.78 + pick * 0.4);
	vec3 r = texture(arm, uv).rgb;
	float ink = exp(-e * 2.6);
	ALBEDO = mix(c, vec3(0.02, 0.018, 0.02), clamp(ink * 1.4, 0.0, 1.0));
	EMISSION = vec3(1.0, 0.56, 0.2) * (exp(-e * 9.0) * 5.0 + smoothstep(-0.16, 0.0, gone) * step(0.001, fade) * 3.0) + c * glow;
	NORMAL_MAP = texture(bumps, uv).rgb; NORMAL_MAP_DEPTH = 0.9;
	ROUGHNESS = r.g; METALLIC = metal; AO = r.r;
}
