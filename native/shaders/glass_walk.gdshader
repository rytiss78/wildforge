shader_type spatial;
render_mode unshaded,blend_add,cull_disabled,depth_draw_never,fog_disabled;
varying vec2 pos;
uniform float travel=0.;
uniform vec4 contacts[16];
uniform int count=0;
void vertex(){pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;}
void fragment(){
 float light=0.;
 for(int i=0;i<count;i++){
  vec4 c=contacts[i];
  vec2 p=(pos-c.xy)/c.z;
  float r=length(p);
  if(r<1.25){
   float glint=.5+.5*cos(p.x*7.+p.y*4.+travel*2.);
   float rim=1.-smoothstep(.012,.065,abs(r-1.));
   light=max(light,c.w*(rim*(.28+.72*glint)+.21*(1.-smoothstep(.0,1.2,r))));
  }
 }
 ALBEDO=mix(vec3(.36,.6,1.),vec3(.87,.97,1.),light);
 ALPHA=light;
}
