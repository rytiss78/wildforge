shader_type spatial;
uniform bool red_moon=false;
render_mode diffuse_toon;
uniform sampler2D t0:source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D t1:source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D t2:source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D t3:source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D t4:source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D t5:source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D t6:source_color,filter_linear_mipmap,repeat_enable;
uniform float phase=0.0;
// Pixel-Destiny sweep (PLAN-hd-pixel task 6): nearest-sampled pixel textures
// replace the illustrated atlas in every realm; world.gd picks the pair that
// matches the realm's biome (index 7 = Red Moon arena).
uniform sampler2D pd_stone:source_color,filter_nearest_mipmap,repeat_enable;
uniform sampler2D pd_grain:source_color,filter_nearest_mipmap,repeat_enable;
uniform float pd_mode=0.0;
// One biome per map (big update MB): the whole island is this biome; -1 keeps
// the old seven slices with the forest in the middle.
uniform float map_biome=-1.0;
// Labyrinth walls share the ground, a shade darker so they read (Labyrinth).
uniform float shade=1.0;
#include "res://shaders/field_motion.gdshaderinc"
// Per-island coastline terms (RealmWorld.GRADE): 4-lobe, 6-lobe, radius shift.
uniform vec3 shape=vec3(0.0);
// Later islands look harsher: corruption darkens and tints the ground and opens
// glowing veins (violet on the second island, molten on the third).
uniform float corruption=0.0;
uniform vec3 vein_color:source_color=vec3(1.0,.35,.08);
uniform vec3 blight_tint:source_color=vec3(.5,.4,.6);
varying vec3 p;
void vertex(){p=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
// Task-6 sweep: one pixel-ground recipe for every biome. The stone face keys
// the dark facets and the grain texture the lit patches, both tinted by the
// biome's base color so each realm keeps its own hue. Clover Woods (b<=0.5)
// keeps its own tuned path below and never comes through here.
vec3 pd_ground(vec3 base) {
 vec3 stone=texture(pd_stone,p.xz*.045).rgb;
 float facet=smoothstep(.012,.28,dot(stone,vec3(.2126,.7152,.0722)));
 vec3 slate=mix(base*.5,base*1.9,facet);
 vec3 grain=texture(pd_grain,p.xz*.11).rgb;
 vec3 col=mix(base*.35,grain,.85);
 float islands=sin(p.x*.14+sin(p.z*.09)*2.0)+cos(p.z*.18+p.x*.03);
 return mix(slate,col,smoothstep(-.6,.75,islands)*.9);
}
vec3 biome_paint(float b,vec2 uv) {
 vec3 paint;vec3 base;
 // Junkyard Planet: rusty scrap ground with oily dark patches.
 if(b>5.5){paint=texture(t6,uv).rgb;base=mix(vec3(.13,.075,.035),vec3(.05,.045,.04),smoothstep(.3,.9,sin(p.x*.21+cos(p.z*.17)*2.0)*.5+.5));if(pd_mode>.5)return pd_ground(base);}
 else if(b>4.5){paint=texture(t5,uv).rgb;base=vec3(.075,.045,.13);if(pd_mode>.5)return pd_ground(base);}
 else if(b>3.5){paint=texture(t4,uv).rgb;base=vec3(.13,.05,.04);if(pd_mode>.5)return pd_ground(base);}
 else if(b>2.5){paint=texture(t3,uv).rgb;base=vec3(.15,.20,.21);if(pd_mode>.5)return pd_ground(base);}
 else if(b>1.5){paint=texture(t2,uv).rgb;base=vec3(.06,.075,.11);if(pd_mode>.5)return pd_ground(base);}
 else if(b>.5){paint=texture(t1,uv).rgb;base=vec3(.07,.14,.10);if(pd_mode>.5)return pd_ground(base);}
 else {
   vec3 stone=pd_mode>.5?texture(pd_stone,p.xz*.045).rgb:texture(t0,p.xz*.045).rgb;
   // Keep shadows legible while letting the painted stone and moss read at gameplay distance.
   float value=dot(stone,vec3(.2126,.7152,.0722));
   float facet=smoothstep(.012,.28,value);
   vec3 slate=mix(vec3(.035,.052,.065),vec3(.12,.16,.18),facet);
   float islands=sin(p.x*.14+sin(p.z*.09)*2.0)+cos(p.z*.18+p.x*.03);
   // Give the starting woods a readable green floor between the grass clumps.
   // The broad bands keep footpaths and the procedural stone facets visible.
   float moss=smoothstep(-.6,.75,islands);
   float detail=pd_mode>.5?texture(pd_grain,p.xz*.11).g:texture(t1,p.xz*.11).g;
   vec3 green=mix(vec3(.055,.15,.08),vec3(.12,.30,.16),detail);
   return mix(slate,green,moss*.90);
 }
 float wash=sin(uv.x*.57+sin(uv.y*.8))*.025+cos(uv.y*.66)*.02;
 float grain=dot(paint,vec3(.299,.587,.114));
 float texture_value=mix(.72,1.14,clamp(grain,0.0,1.0));
 return base*texture_value+vec3(wash*.5);
}
void fragment(){
 vec2 uv=p.xz*.042;
 // Seven slices (RealmWorld.BIOME_COUNT): TAU/7 = 0.8975979.
 float angle=mod(atan(p.z,p.x)+phase+6.2831853,6.2831853)/0.8975979;
 float index=min(floor(angle),6.0);float fraction=fract(angle);
 if(map_biome>=0.0){index=map_biome;fraction=.5;}
 float width=clamp(12.0/max(length(p.xz),1.0),.004,.20);
 vec3 paint;
 if (map_biome == 0.0) {
  // Keep the winding path bare. Match the meadow mask in GroundCover.
  vec3 earth=texture(t0,p.xz*.105).rgb;
  vec3 grain=texture(t0,vec2(p.z,-p.x)*.036).rgb;
  float bank=sin(p.x*.14+sin(p.z*.09)*2.0)+cos(p.z*.18+p.x*.03);
  float meadow=smoothstep(-.75,.6,bank+grain.r*2.0)*smoothstep(2.4,5.0,abs(p.x+sin(p.z*.035)*9.0));
  paint=mix(earth*vec3(.97,1.10,1.42)+grain*.29,earth*vec3(1.48,.46,.70)+grain*vec3(.48,.22,.3),meadow);
 } else {
  paint=biome_paint(index,uv);
 }
 if(fraction<width){paint=mix(biome_paint(mod(index+6.0,7.0),uv),paint,smoothstep(-width,width,fraction));}
 else if(fraction>1.0-width){paint=mix(paint,biome_paint(mod(index+1.0,7.0),uv),smoothstep(1.0-width,1.0+width,fraction));}
 if(map_biome<0.0 && length(p.xz)<69.0) paint=mix(biome_paint(0.0,uv),paint,smoothstep(61.0,69.0,length(p.xz)));
 float path=1.0-smoothstep(2.2,3.5,abs(p.x+sin(p.z*.035)*9.0));
 float a=atan(p.z,p.x);
 float coast=344.0+24.0*sin(3.0*(a+phase))+14.0*sin(5.0*(a-phase))+8.0*cos(7.0*(a+phase*.5))+shape.x*sin(4.0*(a-phase*1.3))+shape.y*sin(6.0*(a+phase))+shape.z;
 paint=mix(paint,vec3(.075,.061,.043),smoothstep(coast-22.0,coast-3.0,length(p.xz)));
 vec3 glow=vec3(0.0);
 if(corruption>0.0){
  float value=dot(paint,vec3(.299,.587,.114));
  paint=mix(paint,blight_tint*value*1.3,corruption*.55)*(1.0-corruption*.22);
  // Thin cracks: zero lines of a warped sine field, kept to a pixel-ish width
  // with fwidth, and only in patches so most ground stays readable.
  float crack=abs(sin(p.x*.19+sin(p.z*.11)*2.4)*cos(p.z*.15+sin(p.x*.09)*1.9));
  float thin=fwidth(crack)*1.2+.004;
  float field=smoothstep(.55,.8,sin(p.x*.031+1.7)*cos(p.z*.027-.6)*.5+.5);
  float vein=(1.0-smoothstep(thin*.5,thin,crack))*field*smoothstep(0.0,.35,corruption);
  float scorch=(1.0-smoothstep(thin,thin*5.0,crack))*field;
  paint=mix(paint,vec3(.03,.015,.02),max(vein,scorch*.35*corruption));
  glow=vein_color*vein*(.6+corruption*.7)*(.8+.2*sin(TIME*1.3+p.x*.05));
 }
 // The Red Moon arena keeps its ember-red base, but through the same pixel
 // recipe as the other realms (task-6 sweep; pair index 7, crimson family).
 if(red_moon) paint=pd_mode>.5?pd_ground(vec3(.24,.055,.035)):vec3(.16,.045,.027)*(0.7+texture(t2,uv).r*.5);
 ALBEDO=mix(paint,paint*1.06+vec3(.012,.008,.002),path*.4)*shade;ROUGHNESS=1.0;SPECULAR=0.0;EMISSION=red_moon?vec3(0.0):glow;
 if(!red_moon) ALBEDO*=cloud_light(p.xz,TIME);
}
