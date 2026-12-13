shader_type spatial;
render_mode diffuse_burley;

// Keep scratches attached to each animated casting. The meadow's earth
// brushwork doubles as a mottled patina, filtered by distance.
uniform sampler2D patina : source_color, repeat_enable, filter_linear_mipmap;
varying vec3 local;
void vertex() { local = VERTEX; }
void fragment() {
	vec2 p = vec2(local.x + local.z * .57, local.y - local.z * .41);
	float stain = texture(patina, p * .52).r;
	float groove = sin(local.y * 125.0 + stain * 13.0);
	float fade = 1.0 - smoothstep(.008,.045, fwidth(local.y));
	vec3 brass = pow(COLOR.rgb, vec3(2.2));
	brass *= clamp(.65 + stain * 6.0, .6, 1.55) + groove * .075 * fade;
	float edge = pow(1.0 - max(0.0,dot(NORMAL,VIEW)), 3.0);
	ALBEDO = brass;
	METALLIC = .32;
	ROUGHNESS = clamp(.58 - stain, .29, .6);
	EMISSION = brass * (.17 + edge * .61 + (COLOR.a<.6 ? 1.65 : 0.));
}
