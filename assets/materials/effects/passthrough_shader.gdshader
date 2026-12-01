shader_type spatial;

// Renders behind solid room geometry and prevents depth conflicts
render_mode unshaded, blend_mix, cull_front, depth_draw_never;

uniform vec4 sky_color : source_color = vec4(0.01, 0.02, 0.08, 1.0);
uniform float opacity : hint_range(0.0, 1.0) = 1.0;

void fragment() {
    ALBEDO = sky_color.rgb;
    ALPHA = opacity;
}