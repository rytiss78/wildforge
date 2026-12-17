shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never;
uniform vec4 danger:source_color;
void fragment(){
 float d=abs(UV.x*2.-1.);
 float chevron=fract(UV.y*5.+d*.36-TIME*2.);
 float mark=step(.73,chevron)*step(d,.72);
 ALBEDO=mix(danger.rgb,vec3(1.,.72,.39),mark);
 ALPHA=.37+.5*max(mark,step(.88,d));
}
