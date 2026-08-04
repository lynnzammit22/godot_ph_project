shader_type spatial;
// No lighting required, we are painting pure glowing pixels
render_mode blend_mix, depth_draw_never, cull_back, unshaded;

uniform vec4 orb_color : source_color = vec4(0.0, 1.0, 0.0, 1.0); // Your green
uniform float core_size : hint_range(0.0, 1.0) = 0.2;            // How solid the center is
uniform float glow_falloff : hint_range(0.1, 8.0) = 2.5;         // How soft/fuzzy the edge is

void vertex() {
	// Keep empty so your smooth weightless Tween handles the floating!
}

void fragment() {
	// Calculate how much we are looking at the edge of the sphere vs the center
	float fresnel = 1.0 - dot(NORMAL, VIEW);

	// Create a soft, bleeding edge transparency profile
	float alpha_glow = pow(fresnel, glow_falloff);

	// Mix a solid core center with the soft edge glow
	float final_alpha = smoothstep(0.0, 1.0, alpha_glow + (fresnel * core_size));

	ALBEDO = orb_color.rgb;
	// We force alpha transparency directly in the material so it mimics bloom
	ALPHA = clamp(final_alpha * orb_color.a, 0.0, 1.0);
}