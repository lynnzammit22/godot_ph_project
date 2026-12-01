shader_type spatial;

render_mode unshaded, depth_test_disabled, cull_disabled;

uniform float glitch_intensity : hint_range(0.0, 1.0) = 0.0;

uniform float shake_power = 0.015;
uniform float shake_rate : hint_range(0.0, 1.0) = 0.25;
uniform float shake_speed = 7.0;
uniform float shake_block_size = 220.0;
uniform float shake_color_rate : hint_range(0.0, 1.0) = 0.01;


float random(float seed) {
	return fract(
		543.2543
		* sin(
			dot(
				vec2(seed, seed),
				vec2(3525.46, -54.3415)
			)
		)
	);
}


void fragment() {
	float time_step = trunc(TIME * shake_speed);

	float enable_shift = float(
		random(time_step) < shake_rate
	);

	float block_y =
		trunc(UV.y * shake_block_size)
		/ shake_block_size;

	float block_random =
		random(block_y + TIME);

	float horizontal_shift =
		(block_random - 0.5)
		* shake_power
		* enable_shift
		* glitch_intensity;

	// Convert horizontal movement into visible glitch bars.
	float shifted_x = UV.x + horizontal_shift;

	float band =
		smoothstep(0.0, 0.025, abs(horizontal_shift))
		* glitch_intensity;

	// Red / blue separation similar to the original shader.
	float red_shift =
		smoothstep(
			0.5 - shake_color_rate,
			0.5,
			shifted_x
		);

	float blue_shift =
		1.0 - smoothstep(
			0.5,
			0.5 + shake_color_rate,
			shifted_x
		);

	vec3 glitch_color = vec3(
		red_shift,
		0.15,
		blue_shift
	);

	// Random white/static flashes.
	float noise =
		random(
			floor(UV.y * shake_block_size)
			+ time_step
		);

	float static_band =
		step(0.9, noise)
		* glitch_intensity
		* enable_shift;

	glitch_color += vec3(static_band);

	float alpha =
		(
			band * 0.5
			+ static_band * 0.25
			+ glitch_intensity * 0.025
		);

	ALBEDO = glitch_color;
	ALPHA = alpha;
}