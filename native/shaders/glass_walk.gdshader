shader_type spatial;
render_mode unshaded,blend_add,cull_disabled,depth_draw_never,fog_disabled;
varying vec3 pos;
void vertex(){pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
 vec3 ray=normalize(pos-CAMERA_POSITION_WORLD);
 float line=exp(-abs(ray.y)*33.);
 float t=length(pos.xz-MODEL_MATRIX[3].xz);
 float step_glow=exp(-abs(t-1.08)*11.)+exp(-t*.72)*.44;
 ALBEDO=vec3(.65,.46,1.);
 ALPHA=(line*.75+step_glow*.58+.019)*(1.-smoothstep(110.,185.,t));
}
