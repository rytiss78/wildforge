shader_type sky;
uniform vec3 top_color : source_color = vec3(.45,.78,.9);
uniform vec3 horizon_color : source_color = vec3(.86,.92,.83);
uniform float moon_strength=0.0;
uniform float space_strength=0.0;
uniform float fire_strength=0.0;
// Per-map skies (user, November 3: "maps should have their own sky, inspired by
// Destiny 2"), set by SkyLook. base_bodies fades the old shared moons/ribbon.
uniform float base_bodies=1.0;
uniform vec3 giant_dir=vec3(.3,.3,-.9);
uniform float giant_radius=0.0;
uniform vec3 giant_tint : source_color=vec3(.8,.6,.4);
uniform vec3 giant_band : source_color=vec3(.95,.85,.7);
uniform float giant_bands=0.0;
uniform float giant_ring=0.0;
uniform vec3 giant_glow : source_color=vec3(.6,.8,1.0);
uniform vec3 small_dir=vec3(-.6,.4,-.6);
uniform float small_radius=0.0;
uniform vec3 small_tint : source_color=vec3(.9,.9,.95);
uniform float aurora=0.0;
uniform vec3 aurora_a : source_color=vec3(.2,.9,.8);
uniform vec3 aurora_b : source_color=vec3(.9,.4,.9);
uniform float black_sun=0.0;
uniform vec3 sun_dir=vec3(-.2,.35,-.9);
uniform vec3 corona : source_color=vec3(1.0,.5,.15);
uniform float star_field=0.0;
uniform sampler2D paint : source_color, filter_linear_mipmap, repeat_enable;

float sphere(vec3 direction, vec3 centre, float radius) {
 return 1.0-smoothstep(radius-.004,radius+.004,distance(direction,normalize(centre)));
}
vec3 planet(vec3 direction,vec3 centre,float radius,vec3 tint) {
 vec3 forward=normalize(centre);
 vec3 right=normalize(cross(vec3(0.0,1.0,0.0),forward));
 vec3 up=normalize(cross(forward,right));
 vec2 p=vec2(dot(direction-forward,right),dot(direction-forward,up))/radius;
 vec3 normal=vec3(p,sqrt(max(0.0,1.0-dot(p,p))));
 float light=max(0.0,dot(normal,normalize(vec3(-.78,.26,.42))));
 float band=sin(p.y*18.0+sin(p.x*4.0)*1.4)*.05;
 vec3 grain=texture(paint,p*.48+.5).rgb;
 return tint*(.10+light*.85+band*light)*mix(vec3(1.0),grain*1.4,.18);
}
uniform bool clover = false;
uniform sampler2D storm : source_color, filter_linear_mipmap, repeat_disable;
uniform float eclipse_mix = 0.0;

uniform int island = 0;
uniform sampler2D panorama : source_color, filter_linear_mipmap, repeat_disable;
uniform float travel=0.;
uniform float discharge=0.;
uniform vec3 strike_dir=vec3(0.,.3,-1.);

vec2 hash_cell(vec2 cell){
 vec3 p=fract(cell.xyx*vec3(.1031,.1030,.0973));
 p+=dot(p,p.yzx+33.33);
 return fract((p.xx+p.yz)*p.zy);
}
float clouds(vec2 st){
 vec2 cell=floor(st), f=fract(st);
 f=f*f*(3.-2.*f);
 return mix(mix(hash_cell(cell).x,hash_cell(cell+vec2(1,0)).x,f.x),
            mix(hash_cell(cell+vec2(0,1)).x,hash_cell(cell+vec2(1)).x,f.x),f.y);
}
float billow(vec2 p){
 float v=0.;
 float weight=.52;
 for(int i=0;i<5;i++){
  v+=clouds(p)*weight;
  p=mat2(vec2(1.63,1.31),vec2(-1.31,1.63))*p+8.54;
  weight*=.5;
 }
 return v;
}
vec3 thunderhead(vec3 ray){
 vec2 p=ray.xz/(.29+max(ray.y,0.))*1.55+vec2(TIME*.019,0.);
 float density=billow(p);
 float hot=pow(max(0.,1.-abs(ray.y-.07)),9.);
 vec3 sky=mix(vec3(.048,.019,.016),vec3(.87,.309,.045),smoothstep(.24,.88,density));
 sky*=.28+hot*.92;
 sky+=vec3(.75,.27,.036)*hot*pow(density,2.);
 // Low soot banks drift across the taller, slower storm front.
 vec2 drift=ray.xz/(.25+max(.0,ray.y))*2.7;
 float soot=billow(drift+vec2(TIME*.074,TIME*.016));
 float veil=(1.-smoothstep(.0,.32,ray.y))*smoothstep(.16,.76,soot);
 sky=mix(sky,vec3(.155,.073,.028)+hot*vec3(.25,.098,.013)*(1.-soot),veil);
 sky+=vec3(1.,.72,.15)*discharge*(.045+.68*exp(-4.*distance(ray,strike_dir)))*density;
 return sky;
}
// Keep each star inside its cell so it can drift through the view intact.
float star_layer(vec2 p,float size){
 vec2 h=hash_cell(floor(p));
 vec2 diff=fract(p)-(.16+.68*h);
 float d=dot(diff,diff);
 return smoothstep(.72,.99,h.x)*(exp(-d*size)+.16*exp(-d*size*.071));
}
vec3 universe(vec3 ray){
 float spin=travel*.029;
 ray.xz=mat2(vec2(cos(spin),sin(spin)),vec2(-sin(spin),cos(spin)))*ray.xz;
 vec2 plane=vec2(ray.x+.58*ray.z,ray.y+.32*ray.x-.35*ray.z);
 // The old panorama contributes only a soft wash. Detail is generated at display scale.
 vec2 wash=.5+.36*plane;
 vec3 tint=textureLod(panorama,vec2(wash.x,(2.+clamp(wash.y,.04,.96))/3.),3.).rgb;
 vec2 flow=plane*2.7+vec2(.032,-.011)*travel;
 float fog=billow(flow);
 float filaments=billow(flow*4.2+fog*3.+vec2(0.,.057*travel));
 float vein=abs(plane.y+.38*sin(plane.x*3.+travel*.031)+fog-.46);
 float band=exp(-vein*4.);
 float glow=band*pow(max(0.,fog+.6*filaments-.31),3.);
 vec3 night=vec3(.004,.003,.021)+tint*.21;
 night+=vec3(.094,.034,.25)*fog*fog;
 night+=mix(vec3(.17,.18,1.),vec3(1.,.33,.68),smoothstep(.26,.74,filaments))*glow*2.;
 night+=vec3(.86,.64,1.)*pow(glow,2.)*2.;
 vec2 stars=ray.xz/(1.+abs(ray.y));
 float far_stars=star_layer(stars*154.,158.)*(.44+band);
 vec2 drift=vec2(.75,-.26)*travel;
 float near_stars=mix(star_layer(stars*61.+drift,342.),star_layer(ray.xy*37.+drift,342.),smoothstep(.42,.86,abs(ray.z)));
 return night+vec3(.68,.77,1.)*far_stars+vec3(1.,.76,.94)*near_stars*1.6;
}
// Restore contrast across the narrow painted strips. Offsets are measured
// in source texels, while fine cloud edges and starlight use the view ray.
vec3 painted_sky(sampler2D sheet,vec2 uv){
 vec2 px=1./vec2(textureSize(sheet,0));
 vec3 centre=texture(sheet,uv).rgb;
 vec3 soft=(texture(sheet,uv+vec2(px.x,0.)).rgb+texture(sheet,uv-vec2(px.x,0.)).rgb+
            texture(sheet,uv+vec2(0.,px.y)).rgb+texture(sheet,uv-vec2(0.,px.y)).rgb)*.25;
 vec3 colour=centre+clamp((centre-soft)*.87,-.075,.075);
 return max(colour,vec3(0.));
}
vec3 sky_detail(vec3 base,vec3 ray){
 float height=smoothstep(.02,.31,ray.y);
 vec2 dome=ray.xz/(1.+abs(ray.y));
 float cloud=billow(dome*8.+TIME*vec2(.004,.001));
 vec2 fibres=dome*vec2(106.,167.)+cloud*5.;
 float fine=clouds(fibres)*.62+clouds(fibres*2.7)*.38;
 float wisp=smoothstep(.46,.79,cloud+.21*(fine-.5));
 vec3 result=base*(1.+(fine-.5)*.135+height*(cloud-.5)*.29);
 result+=height*wisp*vec3(.065,.067,.079);
 if(island==1 || island==3 || island==5){
  float light=dot(result,vec3(.25,.62,.13));
  float stars=star_layer(dome*118.,167.)+.39*star_layer(dome*193.,120.);
  result+=vec3(.68,.84,1.)*stars*height*(1.-smoothstep(.09,.47,light));
 }
 return result;
}
// Cobalt Spires. Resolve the city, luminous currents and lunar limb from
// angular coordinates so no skyline edges depend on the packed atlas.
vec3 cobalt(vec3 ray){
 float h=ray.y;
 vec2 p=vec2(atan(ray.x,abs(ray.z)+.0001),h);
 vec3 col=mix(vec3(.79,.295,.46),vec3(.055,.016,.17),smoothstep(-.05,.48,h));
 float dust=billow(ray.xz/(1.+abs(h))*6.+TIME*.002);
 col+=vec3(.26,.12,.43)*dust*dust;
 vec2 moon=(p-vec2(-.49,.195))/.179;
 float radius=length(moon);
 float maria=billow(moon*3.+dust*.38);
 vec3 rock=mix(vec3(.145,.044,.36),vec3(.87,.41,.8),maria);
 col=mix(col,rock*(.65-.36*moon.x),1.-smoothstep(.993,1.005,radius));
 col+=vec3(.93,.54,.91)*exp(-abs(radius-1.)*39.)*clamp(.53-moon.x,.0,1.);
 float current=h-.198-.06*sin(p.x*3.+TIME*.05)-.029*dust;
 float threads=clouds(vec2(p.x*6.-TIME*.18,current*360.));
 col+=vec3(.09,.44,.96)*exp(-abs(current)*44.)*(.25+threads*threads*2.);
 col+=vec3(.35,.68,1.)*exp(-abs(current-.011)*640.);
 float cloud=billow(p*vec2(5.,29.)+vec2(TIME*.025,0.));
 col=mix(col,mix(vec3(.28,.126,.47),vec3(1.31,.66,.55),smoothstep(.42,.73,cloud)),
         smoothstep(.34,.58,cloud)*(1.-smoothstep(.05,.35,h)));
 // Two ridges of porcelain towers with silver edges and illuminated seams.
 for(int i=0;i<2;i++){
  float layer=float(i);
  float x=p.x*(46.+layer*21.)+layer*.6;
  float id=floor(x);
  vec2 seed=hash_cell(vec2(id,layer+12.));
  float ridge=.038+.06*pow(.5+.5*cos(p.x*8.-3.2+layer),4.)-.03*layer;
  float top=ridge+(.012+.21*pow(seed.x,4.))*(1.-layer*.53);
  float taper=smoothstep(ridge,top,h);
  float side=fract(x)-.5;
  float edge=(.22+seed.y*.26)*(1.-.84*taper)-abs(side);
  float tower=smoothstep(-.045,.045,edge)*(1.-smoothstep(top-.001,top+.001,h));
  vec3 wall=mix(vec3(.262,.145,.49),vec3(1.4,1.12,1.33),smoothstep(-.04,.02,side));
  wall+=vec3(.61,.86,1.)*exp(-abs(edge)*24.);
  wall+=vec3(.65,.39,.2)*step(.89,fract(h*126.+seed.y))*step(.5,seed.y);
  col=mix(col,wall,tower*(.54+.43*layer));
  col=mix(col,vec3(.44,.29,.69)-layer*.14,1.-smoothstep(ridge-.008,ridge,h));
 }
 return mix(vec3(.64,.39,.82),col,smoothstep(-.04,.067,h));
}
void sky() {
 if(island==7){
  COLOR=universe(normalize(EYEDIR));
 }else if(island==1){
  vec3 ray=normalize(EYEDIR);
  vec3 city=sky_detail(cobalt(ray),ray);
  vec3 below=vec3(.18,.09,.32)*(.47+billow(ray.xz/(.25+abs(ray.y))+vec2(TIME*.012,0.)));
  city=mix(city,below,smoothstep(.0,.115,-ray.y));
  COLOR=mix(city,city*vec3(.84,.24,.45)+vec3(.045,.008,.032),eclipse_mix*.78);
 }else if(island==4){
  vec3 smoke=thunderhead(normalize(EYEDIR));
  COLOR=mix(smoke,smoke*vec3(.84,.24,.45)+vec3(.045,.008,.032),eclipse_mix*.78);
 }else if (island>0) {
  vec3 ray=normalize(EYEDIR);
  float heading=atan(ray.x,abs(ray.z)+.0001);
  float elevation=asin(clamp(ray.y,-1.,1.));
  float row=float(island-1);
  float count=4.;
  if (island>4) { row-=4.; count=3.; }
  // Keep the original angular scale until the handoff to the cloud dome.
  float sky_v=.84-elevation*1.98;
  vec2 uv=vec2(.5+heading/PI,sky_v);
  vec3 sky_paint=painted_sky(panorama,vec2(uv.x,(row+clamp(uv.y,.026,.972))/count));
  vec3 zenith=texture(panorama,vec2(.48,(row+.06)/count)).rgb;
  vec3 upper=mix(zenith,texture(panorama,vec2(.19,(row+.075)/count)).rgb,.46);
  vec2 dome=ray.xz/(1.+abs(ray.y));
  float arc=length(dome-vec2(-.43,-.14));
  float cloud=billow(dome*4.3+vec2(TIME*.003,0.));
  upper*=mix(.48,1.12,cloud);
  if(island==1 || island==3 || island==5){
   float gas=abs(arc-.46+cloud*.085);
   upper+=vec3(.11,.155,.31)*exp(-gas*17.)*cloud;
  }
  sky_paint=mix(sky_paint,upper,1.-smoothstep(.035,.255,sky_v));
  sky_paint=sky_detail(sky_paint,ray);
  if(island==2){
   // A silver disc fixed on the sky dome. Reflect the painted bands across its equator.
   vec3 pole=normalize(vec3(-.2,.36,-1.));
   vec3 east=normalize(cross(pole,vec3(0.,1.,0.)));
   vec2 xy=vec2(dot(ray,east),dot(ray,cross(east,pole)))/.315;
   float r=length(xy);
   if(dot(ray,pole)>0. && r<1.45){
    float z=sqrt(max(0.,1.-r*r));
    float band=floor((abs(xy.y)+.16*(1.-z)+.035*sin(xy.x*5.))*24.)/24.;
    vec3 pearl=mix(vec3(.13,.21,.46),vec3(.69,.94,1.),z*.68+xy.y*.25);
    pearl+=vec3(.16,.18,.22)*step(.48,sin(23.*band+xy.x*.6));
    pearl+=vec3(.52,.67,.83)*(smoothstep(.85,1.,r)+smoothstep(.94,.99,dot(vec3(xy,z),normalize(vec3(-.56,.54,.56)))));
    sky_paint+=vec3(.24,.5,.75)*exp(-abs(r-1.)*10.);
    sky_paint=mix(sky_paint,pearl,1.-smoothstep(.992,1.,r));
   }
  }
  // From below the rim the panorama ends just under the horizon.
  // Use a drifting cloud deck instead of stretching its bottom scanline.
  if(ray.y<0.){
   float mist=billow(ray.xz/(.25-ray.y)+vec2(TIME*.012,0.));
   vec3 below=mix(zenith,vec3(.055,.058,.11),.47)*(.47+mist);
   sky_paint=mix(sky_paint,below,smoothstep(.0,.115,-ray.y));
  }
  COLOR=mix(sky_paint,sky_paint*vec3(.84,.24,.45)+vec3(.045,.008,.032),eclipse_mix*.78);
 } else if (clover) {
  // Fold the panorama at the sides and fade to common pole colours.
  vec3 ray = normalize(EYEDIR);
  float heading = atan(ray.x, abs(ray.z) + 0.00001);
  float elevation = asin(clamp(ray.y,-1.0,1.0));
  vec2 uv = vec2(0.5 + heading / PI, 0.80 - elevation * 1.65);
  vec3 clouds = painted_sky(storm,uv);
  clouds = mix(clouds,vec3(.008,.025,.048),smoothstep(.345,.48,elevation));
  clouds = mix(clouds,vec3(.061,.126,.148),smoothstep(.86,1.04,uv.y));
  clouds=sky_detail(clouds,ray);
  // A darker rain front on the reverse side keeps the planet unique.
  float reverse = smoothstep(.0,.54,ray.z);
  clouds = mix(clouds,mix(vec3(.07,.14,.17),vec3(.009,.025,.04),smoothstep(.0,.46,elevation)),reverse*.84);
  COLOR = mix(clouds,clouds*vec3(.86,.21,.38)+vec3(.054,.012,.036),eclipse_mix);
 } else {
 vec3 d=normalize(EYEDIR);
 float height=clamp(d.y,0.0,1.0);
 vec3 color=mix(horizon_color,top_color,pow(height,.55));
 float cloud=sin(d.x*21.0+sin(d.z*13.0+TIME*.007))*sin(d.z*17.0-d.y*20.0);
 float clouds=smoothstep(.62,.89,cloud)*smoothstep(.02,.15,d.y)*(1.0-space_strength)*.30;
 color=mix(color,horizon_color*1.15,clouds*.45);
 vec3 centre=vec3(-.52,.43,-.72);
 float moon=sphere(d,vec3(-.52,.21,-.82),.18)*max(.7,moon_strength)*base_bodies;
 color=mix(color,planet(d,vec3(-.52,.21,-.82),.18,vec3(.74,.83,.91)),moon);
 float large=sphere(d,vec3(.34,.24,-.8),.13)*max(.45,space_strength)*base_bodies;
 color=mix(color,planet(d,vec3(.34,.24,-.8),.13,vec3(.85,.68,.90)),large);
 float second=sphere(d,vec3(-.67,.46,-.35),.17)*space_strength;
 color=mix(color,planet(d,vec3(-.67,.46,-.35),.17,vec3(.96,.78,.52)),second);
 vec3 axis=normalize(vec3(.2,.9,.3));
 float ring=abs(dot(d-normalize(vec3(.34,.24,-.8)),axis));
 float span=distance(d,normalize(vec3(.34,.24,-.8)));
 color=mix(color,vec3(.88,.79,.65),base_bodies*max(.35,space_strength)*(1.0-smoothstep(.004,.008,ring))*smoothstep(.14,.17,span)*(1.0-smoothstep(.28,.30,span))*.75);
 float flame=sin(d.x*18.0+sin(d.z*11.0+TIME*.15)*2.0)*.04+sin(d.z*25.0+TIME*.3)*.025;
 float fire=(1.0-smoothstep(.14+flame,.25+flame,d.y))*smoothstep(.01,.05,d.y)*fire_strength;
 color=mix(color,mix(vec3(.94,.38,.16),vec3(1.0,.79,.40),clamp(d.y*4.0,0.0,1.0)),fire*.72);
 float star=pow(max(0.0,sin(d.x*663.0)*sin(d.z*491.0)*sin(d.y*731.0)),35.0);
 color+=vec3(.95,.88,.7)*star*(space_strength+moon_strength+star_field)*.9;
 // Low-horizon celestial ribbon remains visible at the unchanged third-person camera.
 float ribbon=exp(-pow((d.y-.12-.035*sin(d.x*9.0+d.z*5.0))/.018,2.0));
 float threads=.8+.2*sin(d.x*17.0+d.z*11.0);
 color+=vec3(.12,.58,.48)*ribbon*threads*.48*base_bodies;
 float halo=exp(-abs(distance(d,normalize(vec3(-.52,.21,-.82)))-.18)*160.0);
 color+=vec3(.58,.84,1.0)*halo*.27*base_bodies;
 // Aurora curtains (Dreaming City, Europa): vertical folds over the horizon.
 if(aurora>0.0){
  float fold=sin(atan(d.z,d.x)*14.0+sin(atan(d.z,d.x)*5.0+TIME*.05)*2.2);
  float band=smoothstep(.08,.22,d.y)*(1.0-smoothstep(.35,.62,d.y));
  float curtain=pow(max(0.0,fold*.5+.5),3.0)*band;
  color+=mix(aurora_a,aurora_b,clamp((d.y-.1)*3.0,0.0,1.0))*curtain*aurora*.55;
 }
 // An eclipsed black sun with a burning corona (the red worlds).
 if(black_sun>0.0){
  float sd=distance(d,normalize(sun_dir));
  float rim=exp(-pow((sd-.085)/.012,2.0))+exp(-(sd-.085)*14.0)*step(.085,sd)*.6;
  float flare=(.6+.4*sin(atan(d.y-normalize(sun_dir).y,d.x-normalize(sun_dir).x)*9.0+TIME*.2))*exp(-(sd-.085)*7.0)*step(.085,sd);
  color+=corona*(rim*1.3+flare*.35)*black_sun;
  color=mix(color,vec3(.01,.0,.0),(1.0-smoothstep(.081,.087,sd))*black_sun);
 }
 // The map's giant world in the sky: banded, lit from one side, with an
 // atmosphere glow and an optional ring (Nessus, Europa's gas giant, Titan's).
 if(giant_radius>0.0){
  vec3 gd=normalize(giant_dir);
  float gm=sphere(d,gd,giant_radius);
  vec3 right=normalize(cross(vec3(0.0,1.0,0.0),gd));vec3 up=normalize(cross(gd,right));
  vec2 q=vec2(dot(d-gd,right),dot(d-gd,up))/giant_radius;
  float bands=sin(q.y*11.0+sin(q.x*3.0+q.y*7.0)*1.3)*.5+.5;
  vec3 surface=mix(giant_tint,giant_band,bands*giant_bands+(1.0-giant_bands)*.0);
  vec3 normal=vec3(q,sqrt(max(0.0,1.0-dot(q,q))));
  float light=clamp(dot(normal,normalize(vec3(-.7,.35,.6)))*.9+.18,0.0,1.0);
  vec3 grain=texture(paint,q*.45+.5).rgb;
  vec3 body=surface*light*mix(vec3(1.0),grain*1.35,.16);
  float glow=exp(-max(0.0,distance(d,gd)-giant_radius)*55.0)*(1.0-gm);
  color+=giant_glow*glow*.55;
  vec3 axis=normalize(vec3(.18,.95,.25));
  float ringd=abs(dot(d-gd,axis));float span=distance(d,gd)/giant_radius;
  float ring=giant_ring*(1.0-smoothstep(.003,.009,ringd))*smoothstep(1.25,1.35,span)*(1.0-smoothstep(2.1,2.25,span));
  float behind=step(0.0,dot(d-gd,cross(axis,right)));
  color=mix(color,giant_band*1.05,ring*.8*(1.0-gm*behind));
  color=mix(color,body,gm);
  color=mix(color,giant_band*1.05,ring*.8*gm*(1.0-behind));
 }
 if(small_radius>0.0){
  float sm=sphere(d,small_dir,small_radius);
  color=mix(color,planet(d,small_dir,small_radius,small_tint),sm);
  color+=small_tint*exp(-max(0.0,distance(d,normalize(small_dir))-small_radius)*90.0)*(1.0-sm)*.35;
 }
 COLOR=color;
 }
}
