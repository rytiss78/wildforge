shader_type spatial;
render_mode unshaded,fog_disabled;
uniform sampler2D reflection:source_color,repeat_disable,filter_linear;
void fragment(){
 // Centre the live view on the lower hemisphere visible in chase mode.
 vec3 n=normalize(mat3(INV_VIEW_MATRIX)*NORMAL);
 vec3 axis=normalize(vec3(CAMERA_POSITION_WORLD.x-MODEL_MATRIX[3].x,0.,CAMERA_POSITION_WORLD.z-MODEL_MATRIX[3].z));
 vec3 right=normalize(cross(vec3(0.,1.,0.),axis));
 vec2 surface=vec2(dot(n,right),dot(n,axis)*.97+n.y*.235);
 vec2 uv=.5-surface*(.41+.052*dot(surface,surface));
 uv.y-=.088*(1.-smoothstep(.12,.58,surface.y));
 vec3 world=texture(reflection,uv).rgb;
 float edge=1.-clamp(dot(normalize(NORMAL),VIEW),0.,1.);
 float glint=pow(max(0.,dot(n,normalize(axis*.41+right*.53-vec3(0.,.75,0.)))),26.);
 float cloud=pow(1.+min(0.,n.y),2.);
 vec3 silver=mix(vec3(.035,.058,.081),vec3(.24,.32,.38),cloud);
 ALBEDO=world*1.22+silver+vec3(.32,.43,.54)*edge*edge+vec3(.63,.83,1.)*pow(edge,12.)+glint*.33;
}
