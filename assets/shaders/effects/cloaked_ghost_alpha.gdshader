shader_type spatial;

render_mode blend_mix, depth_draw_always, depth_test_default, cull_back;

uniform sampler2D alpha_texture : source_color;

uniform vec4 spirit_color : source_color =
	vec4(0.0, 0.494, 0.012, 1.0);

uniform float glow_strength : hint_range(0.0, 16.0) = 5.0;
uniform float fresnel_power : hint_range(0.1, 16.0) = 3.0;
uniform float opacity : hint_range(0.0, 1.0) = 0.7;
uniform float minimum_opacity : hint_range(0.0, 1.0) = 0.03;

void fragment() {
	vec4 tex = texture(alpha_texture, UV);

	// Completely remove pixels that were transparent
	// in the original UV texture.
	if (tex.a < 0.05) {
		discard;
	}

	float facing = clamp(
		dot(normalize(NORMAL), normalize(VIEW)),
		0.0,
		1.0
	);

	float fresnel = pow(
		1.0 - facing,
		fresnel_power
	);

	ALBEDO =
		spirit_color.rgb
		* 0.01;

	EMISSION =
		spirit_color.rgb
		* glow_strength
		* fresnel;

	ALPHA =
		tex.a
		* max(
			minimum_opacity,
			fresnel * opacity
		);

	ROUGHNESS = 1.0;
}