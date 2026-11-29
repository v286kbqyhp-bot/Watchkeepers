shader_type spatial;
render_mode blend_mix, cull_back;

uniform sampler2D glyph_atlas : filter_nearest, repeat_disable;
uniform vec2 glyph_cell = vec2(1.0, 0.0);
uniform vec4 glow_color : source_color = vec4(0.63, 0.25, 1.0, 1.0);
uniform float glyph_width : hint_range(0.2, 1.8) = 1.15;
uniform float glyph_energy : hint_range(0.0, 5.0) = 0.7;
uniform float edge_energy : hint_range(0.0, 1.0) = 0.4;
uniform float stone_energy : hint_range(0.0, 1.0) = 0.25;
uniform float opacity : hint_range(0.05, 1.0) = 0.48;
varying vec3 local_position;
varying vec3 local_normal;

void vertex() {
    local_position = VERTEX;
    local_normal = NORMAL;
}

void fragment() {
    // Project the existing glyph onto the upper stone face, in model space.
    vec2 glyph_uv = local_position.xz / glyph_width + vec2(0.5);
    float inside = step(0.0, glyph_uv.x) * step(glyph_uv.x, 0.9999)
        * step(0.0, glyph_uv.y) * step(glyph_uv.y, 0.9999);
    vec2 atlas_uv = (glyph_cell * 8.0 + clamp(glyph_uv, vec2(0.0), vec2(0.9999)) * 8.0)
        / vec2(256.0, 48.0);
    vec4 glyph = texture(glyph_atlas, atlas_uv);
    // The author's no-glow atlas retains the exact white glyph core.
    float mark = step(0.8, glyph.r) * glyph.a * inside * smoothstep(0.3, 0.6, local_normal.y)
        * step(0.0, local_position.y);
    float rim = pow(1.0 - max(dot(normalize(NORMAL), normalize(VIEW)), 0.0), 3.0);
    vec3 inscription = mix(glow_color.rgb, vec3(1.0), 0.65);
    ALBEDO = mix(glow_color.rgb * 0.45, inscription, mark);
    METALLIC = 0.0;
    SPECULAR = 0.9;
    ROUGHNESS = 0.12;
    EMISSION = inscription * mark * glyph_energy
        + glow_color.rgb * (rim * edge_energy + stone_energy);
    ALPHA = mix(opacity + rim * (1.0 - opacity), 1.0, mark);
}
