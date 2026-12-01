shader_type spatial;

render_mode unshaded, blend_mix, cull_front, depth_draw_always;

uniform vec3 sky_color : source_color = vec3(0.01, 0.02, 0.08);
uniform float opacity : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	ALBEDO = sky_color;
	ALPHA = opacity;
}