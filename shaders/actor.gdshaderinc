uniform sampler2D body: source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D relief: filter_linear, repeat_disable;
uniform sampler2D keys: filter_linear, repeat_disable;   // 6 by 3 expressions
uniform sampler2D flow: filter_linear, repeat_disable;                  // where each point of the resting face goes in each of them
uniform vec4 face = vec4(0.25, 0.1, 0.5, 0.35);
uniform float chin = 0.34;
uniform float alive = 0.0;
uniform vec4 at = vec4(2.0, 3.0, 4.0, 5.0);
uniform vec4 amt = vec4(0.0);
uniform float shut = 0.0;
uniform vec3 nod = vec3(0.0);
uniform float deep = 0.30;
uniform float own = 0.32;
uniform float gain = 1.0;
uniform vec3 key: source_color = vec3(1.0);
uniform float lost = 0.0;
uniform float breath = 1.0;
const vec2 GRID = vec2(6.0, 3.0);
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }
void vertex() {
	float d = max(textureLod(relief, UV, 0.0).r, 0.24);        // no cliff at the outline
	float chest = smoothstep(0.35, 0.75, UV.y);
	float b = sin(TIME * 1.35) * breath;
	VERTEX.z += (d - 0.5) * deep + b * 0.006 * chest;
	VERTEX.x += b * 0.004 * chest * (UV.x - 0.5) * 2.0;
	VERTEX.y += b * 0.003 * (1.0 - chest * 0.5);
	// The head turns on the neck.
	float w = 1.0 - smoothstep(chin - 0.05, chin + 0.13, UV.y);
	vec3 r = nod * w * breath;
	vec3 o = vec3(VERTEX.x - (UV.x - 0.5) * 0.734, VERTEX.y + (UV.y - chin) * 1.06, -0.03);
	vec3 p = VERTEX - o;
	p.yz = mat2(vec2(cos(r.x), sin(r.x)), vec2(-sin(r.x), cos(r.x))) * p.yz;
	p.xz = mat2(vec2(cos(r.y), -sin(r.y)), vec2(sin(r.y), cos(r.y))) * p.xz;
	p.xy = mat2(vec2(cos(r.z), sin(r.z)), vec2(-sin(r.z), cos(r.z))) * p.xy;
	VERTEX = o + p;
}
vec2 cell(float i, vec2 f, float edge) { return (vec2(mod(i, GRID.x), floor(i / GRID.x)) + clamp(f, vec2(edge), vec2(1.0 - edge))) / GRID; }
vec2 go(float i, vec2 f) { return (textureLod(flow, cell(i, f, 0.009), 0.0).rg - 0.5) * 0.1328; }
vec3 look(float i, vec2 f) { return textureLod(keys, cell(i, f, 0.002), 0.0).rgb; }
void fragment() {
	float edge = texture(body, UV).a;
#ifdef EDGE
	if (edge > 0.9 || edge < 0.02) discard;
#else
	if (edge < 0.9) discard;
#endif
	vec2 uv = UV;
	vec2 f = (UV - face.xy) / face.zw;
	vec2 e = min(f, 1.0 - f);
	float m = smoothstep(0.02, 0.16, e.x) * smoothstep(0.02, 0.14, e.y) * alive;
	vec3 change = vec3(0.0);
	vec3 face_ = vec3(0.0);
	float mouth = 0.0;
	if (m > 0.0 && amt.x + shut > 0.002) {
		float lids = shut * (1.0 - smoothstep(0.50, 0.60, f.y));
		vec4 a = amt * m;
		vec2 w = a.x * go(at.x, f) + a.y * go(at.y, f) + a.z * go(at.z, f) + a.w * go(at.w, f) + lids * m * go(1.0, f);
		vec2 x = f - w;
		vec3 rest = look(0.0, x);
		change = a.x * (look(at.x, x + go(at.x, x)) - rest) + a.y * (look(at.y, x + go(at.y, x)) - rest)
			+ a.z * (look(at.z, x + go(at.z, x)) - rest) + a.w * (look(at.w, x + go(at.w, x)) - rest)
			+ lids * m * (look(1.0, x + go(1.0, x)) - rest);
		face_ = rest + change;
		// Round the mouth, the filmed face alone; everywhere else, the photograph with the change laid over it.
		mouth = smoothstep(0.58, 0.66, f.y) * smoothstep(0.0, 0.3, a.x + a.y + a.z + a.w) * smoothstep(0.16, 0.30, e.x) * smoothstep(0.06, 0.16, e.y);
		uv = UV - w * face.zw;
	}
	vec4 c = texture(body, uv);
	c.rgb = pow(max(c.rgb, vec3(0.0)), vec3(1.0 / 2.2));
	c.rgb = mix(c.rgb + change, face_, mouth);
	c.rgb = pow(max(c.rgb, vec3(0.0)), vec3(2.2));
	float gone = smoothstep(vn(UV * vec2(9.0, 13.0)) * 0.75 + 0.05, vn(UV * vec2(9.0, 13.0)) * 0.75 + 0.2, lost * 1.1);
	c.rgb = mix(c.rgb, vec3(0.93, 0.92, 0.88), gone);
	// A round-shouldered normal from the relief, so sun and lamps fall across them believably.
	vec2 px = vec2(1.0 / 96.0, 1.0 / 138.0);
	float dx = textureLod(relief, UV + vec2(px.x, 0.0), 1.0).r - textureLod(relief, UV - vec2(px.x, 0.0), 1.0).r;
	float dy = textureLod(relief, UV + vec2(0.0, px.y), 1.0).r - textureLod(relief, UV - vec2(0.0, px.y), 1.0).r;
	vec2 lean = vec2(-dx, dy) * 3.0;
	lean *= min(1.0, 0.75 / max(length(lean), 0.001)) * smoothstep(0.10, 0.34, textureLod(relief, UV, 0.0).r);
	vec3 n = normalize(vec3(lean, 1.0));
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(n, 0.0)).xyz);
	ALBEDO = c.rgb * (1.0 - own) * gain;
	EMISSION = c.rgb * own * key * gain + vec3(0.9) * gone * 0.4;
	ROUGHNESS = 0.85;
#ifdef EDGE
	ALPHA = edge;
#endif
}
