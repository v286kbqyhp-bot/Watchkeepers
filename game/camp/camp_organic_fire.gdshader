shader_type canvas_item;
render_mode unshaded;
// 营地像素级有机跃动篝火 + 飘升火星 Shader（无人工黑边、像素网格严格对齐、嵌入石圈内部）：

uniform sampler2D noise_texture : filter_linear, repeat_enable;
uniform vec2 pixel_grid = vec2(28.0, 32.0);
uniform float phase = 0.0;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	// 严格对齐像素网格，彻底告别平滑矢量感
	vec2 q_uv = (floor(UV * pixel_grid) + 0.5) / pixel_grid;
	float h = 1.0 - q_uv.y; // 0.0=火焰根部（嵌在石圈炭木内），1.0=顶部火星区
	float x = (q_uv.x - 0.5) * 2.0;

	// 双层向上流动的噪声扰动火舌形态
	float n1 = texture(noise_texture, vec2(q_uv.x * 0.75 + phase * 0.13, q_uv.y * 0.85 + TIME * 0.92)).r;
	float n2 = texture(noise_texture, vec2(q_uv.x * 1.45 - phase * 0.21, q_uv.y * 1.35 + TIME * 1.48)).r;
	float sway = (n1 - 0.5) * 0.62 * pow(h, 0.85) + (n2 - 0.5) * 0.34 * h;

	// 多股分叉火舌轮廓：底部贴合炭木宽稳，向上收束成灵动火苗尖
	float base_cup = smoothstep(0.0, 0.14, h);
	float taper = mix(0.66, 0.04, pow(clamp(h / 0.78, 0.0, 1.0), 0.92)) * base_cup;
	float lobe = 0.08 * sin(q_uv.x * 11.0 + TIME * 6.5 + phase);
	float dist = abs(x + sway * 0.78) - (taper + lobe * (1.0 - h));

	float heat = clamp(1.0 - smoothstep(-0.32, 0.04, dist) - h * 0.42 + (n1 - 0.45) * 0.38, 0.0, 1.0);
	if (h > 0.80) {
		heat = 0.0;
	}

	// 经典 16-bit 篝火四阶暖色带（无黑边，外缘深赤红炭火渐变到亮金白火芯）
	vec3 col = vec3(0.0);
	float alpha = 0.0;
	if (heat > 0.64) {
		col = vec3(1.00, 0.95, 0.76); // 炽白金火芯
		alpha = 0.98;
	} else if (heat > 0.42) {
		col = vec3(1.00, 0.76, 0.22); // 明亮金黄内焰
		alpha = 0.95;
	} else if (heat > 0.22) {
		col = vec3(0.98, 0.43, 0.10); // 饱满橘红中焰
		alpha = 0.90;
	} else if (heat > 0.09) {
		col = vec3(0.68, 0.18, 0.07); // 深赤红火舌外缘（融入炭火）
		alpha = 0.76;
	}

	// 飘升的 1px 像素火星（从火苗顶端随热流向上缓缓飘散淡出）
	for (int i = 0; i < 3; i++) {
		float fi = float(i);
		float cycle = fract(TIME * (0.42 + fi * 0.11) + fi * 0.37 + phase * 0.19);
		float spark_h = 0.42 + cycle * 0.54;
		float spark_x = (hash21(vec2(fi + floor(TIME * (0.42 + fi * 0.11) + fi * 0.37), phase)) - 0.5) * 0.55
			+ sin(cycle * 6.28 + fi * 2.0) * 0.12;
		vec2 spark_pos = vec2(0.5 + spark_x * 0.5, 1.0 - spark_h);
		vec2 d_px = abs(q_uv - spark_pos) * pixel_grid;
		if (d_px.x < 0.55 && d_px.y < 0.55 && cycle < 0.88) {
			col = mix(vec3(1.0, 0.82, 0.32), vec3(1.0, 0.46, 0.12), cycle);
			alpha = max(alpha, 1.0 - smoothstep(0.55, 0.88, cycle));
		}
	}

	if (alpha < 0.05) {
		discard;
	}
	COLOR = vec4(col, alpha);
}
