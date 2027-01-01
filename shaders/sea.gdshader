shader_type spatial;
// Swell in the mesh, ripples in a texture, and the shore read from the ground's own heights: no depth buffer needed.
render_mode specular_schlick_ggx, cull_back, depth_draw_opaque, shadows_disabled;
uniform sampler2D bed: filter_linear, repeat_disable;
uniform sampler2D ripple: hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float bed_size = 96.0;
uniform vec2 bed_at = vec2(0.0);
uniform float swell = 0.16;
uniform float chop = 1.0;
uniform vec3 shallow: source_color = vec3(0.10, 0.30, 0.31);
uniform vec3 deep: source_color = vec3(0.010, 0.050, 0.075);
uniform vec3 foam_col: source_color = vec3(0.86, 0.90, 0.92);
uniform float storm = 0.0;
uniform vec4 ring;
uniform vec4 rub = vec4(0.0, 0.0, 1.0, 0.0);
uniform vec4 rub2 = vec4(0.0, 0.0, 1.0, 0.0);
varying vec3 wp;
varying float crest;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
vec4 wave(vec2 p, vec2 d, float len, float amp, float speed) {
	float k = TAU / len; float f = k * dot(d, p) - TIME * speed * sqrt(9.8 * k) * 0.55;
	return vec4(d.x * amp * k * cos(f), amp * sin(f), d.y * amp * k * cos(f), sin(f));
}
float floor_at(vec2 p) {
	vec2 u = (p - bed_at) / bed_size + 0.5;
	float inside = step(0.0, u.x) * step(0.0, u.y) * step(u.x, 1.0) * step(u.y, 1.0);
	return mix(-14.0, texture(bed, u).r, inside);
}
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float depth = clamp(-floor_at(w.xz) * 0.35, 0.12, 1.0);
	vec4 s = wave(w.xz, normalize(vec2(0.8, 0.6)), 17.0, 1.0, 1.0) + wave(w.xz, normalize(vec2(-0.3, 0.95)), 9.5, 0.45, 1.1) + wave(w.xz, normalize(vec2(0.95, -0.25)), 5.2, 0.22, 1.2);
	float far = 1.0 - smoothstep(60.0, 220.0, distance(w.xz, CAMERA_POSITION_WORLD.xz));
	float a = swell * (1.0 + storm * 3.0) * depth * far;
	VERTEX.y += s.y * a;
	if (ring.w > 0.0) { float r = distance(w.xz, ring.xy) - ring.z; VERTEX.y += ring.w * exp(-r * r * 0.10); }
	NORMAL = normalize(vec3(-s.x * a, 1.0, -s.z * a));
	crest = s.y * depth;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float d = distance(wp.xz, CAMERA_POSITION_WORLD.xz);
	float bedh = floor_at(wp.xz);
	float depth = max(wp.y - bedh, 0.0);
	vec2 r1 = texture(ripple, wp.xz * 0.11 + TIME * vec2(0.018, 0.011)).xy * 2.0 - 1.0;
	vec2 r2 = texture(ripple, wp.zx * 0.31 - TIME * vec2(0.031, 0.017)).xy * 2.0 - 1.0;
	vec2 r3 = texture(ripple, wp.xz * 0.021 + TIME * vec2(-0.004, 0.006)).xy * 2.0 - 1.0;
	float near = 1.0 / (1.0 + d * 0.018);
	vec2 rp = (r1 * 0.55 + r2 * 0.4 * near + r3 * 0.6) * chop * (0.55 + storm * 0.5) * mix(0.45, 1.0, near);
	vec3 n = normalize(vec3(rp.x * 0.42, 1.0, rp.y * 0.42));
	vec3 base = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	n = normalize(vec3(base.x + n.x, base.y, base.z + n.z));
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp);
	float fres = pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 4.0);
	float absorb = 1.0 - exp(-depth * 0.75);
	vec3 body = mix(shallow, deep, clamp(depth * 0.16, 0.0, 1.0));
	float back = pow(clamp(crest * 0.5 + 0.4, 0.0, 1.0), 3.0) * near;
	body += shallow * back * 0.35;
	// Foam: a line that breathes up the beach, lace behind it, and streaks on a rough sea.
	float lace = vnoise(wp.xz * 2.6 + r1 * 1.6) * 0.6 + vnoise(wp.xz * 7.5 - r2 * 1.4) * 0.4;
	float pulse = 0.5 + 0.5 * sin(TIME * 0.55 + wp.x * 0.21 + depth * 3.2);
	float shore = (1.0 - smoothstep(0.0, 0.14 + 0.14 * pulse, depth)) + (1.0 - smoothstep(0.1, 1.15, depth)) * smoothstep(0.55, 0.85, lace + 0.22 * pulse);
	float caps = smoothstep(0.62 - storm * 0.22, 1.0, crest * 0.5 + lace * 0.55) * (0.15 + storm) * step(0.35, depth);
	float f = clamp(shore + caps, 0.0, 1.0) * near;
	if (ring.w > 0.0) { float r = abs(distance(wp.xz, ring.xy) - ring.z); f = max(f, exp(-r * 0.6) * (0.5 + lace * 0.6) * min(ring.w, 1.0)); }
	// The rubbing-out reaches the water too, far off.
	float gone = 0.0;
	for (int i = 0; i < 2; i++) {
		vec4 k = i == 0 ? rub : rub2;
		if (k.w <= 0.0) continue;
		vec2 dir = normalize(k.xz); vec2 to = wp.xz - CAMERA_POSITION_WORLD.xz;
		float along = dot(to, dir); float across = abs(dot(to, vec2(-dir.y, dir.x))) / max(along, 1.0);
		float st = vnoise(vec2(wp.x * 0.012, wp.z * 0.10)) * 0.6 + vnoise(vec2(wp.x * 0.05, wp.z * 0.3)) * 0.4;
		gone = max(gone, smoothstep(0.0, 0.35, (k.w * 1.05 - across) + (st - 0.5) * 0.9) * smoothstep(110.0, 420.0, along + (st - 0.5) * 260.0));
	}
	ALBEDO = mix(mix(body, foam_col, f), vec3(0.94, 0.915, 0.86), gone);
	EMISSION = vec3(0.94, 0.915, 0.86) * gone * 0.55;
	ROUGHNESS = mix(mix(mix(0.05, 0.22, 1.0 - near), 0.75, f), 1.0, gone);
	SPECULAR = 0.5;
	METALLIC = 0.0;
	ALPHA = clamp(max(absorb * 1.1 + fres * 0.6, f), 0.0, 1.0) * smoothstep(0.0, 0.05, depth);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
}
