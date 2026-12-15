shader_type spatial;
render_mode unshaded,blend_add,cull_disabled,depth_draw_never,fog_disabled;
varying vec3 pos;
uniform float travel=0.;
void vertex(){pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
 vec3 ray=normalize(pos-CAMERA_POSITION_WORLD);
 float line=exp(-abs(ray.y)*33.);
 float t=length(pos.xz-MODEL_MATRIX[3].xz);
 float step_glow=exp(-abs(t-1.08)*11.)+exp(-t*.72)*.44;
 // A second moving plane of light passes underneath the transparent floor.
 vec2 flow=pos.xz+vec2(2.4,-5.7)*travel;
 vec2 cell=floor(flow*.37);
 vec2 offset=fract(sin(vec2(dot(cell,vec2(23.23,41.72)),dot(cell,vec2(67.52,17.13))))*3465.8);
 vec2 delta=fract(flow*.37)-(.24+.52*offset);
 delta.x+=delta.y*.42;
 float dust=exp(-dot(delta*vec2(52.,9.),delta*vec2(52.,9.)))*offset.x;
 float current=sin(flow.y*.38+flow.x*.92+sin(pos.x*.3+travel)*.8);
 float wake=exp(-abs(current)*23.)*.12;
 float fade=1.-smoothstep(20.,57.,t);
 // A fainter second layer of stars gives the transparent deck depth.
 vec2 far_flow=(pos.xz+ray.xz*4.+vec2(.72,-1.7)*travel)*.61;
 vec2 id=floor(far_flow);
 float seed=fract(sin(dot(id,vec2(71.6,37.2)))*2457.);
 vec2 spark=fract(far_flow)-vec2(.18+.64*seed,.2+.6*fract(seed*9.));
 float far_dust=exp(-dot(spark,spark)*615.)*(.25+.22*sin(seed*51.+travel*1.35));
 ALBEDO=mix(vec3(.43,.62,1.),vec3(.94,.48,1.),.5+.5*current);
 ALPHA=(line*.75+step_glow*.58+.014+(dust*.83+wake+far_dust)*fade)*(1.-smoothstep(110.,185.,t));
}
