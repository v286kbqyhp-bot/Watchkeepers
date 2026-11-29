shader_type canvas_item;
render_mode unshaded;
// Noise scroll and tapered sine motion adapted from Loop_Box's "2D Fire" (CC0):
// https://godotshaders.com/shader/2d-fire-2/ . Only code, no article art, is reused.
uniform sampler2D noise_texture : filter_linear, repeat_enable;
uniform float scene_time = 0.0;
uniform float phase = 0.0;
vec2 scroll_uv(vec2 uv, vec2 speed) { return fract(uv + scene_time * speed); }
void fragment() {
 vec2 uv = UV;
 float noise_value = texture(noise_texture, scroll_uv(uv + vec2(phase), vec2(0.03, -0.38))).r;
 float noise_offset = (noise_value * 2.0 - 1.0) * 0.065;
 uv.x += (sin(phase + uv.y * 4.0 + scene_time * 3.6) + noise_offset * 1.4) * 0.065 * (1.0 - uv.y);
 float width = 0.05 + 0.30 * sin(pow(uv.y, 0.70) * 3.14159);
 if (uv.y < 0.08 || abs(uv.x - 0.5) > width) discard;
 vec3 pigment = vec3(1.0, 0.48, 0.12);
 if (abs(uv.x - 0.5) < width * 0.67 && uv.y > 0.30) pigment = vec3(1.0, 0.79, 0.34);
 if (abs(uv.x - 0.5) < width * 0.33 && uv.y > 0.57) pigment = vec3(1.0, 0.96, 0.73);
 COLOR = vec4(pigment, 1.0);
}
