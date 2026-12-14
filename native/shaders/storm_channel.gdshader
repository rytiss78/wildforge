shader_type spatial;
render_mode unshaded, blend_add, fog_disabled, depth_draw_never;
uniform float strength=0.;
void fragment(){
 ALBEDO=vec3(9.,7.3,2.4);
 ALPHA=strength;
}
