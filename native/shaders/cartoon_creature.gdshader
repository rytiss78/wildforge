shader_type spatial;
// Cartoon creatures: toon paint from vertex colour, a warm rim and a little
// self-light so they stand out from any ground, a white flash when hit, and the
// shared hooks the rest of the game drives on every enemy material (tint for
// statuses, corruption for the Eclipse, dissolve for death).
//
// October 31 (user: "monsters look too basic"): painterly detail on top of the
// flat primitives, all in the shader so every species gets it at no mesh cost:
//   - three-band cel light with a toon gloss spot and cool, purple-blue shadows
//   - countershading: lighter belly, darker back, darker feet
//   - a skin pattern per species (pattern 1 spots, 2 stripes, 3 scales, 4 freckles),
//     only on saturated body paint, never on eyes, teeth, pupils or glowing parts
render_mode cull_back;
#include "res://shaders/cartoon_creature.gdshaderinc"

uniform vec3 tint = vec3(1.0);
uniform float hit_flash=0.0;
uniform float corruption = 0.0;
uniform float dissolve = 0.0;
uniform vec3 rim_color = vec3(1.0, 0.85, 0.6);
uniform float rim_strength = 0.38;
uniform float self_light = 0.25;
uniform int pattern = 0;
uniform bool woodland = false;
uniform sampler2D brush : source_color, repeat_enable, filter_linear_mipmap;
uniform float pattern_scale = 1.0;
uniform float gloss = 0.5;
varying vec3 local_position;
varying vec3 local_normal;

void vertex() {
	local_position = VERTEX;
	local_normal = NORMAL;
	VERTEX = creature_deform(VERTEX, UV2, UV);
}

// Object-space pixels keep their place through animation. Integer motifs
// replace the 27-neighbour search and interpolated noise on each fragment.
float skin_mark(vec3 q) {
	vec3 tile = floor(q * 10.0);
	float row = tile.y;
	float column = tile.x + tile.z;
	vec2 cell = mod(vec2(column, row), 6.0) - 2.5;
	if (pattern == 1) return 1.0 - step(2.1, abs(cell.x) + abs(cell.y));
	if (pattern == 2) return step(4.0, mod(row + floor(column * 0.5), 6.0));
	if (pattern == 3) return step(4.5, mod(row + abs(cell.x), 6.0));
	if (pattern == 4) return step(10.0, mod(column * 3.0 + row * 7.0, 11.0));
	return 0.0;
}

void fragment() {
	float melt = 0.0;
	if (dissolve > 0.0) {
		vec3 q = local_position * 4.0 / size;
		float n = 0.5 + 0.25 * sin(q.x * 1.7 + sin(q.y * 2.3)) + 0.25 * sin(q.z * 2.1 + q.y * 1.3 + sin(q.x * 1.1));
		float t = n * 0.65 + (1.0 - clamp(local_position.y / (2.4 * size), 0.0, 1.0)) * 0.35;
		if (t < dissolve) discard;
		melt = 1.0 - smoothstep(dissolve, dissolve + 0.12, t);
	}
	vec3 paint = pow(COLOR.rgb, vec3(2.2));
	bool glowing = COLOR.a < 0.6;
	float part = UV2.x;
	// Skin detail only on coloured body, legs and tails: not white eye balls, black
	// pupils and mouths, pale teeth, or glowing bits.
	float high = max(COLOR.r, max(COLOR.g, COLOR.b));
	float low = min(COLOR.r, min(COLOR.g, COLOR.b));
	float saturation = (high - low) / max(high, 0.001);
	float skin = smoothstep(0.16, 0.32, saturation) * smoothstep(0.12, 0.25, high) * float(!glowing) * float(part < 1.5 || (part > 4.5 && part < 5.5));
	if (woodland) {
		vec2 p = vec2(local_position.x + local_position.z * .62, local_position.y - local_position.z * .51);
		float grain = texture(brush, p * .85).r;
		paint *= clamp(.72 + grain * 4.8, .68, 1.37);
		paint *= .72 + .28 * smoothstep(.0,.48,local_position.y / size);
	} else if (skin > 0.0) {
		vec3 q = local_position / max(size, 0.01) * 3.0 * pattern_scale;
		float mark = skin_mark(q) * skin;
		float bright = dot(paint, vec3(0.299, 0.587, 0.114));
		// Dark marks on light skin, light marks on dark skin; hue-shifted toward violet.
		vec3 marked = bright > 0.08 ? paint * vec3(0.52, 0.46, 0.62) : paint * 2.2 + vec3(0.04, 0.03, 0.06);
		paint = mix(paint, marked, mark * 0.68);
		// Countershading: belly up to 22% lighter, back darker, feet in shade.
		vec3 n = normalize(local_normal);
		paint *= mix(1.0, 1.0 + 0.22 * clamp(-n.y, 0.0, 1.0) - 0.14 * clamp(n.y, 0.0, 1.0), skin);
		paint *= mix(1.0, 0.7 + 0.3 * smoothstep(0.0, 0.22, local_position.y / max(size, 0.01)), skin);
	}
	paint *= tint;
	paint = mix(paint, paint * vec3(0.48, 0.38, 0.57), corruption);
	ALBEDO = mix(paint, vec3(0.03, 0.035, 0.05), max(melt, dissolve * 0.75));
	ROUGHNESS = 1.0;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	// Self-light tinted cool, so the unlit side reads blue-violet, not grey.
	EMISSION = (rim_color * rim * rim_strength + ALBEDO * self_light * vec3(0.82, 0.86, 1.18)) * (1.0 - dissolve);
	// Alpha below 0.6 marks glowing parts: alien eyes, bulbs and spots.
	if (glowing) EMISSION += paint * 1.6;
	EMISSION += vec3(0.32, 0.14, 0.5) * melt * 0.7;
	ALBEDO=mix(ALBEDO,vec3(1.,.92,.74),hit_flash*.88);
	EMISSION+=vec3(1.,.96,.89)*hit_flash;
}

// Three-band cel light (shadow, mid, lit) and a hard toon gloss spot.
void light() {
	float ndl = dot(NORMAL, LIGHT);
	float band = smoothstep(-0.08, 0.02, ndl) * 0.62 + smoothstep(0.42, 0.5, ndl) * 0.38;
	vec3 colour = LIGHT_COLOR / PI;
	DIFFUSE_LIGHT += colour * band * ATTENUATION * 1.15;
	float h = dot(normalize(VIEW + LIGHT), NORMAL);
	SPECULAR_LIGHT += LIGHT_COLOR * smoothstep(0.955, 0.97, h) * ATTENUATION * gloss * 0.35;
}
