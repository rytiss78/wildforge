shader_type spatial;
render_mode unshaded;
uniform sampler2D sky : source_color, filter_linear_mipmap;
uniform float fill = 1.;
uniform float hit;
uniform vec4 liquid_color : source_color;
varying vec3 sphere;
void vertex(){ sphere = normalize(VERTEX); }
void fragment(){
	vec2 p = sphere.xy;
	float edge = pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
	float level = .5+.5*p.y+.009*sin(13.*p.x+TIME*2.)*sin(fill*3.14159);
	float wet = smoothstep(-.006,.006,fill-level);
	vec2 uv = vec2(.5+p.x*.42+.03*sin(TIME*.16),(2.5-p.y*.44)/3.);
	vec3 nebula = texture(sky,uv).rgb;
	vec2 cell = p*39.;
	float star = fract(sin(dot(floor(cell),vec2(12.9898,78.233)))*43758.);
	float light = smoothstep(.91,1.,star)*(1.-smoothstep(.0,.11,length(fract(cell)-.5)));
	vec3 glass = vec3(.022,.009,.057)+.07*nebula;
	vec3 galaxy = vec3(.065,.012,.22)+nebula*vec3(.82,.51,1.3)+light*1.6;
	vec3 line = (liquid_color.rgb+vec3(.48))*(1.-smoothstep(.002,.016,abs(level-fill)))*step(.001,fill);
	ALBEDO = mix(glass,galaxy,wet)+line+edge*vec3(.62,.44,1.)+hit*.72;
}
