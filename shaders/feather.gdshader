shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D plume: source_color, filter_linear_mipmap_anisotropic;
uniform vec3 tint: source_color = vec3(0.54, 0.575, 0.63);
uniform float grow = 1.0;
uniform float ruffle = 0.05;
varying float k; varying float id;
void vertex() {
	id = fract(sin(dot(MODEL_MATRIX[3].xyz, vec3(12.98, 78.23, 37.7))) * 43758.5);
	k = 1.0 - UV.y;
	VERTEX.z += sin(TIME * 7.0 + id * 20.0 + UV.y * 3.0) * ruffle * UV.y;
}
void fragment() {
	vec4 c = texture(plume, UV);
	if (c.a < 0.45 || UV.y > grow * 1.02) discard;
	float edge = smoothstep(grow - 0.10, grow, UV.y) * step(grow, 0.999);
	ALBEDO = c.rgb * tint * (0.75 + id * 0.4);
	EMISSION = vec3(1.0, 0.6, 0.25) * edge * 3.0;
	ROUGHNESS = 0.62; SPECULAR = 0.35; BACKLIGHT = vec3(0.12, 0.13, 0.16);
}
