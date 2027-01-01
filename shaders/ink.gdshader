shader_type canvas_item;
// Iron-gall ink: blue-black and shining while wet, drying to brown, never quite even on the skin of the page.
// The stroke's red is how wet it is, its green is how faint (an old hand's ghost line).
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	float wet = COLOR.r;
	float ghost = COLOR.g;
	float n = vn(FRAGCOORD.xy * 0.35) * 0.55 + vn(FRAGCOORD.xy * 0.09) * 0.45;
	vec3 c = mix(vec3(0.17, 0.095, 0.055), vec3(0.028, 0.030, 0.065), wet);
	c = mix(c, vec3(0.40, 0.17, 0.09), ghost);
	c += vec3(0.55, 0.62, 0.75) * wet * smoothstep(0.72, 0.95, vn(FRAGCOORD.xy * 0.12 + 9.0)) * 0.7;
	COLOR = vec4(c, COLOR.a * mix(0.80 + 0.20 * n, 0.62 + 0.25 * n, ghost));
}
