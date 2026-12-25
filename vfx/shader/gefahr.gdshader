shader_type spatial;
// Bodenmarkierung gegnerischer Angriffe: korallenrot mit weißem Rand.
render_mode unshaded, cull_disabled, shadows_disabled;

uniform float from_angle = -1.0;
uniform float to_angle = 1.0;
uniform float reach = 3.0;
uniform float progress = 0.0;
uniform float opacity = 1.0;

varying vec2 local;

void vertex() {
	local = VERTEX.xz;
}

void fragment() {
	float r = length(local);
	float angle = atan(-local.x, -local.y);
	// Abstand zum Rand des Sektors in Metern, innen positiv.
	float side = min(angle - from_angle, to_angle - angle) * max(r, 0.001);
	float inside = min(reach - r, side);
	if (inside < 0.0) {
		discard;
	}
	float border = 1.0 - smoothstep(0.05, 0.08, inside);
	float filled = step(r, reach * progress);
	vec3 coral = vec3(1.0, 0.09, 0.06);
	ALBEDO = mix(coral * 1.2, vec3(1.0), border);
	ALPHA = opacity * max(border * 0.95, mix(0.22, 0.55, filled));
}
