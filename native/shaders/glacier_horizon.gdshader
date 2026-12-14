shader_type spatial;
render_mode unshaded, fog_disabled;
varying vec3 point;
void vertex(){
 point=VERTEX;
 // Reverse-Z keeps distant faces behind the playable island without
 // increasing the view distance for enemies, shadows or scenery.
 POSITION=PROJECTION_MATRIX*MODELVIEW_MATRIX*vec4(VERTEX,1.);
 POSITION.z=.001;
}
void fragment(){
 float y=point.y+sin(point.x*.14)*.62+sin(point.z*.031)*1.44;
 if(y<0. || CAMERA_POSITION_WORLD.y < -8.) discard;
 float haze=smoothstep(170.,1050.,distance(point,CAMERA_POSITION_WORLD));
 vec3 ice=pow(COLOR.rgb,vec3(2.2));
 vec3 air=vec3(.39,.68,.96);
 ALBEDO=mix(air,mix(ice,air,.12+.53*haze),smoothstep(0.,19.,y));
}
