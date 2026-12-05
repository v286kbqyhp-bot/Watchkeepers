shader_type canvas_item;
render_mode blend_mix;
#include "res://battle/board/board_projection.gdshaderinc"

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

// 精灵图集网格规格（用于把扫光与水线锁定到单帧像素坐标）
uniform vec2 sheet_grid = vec2(6.0, 4.0);
uniform vec2 frame_pixels = vec2(128.0, 128.0);
// 烘焙外轮廓深色描边不透明度（0.0 隐藏描边，1.0 保留原始 1px 深色描边 RGB(26,20,36)）
uniform float outline_opacity : hint_range(0.0, 1.0) = 1.0;
uniform bool hit_flash = false;
uniform vec4 transfer_light : source_color = vec4(0.0);

// 涉水浸没参数（适配 unit_wading.gdshader 水线白带与小腿水下遮挡，默认 0 不影响非战场预览）
uniform float water_immersion : hint_range(0.0, 1.0) = 0.0;
uniform float water_calf_depth : hint_range(0.0, 16.0) = 5.5;
uniform float water_foot_y = 61.0;
// 同一脚底锚点用于出土时的地面裁切，单位本身仍使用当前动作图集。
uniform float emerge_depth = 0.0;
// 战场绑定实际水域；独立法杖预览默认不使用地图遮罩。
uniform sampler2D water_field : filter_nearest, repeat_disable;
uniform bool water_field_enabled = false;
varying vec2 world_pos;
varying vec4 instance_tint;
uniform vec4 preview_tint : source_color = vec4(1.0, 1.0, 1.0, 0.0);

void vertex() {
	instance_tint = COLOR;
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

float water_at_world(vec2 wp) {
	if (!water_field_enabled) { return 1.0; }
	vec2 pixel = floor(wp) + 0.5;
	vec2 field_uv = board_field_uv(pixel);
	if (any(lessThan(field_uv, vec2(0.0))) || any(greaterThanEqual(field_uv, vec2(1.0)))) {
		return 0.0;
	}
	vec3 field = texture(water_field, field_uv).rgb;
	return step(0.5, field.r) * smoothstep(0.0, 2.5, field.g * 24.0);
}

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
	bool is_outline = all(lessThan(abs(base.rgb - vec3(26.0, 20.0, 36.0) / 255.0), vec3(0.015)));
	if (is_outline && outline_opacity <= 0.01) {
		discard;
	}

	// 单帧内像素坐标（用于涉水裁切与切面扫光）
	vec2 local_uv = fract(UV * sheet_grid);
	vec2 px = floor(local_uv * frame_pixels);
	if (emerge_depth > 0.0 && px.y + emerge_depth > floor(water_foot_y)) {
		discard;
	}

	// 涉水小腿水下遮挡与水线白沫带：按该腿柱入水交界点采样水域，避免斜岸处脚尖穿过岸线冒出断节。
	float water_foam = 0.0;
	if (water_immersion > 0.01) {
		float rel_y = px.y - water_foot_y;
		float base_waterline = -water_calf_depth * water_immersion;
		vec2 entry_world = world_pos - vec2(0.0, max(0.0, rel_y - base_waterline));
		float local_water = max(water_at_world(world_pos), water_at_world(entry_world));
		if (local_water > 0.05) {
			float eff_immersion = water_immersion * local_water;
			float waterline = -water_calf_depth * eff_immersion;
			if (rel_y > waterline) {
				discard;
			} else if (abs(rel_y - waterline) < 1.05) {
				water_foam = eff_immersion;
			}
		}
	}

	vec4 out_col = base;
	if (fx_enabled >= 0.5) {
		vec4 data = texture(data_tex, UV);
		float is_gem = step(0.5, data.r);

		if (is_gem > 0.5) {
			float facet = data.g;
			float hot = data.b;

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

			out_col = vec4(col, base.a);
		} else {
			// 木质与描边区域：按枯根距宝石内侧权重叠加像素化紫光反射
			float bounce = data.a;
			float is_wood = step(0.03, bounce);
			float light_drive = 0.22 + charge * 0.68 + flash * 0.55;
			float rim = clamp(bounce * light_drive * wood_bounce_strength, 0.0, 0.72) * is_wood;
			rim = floor(rim * 5.0) / 5.0;

			vec3 lit_wood = mix(base.rgb, max(base.rgb, bounce_color), rim * 0.68)
				+ bounce_color * rim * 0.24;
			out_col = vec4(clamp(lit_wood, 0.0, 1.0), base.a);
		}
	}

	if (hit_flash && !is_outline) {
		out_col.rgb = vec3(1.0);
	}
	if (water_foam > 0.01) {
		out_col.rgb = mix(out_col.rgb, vec3(0.88, 0.97, 0.94), water_foam * 0.92);
	}
	float luminance = dot(out_col.rgb, vec3(0.299, 0.587, 0.114));
	out_col.rgb = mix(out_col.rgb, preview_tint.rgb * (0.45 + luminance * 0.55), preview_tint.a);
	out_col.rgb = mix(out_col.rgb, transfer_light.rgb, transfer_light.a);
	if (is_outline) {
		out_col.a *= outline_opacity;
	}
	COLOR = out_col * instance_tint;
}
