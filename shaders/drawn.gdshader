shader_type canvas_item;
// A drawing arriving on the page: boldest lines first, then the shading, from one side to the other.
uniform sampler2D page: source_color, repeat_enable, filter_linear_mipmap;
uniform float k = 0.0;
uniform float gone = 0.0;
uniform float dark = 1.0;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	float ink = texture(TEXTURE, UV).r;                         // 1 where there is ink
	vec3 paper = texture(page, UV * vec2(1.6, 0.9)).rgb;
	float sweep = k * 1.7 - (UV.x * 0.45 + vn(UV * vec2(7.0, 5.0)) * 0.45);
	float show = smoothstep(1.0 - sweep, 1.25 - sweep, ink * 0.75 + 0.25) * step(0.03, ink);
	float a = ink * clamp(show, 0.0, 1.0);
	// The eraser: streaks from the edges in.
	vec2 q = vec2(UV.x * 0.86 + UV.y * 0.5, (UV.y * 0.86 - UV.x * 0.5) * 22.0);
	float streak = vn(q * vec2(5.0, 1.0)) * 0.6 + vn(q * vec2(14.0, 3.0)) * 0.4;
	float edge = max(abs(UV.x - 0.5), abs(UV.y - 0.5)) * 2.0;
	a *= 1.0 - smoothstep(1.25 - gone * 1.5, 1.45 - gone * 1.5, edge * 0.6 + streak * 0.6);
	vec2 v = UV - 0.5;
	vec3 c = mix(paper, vec3(0.10, 0.062, 0.040), clamp(a, 0.0, 1.0) * 0.92);
	c *= 1.0 - 0.75 * smoothstep(0.10, 0.62, dot(v, v) * 1.5);
	COLOR = vec4(c * dark, 1.0);
}
