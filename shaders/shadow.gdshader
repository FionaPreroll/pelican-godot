// A soft contact shadow on a flat ground plane beneath the bike.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

void fragment() {
	// Radial alpha gives a soft edge. The stretched plane makes the shadow elliptical.
	float edge = length((UV - 0.5) * 2.0);
	ALBEDO = vec3(0.18, 0.11, 0.22);
	ALPHA = (1.0 - smoothstep(0.42, 1.0, edge)) * 0.55;
}
