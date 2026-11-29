shader_type canvas_item;
render_mode unshaded;

uniform float glow_strength : hint_range(0.0, 2.0) = 0.7;
uniform float glow_radius : hint_range(1.0, 12.0) = 3.0;

void fragment() {
    vec4 base = texture(TEXTURE, UV);
    vec3 bloom = vec3(0.0);
    float total = 0.0;
    for (int y = -3; y <= 3; y++) {
        for (int x = -3; x <= 3; x++) {
            vec2 offset = vec2(float(x), float(y));
            float weight = exp(-dot(offset, offset) / 4.0);
            vec3 sample_color = texture(TEXTURE, UV + offset * TEXTURE_PIXEL_SIZE * glow_radius).rgb;
            bloom += max(sample_color - vec3(0.65), vec3(0.0)) * weight;
            total += weight;
        }
    }
    COLOR = vec4(base.rgb + bloom / total * glow_strength, 1.0);
}
