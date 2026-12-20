shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform float charge = 0.0;
void fragment() {
	float fill = 1.0 - step(charge, UV.x);
	vec3 teal = vec3(.08,.72,.56);
	ALBEDO = mix(teal, vec3(1.,.74,.19),fill);
	EMISSION = ALBEDO*(.35+fill);
	ALPHA = mix(.62,.95,fill)*smoothstep(0.,.17,min(UV.y,1.-UV.y));
}
