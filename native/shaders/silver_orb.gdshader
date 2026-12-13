shader_type spatial;
render_mode unshaded,fog_disabled;
uniform sampler2D reflection:source_color,repeat_disable,filter_linear;
void fragment(){
 vec3 n=normalize(NORMAL);
 vec2 uv=.5+vec2(-n.x,-n.y)*(.38+.12*length(n.xy));
 vec3 world=texture(reflection,uv).rgb;
 float rim=pow(1.-clamp(dot(n,VIEW),0.,1.),2.);
 float glint=pow(max(0.,dot(n,normalize(vec3(.52,.63,.54)))),24.);
 ALBEDO=world*1.35+vec3(.07,.115,.15)+vec3(.5,.71,.86)*rim+glint*.62;
}
