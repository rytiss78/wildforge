shader_type spatial;
render_mode diffuse_burley;
uniform int island;
uniform sampler2D brush:source_color,repeat_enable,filter_linear_mipmap;
uniform float discharge=0.;
uniform sampler2D skies:source_color,repeat_disable,filter_linear_mipmap;
uniform sampler2D tracks:repeat_disable,filter_linear;
uniform vec2 track_center;
varying vec3 pos;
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
  rough=.42;
 }else if(island==2){
  ground=vec3(.097,.135,.153)*(.37+fleck*8.+.17*wave);
  shine=vec3(.036,.054,.062)*smoothstep(.05,.13,fleck);
 }else if(island==3){
  float crack=abs(sin(q.x*.28+sin(q.y*.44)+fleck*1.6)+cos(q.y*.25+q.x*.3));
  vec3 ice=texture(skies,vec2(u,(2.86-clamp(-ray.y*.85,0.,.82))/4.)).rgb;
  ground=vec3(.066,.24,.4)+fleck*1.15;
  shine=ice*.32+vec3(.04,.54,.87)*(.135+.76*(1.-smoothstep(.008,.065,crack)));
  rough=.22;
 }else if(island==4){
  vec2 panel=fract(q/vec2(3.2,2.1)); vec2 edge=min(panel,1.-panel);
  float joint=smoothstep(.003,.018,min(edge.x,edge.y));
  float stud=1.-smoothstep(.014,.023,length((edge-.055)*vec2(1.4,1.)));
  ground=mix(vec3(.046,.047,.048),vec3(.33,.145,.041),smoothstep(.035,.18,fleck))*joint+stud*.16;
  float oil=smoothstep(.0,.32,sin(q.x*.41)+cos(q.y*.36)+wave*.32);
  shine=vec3(.39,.181,.027)*oil*joint*(.31+discharge*(.36+fleck));
  rough=.66-oil*.37;
 }else if(island==5){
  vec2 uv=(q-track_center)/64.+.5;
  float wake=texture(tracks,uv).r;
  float ripple=sin(q.y*3.1+wave*4.+TIME*1.7)+sin(q.x*2.8+q.y*2.-TIME);
  float v=.88-clamp(-ray.y*.99,0.,.81);
  vec2 refl=vec2(u,v)+vec2(.002,.007)*ripple*(1.+wake*4.);
  vec3 reflected=texture(skies,vec2(refl.x,clamp(refl.y,.024,.97)/3.)).rgb;
  ground=vec3(.017,.041,.087)+.09*fleck;
  shine=reflected*vec3(.51,.65,.85)+vec3(.12,.27,.39)*wake*pow(.5+.25*ripple,2.);
  rough=.18;
 }
 ALBEDO=ground;
 EMISSION=shine;
 ROUGHNESS=rough;
 SPECULAR=.24;
}
