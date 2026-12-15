shader_type spatial;
render_mode unshaded,cull_disabled;
uniform int island;
uniform vec3 hero;
uniform float density=1.;
varying vec3 pigment;
void vertex(){
 vec3 home=MODEL_MATRIX[3].xyz;
 float seed=fract(dot(home,vec3(.317,.583,.721)));
 float t=TIME*(.78+.44*seed)+seed*31.;
 bool ray=island==1 || island==5;
 bool flake=island==3 || island==4;
 vec3 away=home-hero;
 float startle=1.-smoothstep(1.,5.,length(away.xz)+max(0.,abs(away.y)-3.));
 float size=(1.-smoothstep(29.,52.,distance(home,CAMERA_POSITION_WORLD)))*step(seed,density);
 size*=smoothstep(1.7,4.,distance(home,CAMERA_POSITION_WORLD));
 float flap=ray?.33*sin(t*2.7):.55+.81*sin(13.*t);
 float angle=flake?t*1.6:sign(VERTEX.x)*flap;
 VERTEX.xy=mat2(vec2(cos(angle),sin(angle)),vec2(-sin(angle),cos(angle)))*VERTEX.xy;
 float turn=t*.83;
 VERTEX.xz=mat2(vec2(cos(turn),sin(turn)),vec2(-sin(turn),cos(turn)))*VERTEX.xz;
 VERTEX*=size;
 VERTEX.xz+=vec2(-cos(turn),-sin(turn))*(ray?4.2:1.35);
 VERTEX.y+=sin(t*2.1)*.34+sin(t*.72)*.25;
 VERTEX+=transpose(mat3(MODEL_MATRIX))*vec3(away.x,2.,away.z)*startle;
 vec3 tint=seed>.56?vec3(1.,.64,.09):vec3(1.,.91,.54);
 if(island==1) tint=vec3(.34,.95,1.);
 if(island==2) tint=mix(vec3(.09,.74,.98),vec3(.69,.33,1.),seed);
 if(island==3) tint=vec3(.73,.96,1.);
 if(island==4) tint=mix(vec3(.33,.05,.01),vec3(1.,.59,.04),.5+.5*sin(t*3.));
 if(island==5) tint=vec3(.72,.48,1.);
 if(island==6) tint=seed>.5?vec3(.21,.39,1.):vec3(.99,.31,.06);
 pigment=UV.x<.3?vec3(.04,.017,.058):(UV.x>.9?vec3(1.):tint*(.85+.36*sin(t*3.)));
}
void fragment(){ALBEDO=pigment;}
