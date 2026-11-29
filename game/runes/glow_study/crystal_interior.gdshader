shader_type spatial;
render_mode cull_front, unshaded;

uniform vec4 glow_color : source_color = vec4(0.63, 0.25, 1.0, 1.0);
uniform float stone_energy : hint_range(0.0, 1.0) = 0.25;
varying vec3 local_position;
varying vec3 facet_normal;

void vertex() {
    local_position = VERTEX;
    facet_normal = NORMAL;
}

void fragment() {
    // Reuse the source mesh's back faces beneath its translucent front shell.
    float facet = abs(dot(normalize(facet_normal), normalize(vec3(-0.4, 0.8, 0.6))));
    float center = pow(max(0.0, 1.0 - length(local_position.xz) * 0.7), 2.0);
    vec3 crystal = mix(glow_color.rgb * 0.12, glow_color.rgb, facet * 0.65);
    ALBEDO = crystal + mix(glow_color.rgb, vec3(1.0), 0.25) * center * stone_energy;
}
