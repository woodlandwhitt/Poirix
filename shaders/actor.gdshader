shader_type spatial;
// A photographed person standing in the world: pushed into relief, lit by the place they are in, and speaking.
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled, shadows_disabled, depth_prepass_alpha;
uniform sampler2D body: source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D relief: filter_linear, repeat_disable;
uniform sampler2D film: source_color, filter_linear, repeat_disable;
uniform vec4 face = vec4(0.25, 0.1, 0.5, 0.35);
uniform float talk = 0.0;
uniform float deep = 0.30;
uniform float own = 0.32;
uniform float gain = 1.0;
uniform vec3 key: source_color = vec3(1.0);
uniform float lost = 0.0;
uniform float breath = 1.0;
varying float d;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }
void vertex() {
	d = textureLod(relief, UV, 0.0).r;
	float chest = smoothstep(0.35, 0.75, UV.y);
	float b = sin(TIME * 1.35) * breath;
	VERTEX.z += (d - 0.5) * deep + b * 0.006 * chest;
	VERTEX.x += b * 0.004 * chest * (UV.x - 0.5) * 2.0 + sin(TIME * 0.43) * 0.005 * breath * (1.0 - UV.y);
	VERTEX.y += b * 0.003 * (1.0 - chest * 0.5);
}
void fragment() {
	vec4 c = texture(body, UV);
	vec2 f = (UV - face.xy) / face.zw;
	vec2 e = min(f, 1.0 - f);
	float m = smoothstep(0.0, 0.10, e.x) * smoothstep(0.0, 0.10, e.y) * talk;
	if (m > 0.0) c.rgb = mix(c.rgb, texture(film, f).rgb, m);
	float gone = smoothstep(vn(UV * vec2(9.0, 13.0)) * 0.75 + 0.05, vn(UV * vec2(9.0, 13.0)) * 0.75 + 0.2, lost * 1.1);
	c.rgb = mix(c.rgb, vec3(0.93, 0.92, 0.88), gone);
	// A round-shouldered normal from the relief, so sun and lamps fall across them believably.
	vec2 px = vec2(1.0 / 96.0, 1.0 / 138.0);
	float dx = textureLod(relief, UV + vec2(px.x, 0.0), 1.0).r - textureLod(relief, UV - vec2(px.x, 0.0), 1.0).r;
	float dy = textureLod(relief, UV + vec2(0.0, px.y), 1.0).r - textureLod(relief, UV - vec2(0.0, px.y), 1.0).r;
	vec3 n = normalize(vec3(-dx * 3.0, dy * 3.0, 1.0));
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(n, 0.0)).xyz);
	ALBEDO = c.rgb * (1.0 - own) * gain;
	EMISSION = c.rgb * own * key * gain + vec3(0.9) * gone * 0.4;
	ROUGHNESS = 0.85;
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.0;
}
