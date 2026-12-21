shader_type spatial;
render_mode diffuse_burley;
uniform int island;
uniform bool inverted_pool=false;
uniform sampler2D brush:source_color,repeat_enable,filter_linear_mipmap;
uniform float discharge=0.;
uniform sampler2D skies:source_color,repeat_disable,filter_linear_mipmap;
uniform sampler2D tracks:repeat_disable,filter_linear;
uniform vec2 track_center;
varying vec3 pos;
#include "res://shaders/field_motion.gdshaderinc"
// Glints stay fixed to the surface as the camera moves. Stagger their peaks
// and soften the small points at distance to avoid a field of flickering pixels.
float glints(vec2 q){
 vec2 tile=floor(q);
 vec2 seed=fract(sin(vec2(dot(tile,vec2(17.2,38.1)),dot(tile,vec2(71.3,9.7))))*1423.);
 vec2 d=abs(fract(q)-(.21+.58*seed));
 float w=max(.012,fwidth(q.x)+fwidth(q.y));
 float pulse=smoothstep(.72,1.,sin(TIME*1.6+seed.x*29.));
 float star=1.-smoothstep(.017,.017+w,min(d.x,d.y)+.14*max(d.x,d.y));
 return star*pulse*seed.y*(1.-smoothstep(.035,.13,w));
}
void vertex(){pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
 vec2 q=pos.xz;
 float fleck=texture(brush,q*.083).r;
 float wave=sin(q.x*.4+sin(q.y*.17)*1.8);
 vec3 ray=normalize(pos-CAMERA_POSITION_WORLD);
 float u=.5+atan(ray.x,abs(ray.z)+.001)/PI;
 vec3 ground=vec3(.21,.125,.045)*(.74+fleck*3.);
 vec3 shine=vec3(0.);
 float rough=.88;
 if(island==1){
  float lane=q.x+sin(q.y*.062)*9.;
  float t=sin(lane*1.16+sin(q.y*.13)*2.+fleck);
  float flow=pow(.5+.5*sin(lane*5.2+q.y*.38+TIME*2.7+t*4.),5.);
  ground=mix(vec3(.023,.026,.165),vec3(.125,.205,.76),t*.5+.5)*(.72+fleck*4.);
  shine=vec3(.09,.21,.56)*flow+vec3(.04,.04,.16);
  shine+=vec3(.11,.38,.55)*smoothstep(.72,.97,cos(lane*.61));
  // Twin filaments follow the same bends as the cobalt current.
  float band=cos(lane*.61);
  float filament=1.-smoothstep(.012,.036+fwidth(band),abs(band-.87));
  float stream=smoothstep(.4,.96,sin(q.y*.91+TIME*3.4+floor(lane*.097+.5)*7.));
  shine+=vec3(.23,.71,.86)*filament*(.14+.66*stream);
  rough=.42;
 }else if(island==2){
  ground=vec3(.097,.135,.153)*(.37+fleck*8.+.17*wave);
  shine=vec3(.036,.054,.062)*smoothstep(.05,.13,fleck);
  float seam=abs(wave+sin(q.y*.6+fleck*5.));
  float vein=1.-smoothstep(.015,.095+fwidth(seam),seam);
  shine+=vec3(.028,.046,.078)+vec3(.07,.18,.26)*vein*(.55+.45*sin(q.y*.34+TIME*.85));
  rough=.68;
 }else if(island==3){
  float crack=abs(sin(q.x*.28+sin(q.y*.44)+fleck*1.6)+cos(q.y*.25+q.x*.3));
  vec3 ice=texture(skies,vec2(u,(2.86-clamp(-ray.y*.85,0.,.82))/4.)).rgb;
  ground=vec3(.066,.24,.4)+fleck*1.15;
  shine=ice*.32+vec3(.04,.54,.87)*(.135+.76*(1.-smoothstep(.008,.065,crack)));
  vec2 deep=q+ray.xz*.52;
  float frost=abs(sin(deep.x*1.19+sin(deep.y*.74)*2.)+cos(deep.y*1.35+deep.x*.69));
  ground*=.86+.14*smoothstep(.0,.32,frost);
  shine+=vec3(.32,.54,.71)*(1.-smoothstep(.01,.055+fwidth(frost),frost))*(1.-smoothstep(.12,.62,crack))*.38;
  shine+=vec3(1.,1.24,1.42)*glints(q*.82);
  rough=.22;
 }else if(island==4){
  vec2 panel=fract(q/vec2(3.2,2.1)); vec2 edge=min(panel,1.-panel);
  float joint=smoothstep(.003,.018,min(edge.x,edge.y));
  float stud=1.-smoothstep(.014,.023,length((edge-.055)*vec2(1.4,1.)));
  ground=mix(vec3(.046,.047,.048),vec3(.33,.145,.041),smoothstep(.035,.18,fleck))*joint+stud*.16;
  float oil=smoothstep(.0,.32,sin(q.x*.41)+cos(q.y*.36)+wave*.32);
  shine=vec3(.39,.181,.027)*oil*joint*(.31+discharge*(.36+fleck));
  // Scuffed diagonal paint along the lip of occasional steel panels.
  vec2 plate=floor(q/vec2(3.2,2.1));
  float worn=step(.73,fract(dot(plate,vec2(.31,.77))))*smoothstep(.045,.15,fleck);
  float stripe=step(.5,fract(q.x*2.35+q.y*2.35))*step(panel.y,.13)*joint;
  ground=mix(ground,vec3(.86,.43,.042),worn*stripe*.78);
  shine+=vec3(.045,.065,.09)*oil*joint*(.5+.5*cos(fleck*40.+wave*3.));
  rough=.66-oil*.37;
 }else if(island==5){
  vec2 uv=(q-track_center)/64.+.5;
  float wake=texture(tracks,uv).r;
  float ripple=sin(q.y*3.1+wave*4.+TIME*1.7)+sin(q.x*2.8+q.y*2.-TIME);
  float v=.88-clamp((inverted_pool?ray.y:-ray.y)*.99,0.,.81);
  vec2 refl=vec2(u,v)+vec2(.002,.007)*ripple*(1.+wake*4.);
  vec3 hit=impact_wave(q);
  refl+=hit.xy*.012;
  vec3 reflected=texture(skies,vec2(refl.x,clamp(refl.y,.024,.97)/3.)).rgb;
  ground=vec3(.017,.041,.087)+.09*fleck;
  shine=reflected*vec3(.51,.65,.85)+vec3(.12,.27,.39)*wake*pow(.5+.25*ripple,2.);
  shine+=reflected*hit.z*(.25+.09*ripple);
  float crest=abs(ripple+.36*sin(q.x*3.2+q.y*.77+TIME));
  float lace=1.-smoothstep(.045,.16+fwidth(crest),crest);
  shine+=vec3(.16,.59,.78)*wake*lace+vec3(.62,.85,1.)*glints(q*.68)*.78;
  rough=.18;
 }
 ALBEDO=ground;
 if(island==6) ALBEDO*=cloud_light(q,TIME);
 EMISSION=shine;
 ROUGHNESS=rough;
 SPECULAR=.24;
}
