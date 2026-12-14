shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
varying vec2 world_xz;
void vertex(){
 world_xz=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
}
void fragment(){
 vec2 p=world_xz*1.6;
 vec2 cell=floor(p);
 vec2 seed=fract(sin(vec2(dot(cell,vec2(13.13,71.5)),dot(cell,vec2(29.3,17.4))))*4375.);
 float t=fract(TIME*(.55+seed.y)+seed.x);
 float r=length(fract(p)-.25-.5*seed);
 float width=max(.021,fwidth(r));
 float ring=1.-smoothstep(.0,width,abs(r-.22*t));
 ALBEDO=vec3(.69,1.42,1.65);
 ALPHA=ring*sin(t*PI)*(1.-smoothstep(.67,1.,abs(UV.x)))*(1.-smoothstep(.07,.26,width));
}
