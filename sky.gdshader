shader_type sky;
uniform sampler2D grain: repeat_enable, filter_linear_mipmap;
void sky(){
	vec3 dir=EYEDIR;
	vec3 sun=normalize(vec3(-.55,.26,-1.));
	float x=max(dir.y,.0);
	float a=max(dot(dir,sun),0.);
	vec3 sky=mix(vec3(.97,.75,.54),vec3(.075,.29,.48),smoothstep(-.08,.54,x));
	sky+=vec3(.42,.23,.1)*pow(a,8.);
	vec2 uv=dir.xz/(x+.04)*.057;
	float n=texture(grain,uv).r*.72+texture(grain,uv*2.41).r*.28;
	float clouds=smoothstep(.46,.62,n)*smoothstep(.02,.18,x);
	sky=mix(sky,mix(vec3(.98,.88,.78),vec3(.43,.55,.65),smoothstep(.53,.78,n)),clouds*.8);
	COLOR=sky+vec3(1.,.73,.39)*(pow(a,54.)*.45+smoothstep(.9994,.9996,a)*2.3);
}
