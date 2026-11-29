shader_type canvas_item;
// Native CanvasItem lighting and PCF shadows; no baked contact/edge lighting.
uniform int diagnostic = 0;
uniform float normal_strength = 0.58;
void fragment() {
 vec4 pigment = texture(TEXTURE, UV);
 vec3 map = texture(NORMAL_TEXTURE, UV).rgb;
 vec3 normal = normalize(mix(vec3(0.0, 0.0, 1.0), map * 2.0 - 1.0, normal_strength));
 NORMAL_MAP = normal * 0.5 + 0.5;
 COLOR = diagnostic == 2 ? vec4(map, pigment.a) : pigment;
}
void light() {
 float diffuse = max(0.0, dot(NORMAL, LIGHT_DIRECTION));
 float band = floor(diffuse * 3.0 + 0.5) / 3.0;
 float tone = mix(diffuse, band, 0.35);
 LIGHT = vec4(LIGHT_COLOR.rgb * COLOR.rgb * LIGHT_ENERGY * tone, LIGHT_COLOR.a);
}
