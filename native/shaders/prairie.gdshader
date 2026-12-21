shader_type spatial;
render_mode cull_disabled,unshaded;
#include "res://shaders/field_motion.gdshaderinc"
uniform sampler2D tracks:repeat_disable,filter_linear;
uniform vec2 track_center;
varying vec3 wheat;
void vertex(){
 vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 vec2 uv=(p.xz-track_center)/64.+.5;
 vec3 influence=textureLod(tracks,uv,0.).rgb;
 float wind=sin(p.x*.62+TIME*1.41+sin(p.z*.33))+sin(p.z*.43+TIME*.75);
 float gust=smoothstep(.35,1.,sin(p.x*.19+p.z*.24-TIME*1.65+sin(p.z*.13)));
 wind+=gust*.85;
 float bend=max(influence.r*.58,max(influence.g,influence.b));
 VERTEX.xz+=UV.y*vec2(.13*wind+bend*.66,bend*.58+.09*sin(p.z+TIME));
 VERTEX.y*=1.-bend*.93;
 vec3 hit=impact_wave(p.xz);
 VERTEX.xz+=UV.y*hit.xy*.86;
 VERTEX.y*=1.-hit.z*.65;
 float shade=.45+.21*sin(p.x*.28+p.z*.17)+.13*wind+.15*UV.x;
 wheat=mix(vec3(.095,.064,.029),mix(vec3(.38,.22,.059),vec3(.99,.78,.39),shade),pow(UV.y,.82));
 wheat+=smoothstep(.88,1.,UV.y)*vec3(.15,.16,.13);
 wheat+=vec3(.27,.18,.055)*gust*UV.y*(1.-bend);
 wheat*=cloud_light(p.xz,TIME);
}
void fragment(){ALBEDO=wheat;}
