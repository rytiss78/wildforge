shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
varying float phase;
void vertex(){
 phase=MODEL_MATRIX[3].x*.73;
 MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
}
float hash2(vec2 p){
 return fract(sin(dot(p,vec2(23.6,79.8)))*4637.);
}
float soot(vec2 p){
 vec2 i=floor(p),u=smoothstep(vec2(0.),vec2(1.),fract(p));
 return mix(mix(hash2(i),hash2(i+vec2(1,0)),u.x),mix(hash2(i+vec2(0,1)),hash2(i+1.),u.x),u.y);
}
void fragment(){
 float h=1.-UV.y;
 vec2 p=vec2(UV.x*6.+phase,h*8.-TIME*.95);
 float f=soot(p)*.61+soot(p*2.35)*.27+soot(p*5.7)*.12;
 float drift=.16*h*h+.055*sin(6.*h-TIME*.71+phase);
 float d=abs(UV.x-.39-drift)/(.09+.33*h);
 float plume=smoothstep(.03,.46,f-d*.65)*smoothstep(.0,.13,h)*(1.-smoothstep(.44,1.,h));
 ALBEDO=mix(vec3(.24,.119,.052),vec3(.023,.016,.018),f);
 ALPHA=plume*.88*smoothstep(4.,14.,-VERTEX.z);
}
