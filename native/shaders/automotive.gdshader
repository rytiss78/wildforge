shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform vec4 pigment:source_color;
uniform float gloss;
uniform float metal;
uniform float lamp;
uniform sampler2D sky:source_color,filter_linear,repeat_disable;
uniform bool glazing;
varying vec3 local;
void vertex(){local=VERTEX;}
void fragment(){
 vec3 n=normalize(NORMAL);
 vec3 r=normalize((INV_VIEW_MATRIX*vec4(reflect(-VIEW,n),0.)).xyz);
 float grazing=pow(1.-clamp(dot(n,VIEW),0.,1.),4.);
 // Clear lacquer catches the horizon and broad overhead reflections even in
 // the preview viewport, which has no reflection probe.
 float horizon=smoothstep(-.09,.025,r.y);
 float band=exp(-abs(r.y-.11)*15.)+.62*exp(-abs(r.y-.68+.16*r.x)*34.);
 float strip=exp(-abs(r.x+.28*r.z-.43)*32.)*smoothstep(.0,.3,r.y);
 float skyline=.09+.037*sin(r.x*31.+r.z*19.)+.019*sin(r.x*113.-r.z*137.);
 float shade=smoothstep(skyline-.025,skyline+.025,r.y);
 vec3 studio=mix(vec3(.019,.017,.023),vec3(.245,.39,.61),horizon*shade);
 studio+=vec3(.94,.97,1.)*(band+.77*strip);
 vec2 uv=vec2(.5+atan(r.x,abs(r.z)+.0001)/PI,.93-.91*abs(r.y));
 vec3 cloud=texture(sky,uv).rgb;
 studio+=cloud*(glazing?1.95:.48)*horizon;
 float grain=fract(sin(dot(floor(local*580.),vec3(3.13,71.72,22.17)))*4199.);
 float occlusion=smoothstep(.04,.77,local.y);
 float body=step(.73,pigment.r)*(1.-step(.4,metal));
 ALBEDO=pigment.rgb*(.96+.06*grain)*mix(1.,.51+.43*occlusion,body);
 METALLIC=metal;
 ROUGHNESS=1.-gloss;
 SPECULAR=.42;
 CLEARCOAT=gloss*gloss;
 CLEARCOAT_ROUGHNESS=.11;
 EMISSION=pigment.rgb*lamp+studio*gloss*gloss*(.073+.25*metal+.47*grazing);
 if(glazing){
  EMISSION*=.59+.45*shade;
  ALBEDO*=.43;
 }
}
