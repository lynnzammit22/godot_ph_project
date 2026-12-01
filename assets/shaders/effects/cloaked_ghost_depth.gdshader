shader_type spatial;

render_mode blend_mix, depth_draw_always, depth_test_default, cull_back;

uniform vec4 spirit_color : source_color =
	vec4(0.0, 0.494, 0.012, 1.0);

uniform float glow_strength : hint_range(0.0, 16.0) = 5.0;

uniform float fresnel_power : hint_range(0.1, 16.0) = 3.0;

uniform float opacity : hint_range(0.0, 1.0) = 0.7;

uniform float minimum_opacity : hint_range(0.0, 1.0) = 0.03;

void fragment() {
	float facing = clamp(
		dot(
			normalize(NORMAL),
			normalize(VIEW)
		),
		0.0,
		1.0
	);

	// Same Fresnel-style effect as your original shader.
	float fresnel = pow(
		1.0 - facing,
		fresnel_power
	);

	// Very dark base so the glow dominates.
	ALBEDO =
		spirit_color.rgb
		* 0.01;

	// Strong glowing edges, similar to the old cloak.
	EMISSION =
		spirit_color.rgb
		* glow_strength
		* (0.05 + fresnel);

	// Old shader was basically:
	// fresnel * opacity
	//
	// We add a tiny minimum opacity so the centre
	// does not disappear completely.
	ALPHA = max(
		minimum_opacity,
		fresnel * opacity
	);

	ROUGHNESS = 1.0;
}