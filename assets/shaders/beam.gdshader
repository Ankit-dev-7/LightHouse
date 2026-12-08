shader_type canvas_item;
// Lighthouse beam shader.
// UV convention (set by beam.gd _uv_triangle):
//   UV.x  — 0.0 at apex, 1.0 at the far tip  (distance along beam)
//   UV.y  — 0.0 at centre-line, ±1.0 at the outer edge of the cone

uniform vec4  beam_color : source_color = vec4(1.0, 0.878, 0.502, 1.0);
uniform float base_alpha  : hint_range(0.0, 1.0) = 0.72;

// How fast brightness falls off along the beam length.
// 1.0 = linear, 2.0 = quadratic (physically correct), 0.5 = very gradual.
uniform float dist_falloff : hint_range(0.3, 3.0) = 1.4;

// How sharply the edges feather. Higher = harder edge.
uniform float edge_sharpness : hint_range(1.0, 20.0) = 3.5;

// Flicker: passed from GDScript every frame.
uniform float flicker : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	float dist = UV.x;              // 0 = lamp, 1 = tip
	float edge = abs(UV.y);         // 0 = centre, 1 = side

	// Distance falloff: bright near the lamp, fades toward the tip.
	// Use inverse-power so the core stays bright longer.
	float dist_a = pow(1.0 - dist, dist_falloff);

	// Angular falloff: smooth curve from centre to edge.
	// smoothstep gives an S-curve — natural vignette, not a linear ramp.
	float edge_a = 1.0 - smoothstep(0.0, 1.0, pow(edge, 1.0 / edge_sharpness));

	// Combine, apply base alpha and flicker.
	float alpha = dist_a * edge_a * base_alpha * (1.0 + flicker);

	COLOR = vec4(beam_color.rgb, clamp(alpha, 0.0, 1.0));
}
