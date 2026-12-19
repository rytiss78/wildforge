shader_type spatial;
render_mode unshaded,cull_disabled;
uniform vec4 color:source_color=vec4(.72,.18,.15,1.0);
uniform float fade=1.0;
uniform bool toxic=false;
uniform bool splatter=false;
void fragment(){
 vec2 p=(UV-.5)*2.0;
 float coverage=1.0;
 if(splatter){
  float angle=atan(p.y,p.x);float edge=.38+.13*sin(angle*7.0)+.08*cos(angle*11.0);
  coverage=1.0-smoothstep(edge-.025,edge,length(p));
  for(int i=0;i<6;i++){float a=float(i)*2.4;vec2 drop=vec2(cos(a),sin(a))*.68;coverage=max(coverage,1.0-smoothstep(.075,.11,length(p-drop)));}
 }
 vec3 ink=color.rgb;
 if(!splatter){
  float edge=smoothstep(.65,.97,abs(p.y));
  ink=mix(color.rgb,toxic ? vec3(.05,.52,.025) : vec3(1.0,.31,.035),edge);
  if(toxic){
   float vein=sin(p.x*24.+p.y*4.+fade*6.);
   ink=mix(ink,vec3(.88,1.,.26),smoothstep(.72,1.,vein)*.66);
  }
  EMISSION=ink*.5*fade;
 }
 ALBEDO=ink;ALPHA=coverage*color.a*fade;
}
