shader_type spatial;
// Sea grass: soft light, the wind going over it, dry at the tips.
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
uniform vec3 root: source_color = vec3(0.10, 0.12, 0.05);
uniform vec3 tip: source_color = vec3(0.46, 0.45, 0.22);
uniform float wind = 1.0;
varying float k; varying float id;
void vertex() {
	vec3 o = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	k = UV.y; id = fract(sin(dot(o.xz, vec2(12.9898, 78.233))) * 43758.5453);
	float gust = sin(TIME * 1.7 + o.x * 0.35 + o.z * 0.22) * 0.6 + sin(TIME * 3.9 + w.x * 1.1) * 0.25;
	vec3 push = vec3(0.16, -0.05, 0.07) * (gust + 0.6) * wind * k * k;
	VERTEX += (inverse(MODEL_MATRIX) * vec4(push, 0.0)).xyz;
	NORMAL = normalize(mix(NORMAL, vec3(0.0, 1.0, 0.0), 0.75));
}
void fragment() {
	vec3 c = mix(root, tip, smoothstep(0.0, 0.95, k + (UV.x - 0.5) * 0.12)) * (0.62 + id * 0.75);
	c = mix(c, vec3(dot(c, vec3(0.4))) * vec3(1.25, 1.05, 0.62), id * 0.5);
	ALBEDO = c; BACKLIGHT = tip * 0.55 * k; ROUGHNESS = 1.0;
	NORMAL = normalize(FRONT_FACING ? NORMAL : NORMAL);
}
