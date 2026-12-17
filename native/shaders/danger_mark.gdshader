shader_type spatial;
render_mode unshaded,blend_mix,depth_draw_never,cull_disabled;
// Keep the full footprint visible while the inner ring counts up to impact.
uniform vec4 ink:source_color=vec4(1.0,.29,.18,1.0);
uniform vec4 fill:source_color=vec4(1.0,.29,.18,1.0);
uniform float progress=0.0;
uniform float flash_from=.8;
uniform float warning_boost=0.0;
void fragment(){
 vec2 p=UV*2.0-1.0;float r=length(p);
 float a=atan(p.y,p.x);
 float edge=step(.932,r);
 float notch=step(.76,r)*step(.89,cos(12.*a));
 float front=1.-smoothstep(.012,.036,abs(r-progress*.95));
 float filled=step(r,progress*.95);
 float flash=smoothstep(flash_from,1.,progress);
 float marks=max(max(edge,notch),front);
 vec3 color=mix(fill.rgb,ink.rgb,marks);
 ALBEDO=mix(color,vec3(1.,.97,.87),marks*(.23+.72*flash));
 ALPHA=min(1.,.19+warning_boost+.16*filled+.56*marks+.12*flash)*(1.-smoothstep(.986,1.,r));
}
