shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform sampler2D page: source_color, filter_linear_mipmap, repeat_enable;
varying float id;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void vertex() { id = float(INSTANCE_ID) * 0.618; VERTEX.y += sin(UV.y * 3.0 + TIME * 3.0 + id) * 0.05; }
void fragment() {
	vec2 u = UV + fract(id) ;
	vec3 c = texture(page, u).rgb;
	float row = fract(UV.y * 13.0); float word = hash(floor(vec2(UV.x * 18.0 + hash(vec2(floor(UV.y * 13.0), id)) * 5.0, UV.y * 13.0)) + id);
	float ink = step(0.35, row) * step(row, 0.62) * step(0.25, word) * step(0.1, UV.x) * step(UV.x, 0.88) * step(0.08, UV.y) * step(UV.y, 0.9);
	ALBEDO = mix(c, vec3(0.10, 0.06, 0.04), ink * 0.7); ROUGHNESS = 0.9; BACKLIGHT = vec3(0.45, 0.35, 0.22);
}
