float cloud_light(vec2 p,float t){
 vec2 drift=p-vec2(2.4,1.1)*t;
 float cover=sin(drift.x*.084+sin(drift.y*.071))+cos(drift.y*.125+drift.x*.034);
 return 1.-.13*smoothstep(-.35,1.55,cover);
}

uniform int wave_count=0;
uniform vec4 waves[3];
// World XZ, radius, normalized age. Use the strongest displacement at crossings.
vec3 impact_wave(vec2 p){
 vec3 bend=vec3(0.);
 for(int i=0;i<wave_count;i++){
  vec4 w=waves[i];
  vec2 offset=p-w.xy;
  float r=length(offset);
  float front=w.z*w.w*(2.-w.w);
  float strength=(1.-smoothstep(.08,.84,abs(r-front)))*(1.-smoothstep(.35,1.,w.w));
  if(strength>bend.z) bend=vec3(offset/max(r,.1)*strength,strength);
 }
 return bend;
}
