shader_type spatial;
// UV.x: Alter (0 = neu, 1 = weg). UV.y: 0 = Griff, 1 = Spitze.
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;

uniform vec4 tint : source_color = vec4(0.95, 0.75, 0.5, 1.0);
uniform float intensity = 1.0;

void fragment() {
	float fresh = 1.0 - UV.x;
	float edge = smoothstep(0.8, 1.0, UV.y);
	float body = pow(UV.y, 1.6) * 0.65;
	ALBEDO = mix(tint.rgb, vec3(1.0), edge * fresh) * intensity;
	ALPHA = clamp((body + edge) * fresh * fresh, 0.0, 1.0);
}
