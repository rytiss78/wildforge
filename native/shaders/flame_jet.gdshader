shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never;
uniform float reach;
uniform float spread;
uniform float fade=1.;
uniform bool gold=false;
varying float seed;
void vertex(){
 seed=VERTEX.x*13.;
 float a=VERTEX.x*spread*.93;
 float u=UV.x;
 float pulse=sin(u*18.-TIME*26.+seed);
 float w=(.085+u*(.65+spread*.5))*(1.+.17*pulse)*UV.y;
 vec3 side=vec3(cos(a),0.,sin(a));
 vec3 lift=vec3(0.,1.,0.);
 vec3 axis=vec3(sin(a),0.,-cos(a));
 VERTEX=axis*reach*u+mix(side,lift,VERTEX.y)*w+lift*u*(.25+.32*pulse)+side*u*.14*sin(seed-TIME*19.+u*12.);
}
void fragment(){
 vec2 p=UV;
 float wave=p.x*23.-TIME*29.+seed;
 float edge=abs(p.y+.15*sin(wave))+.15*sin(wave*1.6)+.08*cos(4.*wave+p.y*7.)+pow(p.x,3.)*1.04;
 float hot=edge*.65+p.x*.78;
 vec3 c=mix(vec3(1.,.04,.008),vec3(1.,.29,.012),1.-smoothstep(.96-.035,.96+.035,hot));
 c=mix(c,vec3(1.,.77,.06),1.-smoothstep(.71-.035,.71+.035,hot));
 c=mix(c,vec3(1.,.98,.65),1.-smoothstep(.43-.035,.43+.035,hot));
 c=mix(c,gold?vec3(1.,.65,.04):vec3(.69,.018,.004),smoothstep(.765,.815,edge));
 ALBEDO=c;
 ALPHA=(1.-smoothstep(.86,.95,edge))*fade*(.96-.55*p.x);
}
