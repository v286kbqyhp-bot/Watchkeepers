shader_type canvas_item;
render_mode unshaded;
// 正向燃烧像素篝火火苗 Shader（直接使用内置 TIME 驱动，在 Godot 2D 编辑器中无需运行即可实时看到正向跳动火苗）：

uniform sampler2D noise_texture : filter_linear, repeat_enable;
uniform float phase = 0.0;

void fragment() {
	float t = TIME;
	float h = 1.0 - UV.y;
	vec2 n_uv = fract(vec2(UV.x * 0.85 + phase * 0.17, UV.y * 0.85 + t * 0.52));
	float n = texture(noise_texture, n_uv).r * 2.0 - 1.0;

	float sway = (sin(t * 4.8 + phase + h * 4.2) * 0.06 + n * 0.11) * pow(h, 0.85);
	float dx = abs((UV.x - 0.5) - sway);

	float base_round = smoothstep(0.0, 0.14, h);
	float tip_taper = pow(clamp(1.0 - h, 0.0, 1.0), 0.78);
	float half_w = 0.44 * base_round * tip_taper * (1.0 + n * 0.12 * h);

	if (h < 0.02 || h > 0.96 || dx > half_w) {
		discard;
	}

	vec3 col = vec3(0.95, 0.36, 0.12);
	if (dx < half_w * 0.70 && h < 0.78) {
		col = vec3(1.0, 0.74, 0.24);
	}
	if (dx < half_w * 0.38 && h < 0.48) {
		col = vec3(1.0, 0.96, 0.74);
	}
	COLOR = vec4(col, 1.0);
}
