shader_type canvas_item;
render_mode blend_mix;

// 多通道烘焙数据图（与主图逐像素对齐，最近邻采样）：
// R = 宝石可见遮罩（已扣除前方枯根遮挡）
// G = 宝石切面明暗阶梯
// B = 宝石棱线与内反射热点
// A = 枯木内侧受宝石紫光反射权重
uniform sampler2D data_tex : filter_nearest, repeat_disable;

// 特效总开关（1.0 开启，0.0 关闭仅显示基础烘焙像素）
uniform float fx_enabled : hint_range(0.0, 1.0) = 1.0;
// 蓄力进度（0..1），驱动分切面能量爬升与枯木内壁反光
uniform float charge : hint_range(0.0, 1.0) = 0.0;
// 挥出释放瞬间的短促闪光脉冲（0..1）
uniform float flash : hint_range(0.0, 1.0) = 0.0;
// 动画时间（秒），驱动切面扫光与细微呼吸
uniform float time_sec = 0.0;

// 紫水晶四段色带：保持暗面浓郁深紫、亮面通透薰衣草紫、棱线粉白高光
uniform vec3 gem_deep : source_color = vec3(0.20, 0.07, 0.38);
uniform vec3 gem_mid : source_color = vec3(0.54, 0.24, 0.86);
uniform vec3 gem_bright : source_color = vec3(0.84, 0.62, 1.00);
uniform vec3 gem_hot : source_color = vec3(0.99, 0.94, 1.00);

// 枯木内壁受宝石照亮的紫罗兰反光颜色与倍率
uniform vec3 bounce_color : source_color = vec3(0.68, 0.36, 1.00);
uniform float wood_bounce_strength : hint_range(0.0, 1.5) = 0.62;

// 精灵图集网格规格（用于把扫光锁定到单帧像素坐标）
uniform vec2 sheet_grid = vec2(6.0, 4.0);
uniform vec2 frame_pixels = vec2(128.0, 128.0);

vec3 sample_gem_ramp(float v) {
	float q = clamp(v, 0.0, 1.0);
	// 保持像素风切面色块感（适度离散为 8 档）
	q = floor(q * 8.0 + 0.5) / 8.0;
	if (q < 0.33) {
		return mix(gem_deep, gem_mid, q / 0.33);
	} else if (q < 0.72) {
		return mix(gem_mid, gem_bright, (q - 0.33) / 0.39);
	} else {
		return mix(gem_bright, gem_hot, (q - 0.72) / 0.28);
	}
}

void fragment() {
	vec4 base = texture(TEXTURE, UV);
	if (base.a < 0.05) {
		discard;
	}

	if (fx_enabled < 0.5) {
		COLOR = base;
	} else {
		vec4 data = texture(data_tex, UV);
		float is_gem = step(0.5, data.r);

		if (is_gem > 0.5) {
			float facet = data.g;
			float hot = data.b;

			// 单帧内的像素坐标，用于像素对齐的斜向切面扫光
			vec2 local_uv = fract(UV * sheet_grid);
			vec2 px = floor(local_uv * frame_pixels);

			// 扫光按切面 facet 错开相位，让不同切面依次捕捉晶芒
			float sweep_pos = mod(time_sec * 1.45 + facet * 0.55, 1.8) - 0.4;
			float diag = (px.x * 0.7 + px.y * 0.7) / frame_pixels.x;
			float glint_band = 1.0 - smoothstep(0.0, 0.055, abs(diag - sweep_pos));
			float glint = glint_band * step(0.32, facet + hot * 0.5) * (0.28 + charge * 0.55);

			// 分切面蓄力：暗切面保留浓郁深紫立体感，高切面与棱线率先透亮
			float dark_preserve = smoothstep(0.12, 0.55, facet);
			float energy = facet * (0.68 + charge * 0.24 * dark_preserve)
				+ hot * (0.20 + charge * 0.42)
				+ glint * 0.34;

			// 释放瞬间短促闪光：按切面强弱分级爆发，始终保留棱角与暗面轮廓
			float flash_boost = flash * (0.10 + facet * 0.45 + hot * 0.50);
			energy = clamp(energy + flash_boost, 0.05, 1.0);

			vec3 col = sample_gem_ramp(energy);

			// 高蓄力/释放时，仅给最锐利的棱线与高光点叠加冷白晶辉
			float sparkle = step(0.80, hot) * (charge * 0.32 + flash * 0.62);
			col = mix(col, vec3(1.0, 0.97, 1.0), clamp(sparkle, 0.0, 0.85));

			COLOR = vec4(col, base.a);
		} else {
			// 木质与描边区域：按枯根距宝石内侧权重叠加像素化紫光反射
			float bounce = data.a;
			// 过滤描边（描边很暗且 data.a 极低）
			float is_wood = step(0.03, bounce);
			float light_drive = 0.22 + charge * 0.68 + flash * 0.55;
			float rim = clamp(bounce * light_drive * wood_bounce_strength, 0.0, 0.72) * is_wood;
			// 将反光量化为 4 档像素色阶，保持像素风统一
			rim = floor(rim * 5.0) / 5.0;

			// 使用柔和的提亮混合，避免把枯木洗成纯紫
			vec3 lit_wood = mix(base.rgb, max(base.rgb, bounce_color), rim * 0.68)
				+ bounce_color * rim * 0.24;
			COLOR = vec4(clamp(lit_wood, 0.0, 1.0), base.a);
		}
	}
}
