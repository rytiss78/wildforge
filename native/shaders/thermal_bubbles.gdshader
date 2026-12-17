shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
varying vec2 world_xz;
void vertex(){
 world_xz=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
}
void fragment(){
 float edge=abs(UV.x);
 float stream=sin(world_xz.y*1.6+world_xz.x*.65-TIME*3.+edge*7.);
 ALBEDO=mix(vec3(.34,.84,1.),vec3(1.,.84,.5),edge);
 ALPHA=(.12+.55*smoothstep(.72,.93,stream))*smoothstep(.4,.8,edge)*(1.-smoothstep(.91,1.,edge));
}
