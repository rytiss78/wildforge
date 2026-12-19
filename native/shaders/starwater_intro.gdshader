shader_type canvas_item;
render_mode unshaded;

uniform sampler2D lake : source_color, filter_linear, repeat_disable;
uniform sampler2D title : source_color, filter_linear, repeat_disable;
uniform float seconds;
uniform bool landing = false;
uniform bool show_title = true;
uniform float light_scale = 1.0;

const vec2 SIZE = vec2(1672.0,941.0);
const vec2 SUN = vec2(950.5,463.5);
const vec3 FIRE = vec3(1.0,.32,.045);

float hash21(vec2 p) {
	return fract(52.982 * fract(dot(p,vec2(.06711056,.00583715))));
}

float noise(vec2 p) {
	vec2 cell=floor(p);
	vec2 f=fract(p);
	f=f*f*(3.0-2.0*f);
	return mix(mix(hash21(cell),hash21(cell+vec2(1,0)),f.x),
	           mix(hash21(cell+vec2(0,1)),hash21(cell+vec2(1)),f.x),f.y);
}

// Read the original printer's ink in artwork coordinates. This same field
// lights the letters and supplies the incident light for the lake.
vec4 print_at(vec2 p, float t) {
	if(p.y<348.0 || p.y>566.0 || p.x<246.0 || p.x>1419.0) return vec4(0.0);
	vec3 rgb=texture(title,p/SIZE).rgb;
	float ink=smoothstep(.15,.55,rgb.r-rgb.b*.42);
	vec2 d=p-SUN;
	float angle=atan(abs(d.x),-d.y+.001);
	float arrival=.63+angle*.169+max(0.,length(d)-69.)*.002;
	float eclipse=1.-smoothstep(.15,.56,rgb.g);
	// The two burning tips meet at the bottom, striking the rest of the name.
	float spread=abs(d.x)+.29*d.y+15.*noise(p/14.);
	float age=t-mix(1.08+spread*.00126,arrival,eclipse);
	float hot=exp(-max(age,0.)*8.);
	vec3 color=mix(rgb,vec3(1.,.51,.13),hot*.85*light_scale);
	color+=vec3(.3,.4,.35)*hot*hot*light_scale;
	return vec4(color,ink*smoothstep(-.044,.015,age));
}

float spark(vec2 d) {
	return 1.2*exp(-length(d)*.24)+.38*exp(-length(d)*.034)
		+.65*exp(-abs(d.x)*.026-abs(d.y)*.65);
}

void fragment() {
	float t=seconds;
	vec2 p=UV*SIZE;
	vec3 col=texture(lake,UV).rgb;
	float dock=landing ? smoothstep(3.24,4.,t) : 0.;
	vec2 center=mix(vec2(836.,460.),vec2(273.,102.),dock);
	vec2 logo=(p-center)/mix(1.,.34,dock)+vec2(836.,460.);
	vec2 q=p-SUN;
	float strike=exp(-abs(t-1.16)*6.);
	// Soft moving bands of light travel through the painted sky.
	float veil=smoothstep(.08,.26,col.g-col.r)*(1.-smoothstep(80.,315.,p.y));
	col+=vec3(.02,.18,.13)*veil*(.5+.5*sin(p.x*.018+p.y*.012-t*2.7));
	float stars=step(.994,hash21(floor(p/28.)));
	col+=stars*exp(-length(mod(p,28.)-vec2(14.))*.9)*(.45+.4*sin(t*4.+p.x*.05))*(1.-smoothstep(150.,340.,p.y));

	// Bring up quiet side lighting for the menu without covering the skyline.
	float side=1.-smoothstep(310.,610.,min(p.x,SIZE.x-p.x));
	float bottom=smoothstep(590.,835.,p.y);
	col=mix(col,vec3(.012,.036,.075),dock*max(.85*side,.80*bottom));
	if (show_title && p.y<579.) {
		vec4 mark=print_at(logo,t);
		float shadow=print_at(logo-vec2(5.,10.),t).a;
		col*=1.-shadow*.72;
		col+=(1.-dock)*FIRE*exp(-abs(length(q)-60.)*.026)*(.11*smoothstep(.6,1.3,t)+strike*.34*light_scale);
		col=mix(col,mark.rgb,mark.a);
		// A falling ember splits at the crown of the eclipse.
		if(t<.65){
			vec2 tail=p-(SUN+vec2(-784.,-392.));
			vec2 dir=normalize(vec2(784.,332.));
			float a=dot(tail,dir)-length(vec2(784.,332.))*pow(clamp((t-.05)/.60,0.,1.),1.6);
			float b=dot(tail,vec2(-dir.y,dir.x));
			col+=vec3(1.,.64,.25)*(spark(vec2(a,b))+step(a,0.)*exp(-abs(a)*.009-abs(b)*.48))*light_scale;
		} else if(t<1.32) {
			float angle=clamp((t-.65)*5.92,0.,PI);
			col+=vec3(1.,.63,.18)*spark(vec2(abs(q.x),q.y)-vec2(sin(angle),-cos(angle))*60.)*(1.-smoothstep(1.18,1.32,t))*light_scale;
		}
		float front=abs(q.x)+q.y*.29-(t-1.08)*794.;
		col+=vec3(1.,.44,.07)*exp(-abs(front)*.035)*mark.a*.65*light_scale;
		col+=FIRE*strike*light_scale*exp(-abs(q.x)*.004-abs(q.y-60.)*.055)*.55;
	} else if(show_title && p.y<820. && p.x>209. && p.x<1460.) {
		// Perspective foreshortening. Travelling wave slopes break the reflected
		// light into horizontal glints. A circular swell radiates from the strike.
		float depth=p.y-579.;
		vec2 water=vec2(q.x,depth*4.)/(1.+depth*.002);
		float wave=length(water)-max(0.,t-1.16)*453.;
		float swell=sin(wave*.062)*exp(-abs(wave)*.011)*smoothstep(1.16,1.28,t);
		float slope=noise(water*vec2(.016,.095)+vec2(t*.66,-t*1.6))-.5;
		float chop=noise(water*vec2(.04,.23)+vec2(-t*.5,t*1.2))-.5;
		float height=(slope+.47*chop+.28*swell)*(40.+depth*.78);
		vec2 hit=vec2(p.x+height*.48,558.-depth*1.42+height);
		vec4 bounce=print_at(hit,t-.032);
		float mask=(1.-dock)*smoothstep(0.,5.,depth)*(1.-smoothstep(65.,211.,depth));
		float glint=smoothstep(-.34,.04,chop+slope*.4)*mask;
		col=mix(col,bounce.rgb,bounce.a*glint*.88);
		col+=FIRE*exp(-abs(q.x)*.018)*mask*glint*(.17*smoothstep(.8,1.3,t)+strike*.6);
		col+=vec3(.19,.51,.65)*max(swell,0.)*glint*.28;
	}
	if(dock>0. && p.y>579.) {
		float path=exp(-abs(q.x+110.)*.006);
		float light=noise(vec2(p.x*.014,p.y*.84-t*.82));
		col+=vec3(.15,.55,.72)*path*dock*max(0.,light-.60)*(1.-bottom);
	}
	if (!show_title) {
		float page = 1.-smoothstep(.26,.55,abs(UV.x-.5));
		col=mix(col,vec3(.012,.042,.085),page*(.46+.33*smoothstep(.04,.31,UV.y)));
	}
	float fade=smoothstep(0.,.36,t)*(landing ? 1. : 1.-smoothstep(3.55,4.,t));
	COLOR=vec4(col*fade,1.);
}
