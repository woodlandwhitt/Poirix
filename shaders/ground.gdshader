shader_type spatial;
// Sand by the water, turf on the flat, rock on the steep. Wet where the sea has just been. The white rubs it out.
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D sand_d: source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D sand_n: hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D rock_d: source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_n: hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D turf_d: source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D turf_n: hint_normal, filter_linear_mipmap, repeat_enable;
uniform vec3 sand_tint: source_color = vec3(1.0);
uniform vec3 rock_tint: source_color = vec3(1.0);
uniform vec3 turf_tint: source_color = vec3(1.0);
uniform float turf_from = 2.2;
uniform float turf_blend = 1.4;
uniform float tide = 0.0;
uniform float rocky = 0.90;
uniform float bright = 1.25;
uniform float wet_reach = 0.75;
uniform float rain = 0.0;
uniform vec4 lost[4];
varying vec3 wp;
varying vec3 wn;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }
void fragment() {
	vec3 n = normalize(wn);
	float broad = vnoise(wp.xz * 0.11) * 0.6 + vnoise(wp.xz * 0.43) * 0.4;
	float fine = vnoise(wp.xz * 1.7);
	vec2 uv = wp.xz * 0.38;
	// Two sizes of the same photograph, so the tiling does not show.
	vec3 sd = mix(texture(sand_d, uv).rgb, texture(sand_d, uv.yx * 0.23 + 0.37).rgb, 0.45) * sand_tint;
	vec3 sn = texture(sand_n, uv).rgb;
	vec3 td = mix(texture(turf_d, uv * 0.9).rgb, texture(turf_d, uv.yx * 0.19 + 0.11).rgb, 0.4) * turf_tint;
	vec3 tn = texture(turf_n, uv * 0.9).rgb;
	vec2 side = abs(n.x) + (vnoise(wp.yy * 0.9 + wp.xz * 0.3) - 0.5) * 0.35 > abs(n.z) ? wp.zy : wp.xy;
	vec2 ruv = mix(wp.xz, side, step(0.62, 1.0 - n.y + 0.25)) * 0.27;
	vec3 rd = mix(texture(rock_d, ruv).rgb, texture(rock_d, ruv * 0.21 + 0.53).rgb, 0.4) * rock_tint;
	vec3 rn = texture(rock_n, ruv).rgb;
	float steep = smoothstep(rocky, rocky - 0.13, n.y + (fine - 0.5) * 0.12);
	float high = smoothstep(turf_from, turf_from + turf_blend, wp.y + (broad - 0.5) * 2.4);
	// Bare rock: ledges, cracks and weathering, so a cliff is never one smooth face.
	vec2 q = vec2(side.x * 0.55, wp.y * 0.95 + (broad - 0.5) * 1.8);
	float ledge = vnoise(q * vec2(0.7, 2.1)) * 0.5 + vnoise(q * vec2(2.3, 5.3) + 7.0) * 0.32 + vnoise(q * vec2(7.0, 9.0) + 3.0) * 0.18;
	float up_ = vnoise((q + vec2(0.0, 0.16)) * vec2(0.7, 2.1)) * 0.5 + vnoise((q + vec2(0.0, 0.16)) * vec2(2.3, 5.3) + 7.0) * 0.32 + vnoise((q + vec2(0.0, 0.16)) * vec2(7.0, 9.0) + 3.0) * 0.18;
	float on_ = vnoise((q + vec2(0.16, 0.0)) * vec2(0.7, 2.1)) * 0.5 + vnoise((q + vec2(0.16, 0.0)) * vec2(2.3, 5.3) + 7.0) * 0.32 + vnoise((q + vec2(0.16, 0.0)) * vec2(7.0, 9.0) + 3.0) * 0.18;
	rd *= (0.42 + 1.05 * smoothstep(0.22, 0.72, ledge)) * 1.55;
	n = normalize(n + steep * (vec3(0.0, (ledge - up_) * 4.2, 0.0) + cross(n, vec3(0.0, 1.0, 0.0)) * (ledge - on_) * 3.4));
	vec3 c = mix(mix(sd, td, high), rd, steep);
	vec3 nm = mix(mix(sn, tn, high), rn, steep);
	c *= (0.82 + broad * 0.36) * bright;
	float swash = tide + 0.10 * sin(TIME * 0.55 + wp.x * 0.21) + 0.06 * sin(TIME * 0.9 + wp.z * 0.33);
	float wet = max(1.0 - smoothstep(swash + 0.05, swash + wet_reach, wp.y + (broad - 0.5) * 0.3), rain * (0.55 + 0.45 * broad) * (1.0 - 0.6 * steep));
	c *= mix(1.0, 0.46, wet);
	ROUGHNESS = mix(0.92, mix(0.34, 0.16, smoothstep(0.5, 0.75, broad) * rain), wet);
	SPECULAR = mix(0.35, 0.5, wet);
	float gone = 0.0;
	for (int i = 0; i < 4; i++) if (lost[i].w > 0.0) gone = max(gone, smoothstep(lost[i].w, lost[i].w * 0.72, distance(wp, lost[i].xyz) + (fine - 0.5) * 0.9 + (broad - 0.5) * 2.0));
	ALBEDO = mix(c, vec3(0.93, 0.92, 0.88), gone);
	EMISSION = vec3(0.92, 0.91, 0.87) * gone * 0.45;
	vec3 t = normalize(cross(n, vec3(0.0, 0.0, 1.0))); vec3 b = cross(t, n);
	vec2 nn = (nm.xy * 2.0 - 1.0) * mix(1.0, 0.35, wet) * (1.0 - gone);
	vec3 w = normalize(n + t * nn.x * 0.9 + b * nn.y * 0.9);
	NORMAL = normalize((VIEW_MATRIX * vec4(w, 0.0)).xyz);
}
