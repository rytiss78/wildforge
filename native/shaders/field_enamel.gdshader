shader_type spatial;
render_mode diffuse_burley;
uniform sampler2D grain : source_color, repeat_enable, filter_linear_mipmap;
uniform bool matte = false;
varying vec3 local;
void vertex() { local = VERTEX; }
void fragment() {
	vec2 uv = vec2(local.x + local.z*.68,local.y - local.z*.38);
	float stain = texture(grain,uv*.84).r;
	float brush = texture(grain,uv*vec2(.75,4.0)).r;
	float rim = pow(1.0-clamp(dot(NORMAL,VIEW),0.,1.),3.);
	vec3 dye = pow(COLOR.rgb,vec3(2.2));
	float metal = smoothstep(.32,.68,dye.r)*smoothstep(.17,.42,dye.g)*(1.-smoothstep(.11,.33,dye.b));
	vec3 paint = dye * clamp(.72+stain*3.2+brush*1.6,.68,1.35);
	ALBEDO = paint;
	METALLIC = matte ? 0.0 : .05+.45*metal;
	SPECULAR = matte ? .14 : .5;
	ROUGHNESS = matte ? .91 : clamp(.72-.3*metal-brush,.31,.74);
	EMISSION = matte ? paint*(.045+.06*rim) : paint*(.25+.52*rim) + vec3(.12,.17,.19)*rim;
	if (COLOR.a<.6) EMISSION += paint*1.8;
}
