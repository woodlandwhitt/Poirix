shader_type spatial;
render_mode cull_disabled;
varying vec3 wp;
float waves(vec2 p) {
	return .052*sin(p.x*1.4+TIME*1.1+sin(p.y*.7))+.045*sin(p.y*2.1+TIME*1.33)+.016*sin(p.y*5.0+p.x*3.2+TIME*2.9);
}
void vertex(){
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	VERTEX.y+=waves(wp.xz);
}
void fragment(){
	vec2 p=wp.xz;
	float d=length(p-CAMERA_POSITION_WORLD.xz);
	float h=waves(p);
	vec3 n=normalize(vec3(h-waves(p+vec2(.06,0.)),.06,h-waves(p+vec2(0.,.06))));
	float shore=min(length(p-vec2(0.,20.)),length(p+vec2(0.,17.)))-15.;
	vec3 v=normalize(CAMERA_POSITION_WORLD-wp);
	float fr=pow(1.-clamp(dot(v,n),0.,1.),3.);
	vec3 refl=reflect(-v,n);
	float sun=pow(max(0.,dot(refl,normalize(vec3(-.55,.26,-1.)))),110.);
	float froth=1.-smoothstep(.12,1.12,abs(shore+h*4.+sin(p.x*3.0+p.y*2.+TIME)*.13));
	vec3 sea=mix(vec3(.025,.34,.36),vec3(.014,.15,.22),smoothstep(.1,6.,shore));
	ALBEDO=mix(sea,vec3(.35,.54,.63),fr*.74)+froth*.48;
	EMISSION=vec3(1.,.62,.27)*sun*1.15+vec3(.01,.07,.08);
	NORMAL=normalize((VIEW_MATRIX*vec4(n,0.)).xyz);
	ROUGHNESS=.38;
}
