shader_type spatial;
// Buntglasboden: Ringe und Speichen wie eine Fensterrose, dünne Kupferstege.
uniform vec4 color_a : source_color = vec4(0.05, 0.13, 0.16, 1.0);
uniform vec4 color_b : source_color = vec4(0.09, 0.07, 0.14, 1.0);
uniform vec4 color_c : source_color = vec4(0.06, 0.18, 0.2, 1.0);
uniform vec4 line_color : source_color = vec4(0.36, 0.22, 0.16, 1.0);
uniform float ring_width = 1.8;
uniform float line_width = 0.025;

varying vec3 world_pos;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float r = length(world_pos.xz);
	float ring = floor(r / ring_width);
	float in_ring = fract(r / ring_width) * ring_width;
	float count = ring < 1.0 ? 1.0 : 8.0 * floor((ring + 1.0) / 2.0);
	float turn = (atan(world_pos.z, world_pos.x) / TAU + 0.5) * count + 0.5 * mod(ring, 2.0);
	float in_seg = fract(turn);
	float seg_width = TAU * max(r, 0.01) / count;

	float d = min(in_ring, ring_width - in_ring);
	if (ring >= 1.0) {
		d = min(d, min(in_seg, 1.0 - in_seg) * seg_width);
	}
	float aa = fwidth(r) + 0.001;
	float line = 1.0 - smoothstep(line_width, line_width + aa, d);

	float h = hash(vec2(ring, mod(floor(turn), count)));
	vec3 glass = h < 0.45 ? color_a.rgb : (h < 0.8 ? color_b.rgb : color_c.rgb);
	glass *= 0.8 + 0.35 * hash(vec2(h * 91.0, ring));
	glass *= 0.75 + 0.25 * smoothstep(0.0, 0.45, d);

	ALBEDO = mix(glass, line_color.rgb, line);
	METALLIC = line * 0.5;
	ROUGHNESS = mix(0.35, 0.5, line);
	EMISSION = line_color.rgb * line * 0.05 + glass * 0.12;
}
