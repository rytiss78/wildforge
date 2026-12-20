shader_type spatial;
render_mode unshaded,cull_disabled,shadows_disabled;
uniform float swarm_time=0.;
varying float flash;
varying vec3 enamel;
void vertex(){
	float remaining=clamp(1.0-(swarm_time-INSTANCE_CUSTOM.w)*5.,0.,1.);
	vec3 offset=INSTANCE_CUSTOM.xyz*remaining;
	float spin=length(offset)/max(.1,length(MODEL_MATRIX[0].xyz));
	VERTEX.xy=mat2(vec2(cos(spin),sin(spin)),vec2(-sin(spin),cos(spin)))*VERTEX.xy;
	VERTEX+=transpose(mat3(MODEL_MATRIX))*offset/max(.01,dot(MODEL_MATRIX[0].xyz,MODEL_MATRIX[0].xyz));
	flash=COLOR.a;
	enamel=COLOR.rgb;
}
void fragment(){
	vec3 lit=enamel*(1.0+1.25*smoothstep(.5,.96,enamel.r+enamel.g*.5+enamel.b*.8));
	ALBEDO=mix(lit,vec3(1.7,1.56,1.29),flash);
}
