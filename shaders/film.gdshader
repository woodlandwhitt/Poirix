shader_type canvas_item;
// The last thing between the lens and the eye: grain, falloff at the corners, a warm or cold print.
uniform sampler2D screen: hint_screen_texture, filter_linear;
uniform float grain = 0.045;
uniform float vignette = 0.38;
uniform vec3 shade: source_color = vec3(0.97, 1.0, 1.03);
uniform float white = 0.0;
uniform float blur = 0.0;
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec2 d = SCREEN_UV - 0.5;
	vec3 c = texture(screen, SCREEN_UV).rgb;
	if (blur > 0.0) {
		for (int i = 0; i < 8; i++) { float a = float(i) * 0.785; c += texture(screen, SCREEN_UV + vec2(cos(a), sin(a)) * blur * vec2(0.5625, 1.0)).rgb; }
		c /= 9.0;
	}
	float l = dot(c, vec3(0.3, 0.59, 0.11));
	c = mix(c * shade, c, l);
	c *= 1.0 - vignette * smoothstep(0.18, 0.78, dot(d, d) * 1.7);
	c += (hash(floor(FRAGCOORD.xy * 0.75) + fract(TIME) * 91.7) - 0.5) * grain * (1.0 - l * 0.6);
	COLOR = vec4(mix(c, vec3(0.93, 0.92, 0.88), white), 1.0);
}
