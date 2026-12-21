shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grain : source_color, repeat_enable, filter_linear_mipmap;
varying vec3 local;
varying vec3 normal_local;
void vertex(){
	local=VERTEX;
	normal_local=NORMAL;
}
void fragment(){
	vec3 w=pow(abs(normal_local),vec3(5.0));
	w/=max(dot(w,vec3(1.0)),.001);
	vec3 p=local*.58;
	float wear=dot(w,vec3(texture(grain,p.zy).r,texture(grain,p.xz).r,texture(grain,p.xy).r));
	vec3 base=pow(COLOR.rgb,vec3(2.2));
	float glow=1.0-step(.65,COLOR.a);
	float rim=pow(1.0-clamp(abs(dot(NORMAL,VIEW)),0.0,1.0),3.0);
	ALBEDO=base*(.67+wear*1.6)+smoothstep(.38,.57,wear)*.09;
	ROUGHNESS=.64-wear*.36;
	METALLIC=.29;
	EMISSION=base*(glow*(2.5+.25*sin(TIME*3.0))+rim*.27+.065)+rim*vec3(.025,.037,.05);
}
