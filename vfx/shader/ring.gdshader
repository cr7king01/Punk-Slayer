shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;

instance uniform vec4 tint : source_color = vec4(1.0);
instance uniform float progress = 0.0;

varying vec2 local;

void vertex() {
	local = VERTEX.xz;
}

void fragment() {
	float r = length(local);
	float p = 1.0 - pow(1.0 - clamp(progress, 0.0, 1.0), 3.0);
	float width = mix(0.3, 0.04, p);
	float edge = smoothstep(p - width, p, r) * (1.0 - smoothstep(p, p + 0.02, r));
	ALBEDO = tint.rgb * 1.6;
	ALPHA = edge * (1.0 - progress) * step(r, 1.0);
}
