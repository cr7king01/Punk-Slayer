shader_type spatial;
// Emaille: klare Farbfläche mit Glanz und leuchtender Kante.
render_mode diffuse_toon, specular_toon;

uniform vec4 base_color : source_color = vec4(0.13, 0.55, 0.58, 1.0);
uniform vec4 rim_color : source_color = vec4(0.95, 0.91, 0.82, 1.0);
uniform float rim_strength = 0.5;
uniform float glow = 0.0;
uniform float metal : hint_range(0.0, 1.0) = 0.0;
uniform float gloss_roughness : hint_range(0.0, 1.0) = 0.3;

// Je Figur gesetzt: weißes Aufblitzen und korallenrote Ankündigung (nur Gegner).
instance uniform float flash : hint_range(0.0, 1.0) = 0.0;
instance uniform float danger : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = base_color.rgb;
	METALLIC = metal;
	ROUGHNESS = gloss_roughness;
	vec3 coral = vec3(1.0, 0.09, 0.06);
	vec3 light = base_color.rgb * glow + rim_color.rgb * rim * rim_strength;
	light = mix(light, coral * 1.6, danger);
	EMISSION = mix(light, vec3(2.2), flash);
}
