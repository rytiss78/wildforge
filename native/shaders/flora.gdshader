shader_type spatial;
render_mode diffuse_toon, cull_disabled;
uniform float wind_strength=1.0;
uniform vec3 hero;
uniform bool mineral=false;
varying float light_wave;
varying float height_blend;
void vertex(){
 vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
 height_blend=clamp(UV.y,0.0,1.0);
 VERTEX.x+=sin(TIME*1.7+p.x*.7+p.z*.3)*height_blend*height_blend*.075*wind_strength;
 light_wave=.5+.5*sin(p.x*.31+p.z*.17-TIME*1.23+sin(p.z*.24));
 if (wind_strength>2.0){
  vec3 d=p-hero;
  float part=1.-smoothstep(.25,1.55,length(d));
  vec3 gust=vec3(.12+.26*light_wave,0.,.065);
  vec3 push=vec3(d.x,-.43,d.z)*part;
  VERTEX+=transpose(mat3(MODEL_MATRIX))*(gust+push)*height_blend*height_blend;
 }
 VERTEX.z+=cos(TIME*1.2+p.z*.4)*height_blend*height_blend*.04*wind_strength;
}
void fragment(){
 ALBEDO=COLOR.rgb*mix(.4,1.15,height_blend);
 EMISSION=COLOR.rgb*.06*height_blend;
 if (wind_strength>2.0){
  ALBEDO*=.91+.26*light_wave;
  if(UV.x>.5){
   ALBEDO=UV.x>.9?vec3(1.,.32,.014):mix(vec3(1.,.25,.04),vec3(1.,.91,.54),light_wave);
   EMISSION=ALBEDO*.23;
  }
 }
 if(mineral){
  EMISSION+=vec3(.09,.31,.52)*height_blend*height_blend*(.35+.65*light_wave);
 }
 ROUGHNESS=1.0;SPECULAR=0.0;
}
