shader_type spatial;
render_mode unshaded, depth_draw_never, depth_test_disabled, cull_disabled;

uniform float passthrough_amount : hint_range(0.0, 1.0) = 1.0;

const mat4 bayer_matrix = mat4(
    vec4( 0.0/16.0, 12.0/16.0,  3.0/16.0, 15.0/16.0),
    vec4( 8.0/16.0,  4.0/16.0, 11.0/16.0,  7.0/16.0),
    vec4( 2.0/16.0, 14.0/16.0,  1.0/16.0, 13.0/16.0),
    vec4(10.0/16.0,  6.0/16.0,  9.0/16.0,  5.0/16.0)
);

void fragment() {
    ivec2 px = ivec2(mod(FRAGCOORD.xy, 4.0));
    float threshold = bayer_matrix[px.x][px.y];
    
    // With '<':
    // passthrough_amount = 1.0 -> Discards all black pixels -> Real World Passthrough
    // passthrough_amount = 0.0 -> Solid black pixels -> Blocks real world, reveals VR Room
    if (passthrough_amount < threshold) {
        discard;
    }
    
    ALBEDO = vec3(0.0);
}