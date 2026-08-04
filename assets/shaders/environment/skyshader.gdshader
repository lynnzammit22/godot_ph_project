shader_type spatial;

render_mode unshaded, blend_mix, cull_front, depth_draw_never;

// Added ': source_color' so you can pick the exact blue visually in the Inspector!
uniform vec3 sky_color : source_color = vec3(0.01, 0.02, 0.08); // Deep, rich dark night blue
uniform float fade = 1.0;

void fragment() {
    ALBEDO = sky_color;
    ALPHA = fade;
}