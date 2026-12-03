shader_type canvas_item;
render_mode unshaded;

// 原 HD-2D 镜头挂在低分辨率 ViewportTexture 上。此场景在近景合成前取屏，
// 光圈与泛光半径仍以营地原画像素为单位。
uniform sampler2D camp_screen : hint_screen_texture, repeat_disable, filter_nearest;
uniform float world_pixel_scale = 2.0;
// 原画中，屏幕顶边与底边对应的纵向归一化坐标。
uniform vec2 visible_world_y = vec2(0.0, 1.0);
// 《三角战略》HD-2D 光学镜头 + 24h 电影级大气着色器（兼容 Godot 4.7 gl_compatibility）：
// 1. 移轴微缩景深（Tilt-Shift Bokeh DOF）：中央交互带 100% 锐利像素，上下远近景圆盘散焦
// 2. 拒绝脏灰黑纱：严格“先染 10 节点环境光，再算太阳主光抵消” + 独立阴影染色（冷靛蓝 / 暗紫红）
// 3. 像素画调色避坑：克制 Lift 防牛奶雾 + 物理 EV 曝光 + 低阈值柔和 Bloom（暖灯与水面波光泛起柔光）
// 4. 斜向晨昏丁达尔光雾与柔和胶片暗角

// 营地时钟驱动环境光与阴影，开场使用 07:30。
uniform vec3 ambient_color : source_color = vec3(0.98, 0.98, 1.0);
uniform vec3 sun_color : source_color = vec3(1.0, 0.96, 0.88);
uniform float sun_strength : hint_range(0.0, 1.2) = 0.22;
uniform sampler2D hearth_falloff : filter_linear, repeat_disable;
uniform vec4 hearth_uv = vec4(0.5, 0.5, 1.0, 1.0);
uniform float hearth_adaptation = 0.0;
uniform vec3 shadow_tint : source_color = vec3(0.86, 0.90, 1.02);
uniform float shadow_tint_strength : hint_range(0.0, 1.0) = 0.28;

uniform float exposure_ev : hint_range(-1.5, 1.0) = 0.0;
uniform float lift : hint_range(0.0, 0.05) = 0.002;
uniform float contrast : hint_range(0.85, 1.35) = 1.06;
uniform float saturation : hint_range(0.75, 1.35) = 1.06;

// --- 柔和光学 Bloom 参数 ---
uniform float bloom_threshold : hint_range(0.4, 1.2) = 0.82;
uniform float bloom_intensity : hint_range(0.0, 1.5) = 0.36;
uniform vec3 bloom_tint : source_color = vec3(1.0, 0.88, 0.68);

// --- 《三角战略》移轴微缩景深（Tilt-Shift DOF）与大气光束 ---
uniform float dof_Focus_y : hint_range(0.2, 0.8) = 0.53;
uniform float dof_clear_band : hint_range(0.05, 0.45) = 0.25;
uniform float dof_max_blur_px : hint_range(0.0, 8.0) = 2.6;
uniform float vignette_strength : hint_range(0.0, 0.6) = 0.22;
uniform float godray_strength : hint_range(0.0, 0.5) = 0.08;
uniform vec3 godray_color : source_color = vec3(1.0, 0.86, 0.62);
uniform float time_sec = 0.0;

void fragment() {
	vec2 tex_px = SCREEN_PIXEL_SIZE * world_pixel_scale;

	// 1. 移轴微缩景深：中心清晰保护带 0 模糊，上下边缘平滑进入 12-tap Vogel 黄金角圆盘散焦
	float world_y = mix(visible_world_y.x, visible_world_y.y, UV.y);
	float dist_y = abs(world_y - dof_Focus_y);
	float dof_factor = smoothstep(dof_clear_band, 0.50, dist_y);
	// 下方近景比上方远景略强一点点，模拟微距俯拍沙盘镜头
	float near_boost = world_y > dof_Focus_y ? 1.18 : 0.92;
	float blur_r = dof_factor * dof_max_blur_px * near_boost;
	vec3 base = texture(camp_screen, SCREEN_UV).rgb;
	if (blur_r > 0.15) {
		vec3 acc = base * 1.5;
		float wsum = 1.5;
		for (int i = 0; i < 12; i++) {
			float fi = float(i);
			float r = sqrt((fi + 0.5) / 12.0) * blur_r;
			float a = fi * 2.3999632;
			vec2 suv = clamp(SCREEN_UV + vec2(cos(a), sin(a)) * r * tex_px, vec2(0.001), vec2(0.999));
			float w = 1.0 - fi * 0.04;
			acc += texture(camp_screen, suv).rgb * w;
			wsum += w;
		}
		base = acc / wsum;
	}

	// 2. 24h 电影大气染色：严格“先染环境光，再算太阳抵消”，隔离高光自发光（火苗/魔法/水面闪点）
	float raw_luma = dot(base, vec3(0.299, 0.587, 0.114));
	float emissive_guard = smoothstep(0.76, 0.98, max(max(base.r, base.g), base.b));

	// 第一步：先染 10 节点环境光
	vec3 env_lit = base * ambient_color;
	// 第二步：受光亮面叠加太阳主光补偿（还原物体受阳面通透本色，拒绝灰纱）
	float sun_mask = smoothstep(0.18, 0.78, raw_luma);
	vec3 sun_lit = env_lit + base * sun_color * (sun_strength * sun_mask);
	// 第三步：暗部阴影独立推向清晨冷靛蓝 / 黄昏暗紫红
	float shadow_mask = 1.0 - smoothstep(0.08, 0.56, raw_luma);
	vec3 shadow_graded = mix(sun_lit, sun_lit * shadow_tint, shadow_mask * shadow_tint_strength);

	// 保护高自发光像素（火把/篝火/亮晶石）不被夜色环境光压灭
	vec3 lit = mix(shadow_graded, base * mix(vec3(1.0), sun_color, 0.25), emissive_guard * 0.78);
	// 点光已经照在地面、衣服和火盆上。保留光区内的暖色反射，随实际灯的衰减退出夜色调色。
	if (hearth_adaptation > 0.001) {
		vec2 uv = (UV - hearth_uv.xy) * hearth_uv.zw + vec2(0.5);
		float falloff = texture(hearth_falloff, uv).a;
		float warmth = smoothstep(0.015, 0.30, base.r - base.b);
		vec3 fire_lit = base * vec3(1.12, 0.83, 0.56);
		lit = mix(lit, fire_lit, clamp(hearth_adaptation * falloff * warmth, 0.0, 1.0));
		float core = (1.0 - smoothstep(0.10, 0.19, length(uv - 0.5)))
			* smoothstep(0.76, 0.94, min(base.r, base.g)) * smoothstep(0.30, 0.60, base.b);
		lit = mix(lit, base * exp2(-min(exposure_ev, 0.0)), clamp(core * hearth_adaptation, 0.0, 1.0));
	}

	// 3. 物理 EV 曝光 + 克制清晨 Lift（防牛奶雾）
	lit *= exp2(exposure_ev);
	lit = lit + vec3(lift) * (1.0 - clamp(lit, 0.0, 1.0));

	// 4. 低阈值柔和 Bloom（让深夜暖灯、火光与水面高光自然泛起柔光）
	if (bloom_intensity > 0.005) {
		vec3 glow = vec3(0.0);
		float bwsum = 0.0;
		for (int i = 0; i < 12; i++) {
			float fi = float(i);
			float r = mix(1.4, 5.2, (fi + 0.5) / 12.0);
			float a = fi * 2.3999632 + 0.4;
			vec2 suv = clamp(SCREEN_UV + vec2(cos(a), sin(a)) * r * tex_px, vec2(0.001), vec2(0.999));
			vec3 s = texture(camp_screen, suv).rgb;
			float lum = max(max(s.r, s.g), s.b);
			float knee = smoothstep(bloom_threshold - 0.14, bloom_threshold + 0.22, lum);
			float w = 1.0 - (fi / 18.0);
			glow += s * knee * w;
			bwsum += w;
		}
		lit += (glow / max(bwsum, 0.001)) * bloom_tint * bloom_intensity;
	}

	// 5. 斜向丁达尔晨昏光束（左上斜照的极轻空气光幕）
	if (godray_strength > 0.003) {
		float diag = UV.x * 0.78 - UV.y * 0.52;
		float shaft1 = sin(diag * 15.0 + time_sec * 0.18) * 0.5 + 0.5;
		float shaft2 = sin(diag * 27.0 - time_sec * 0.11 + 1.7) * 0.5 + 0.5;
		float rays = pow(shaft1 * 0.6 + shaft2 * 0.4, 2.6);
		float corner_falloff = (1.0 - smoothstep(0.0, 0.85, length((UV - vec2(0.18, 0.08)) * vec2(0.85, 1.15))));
		lit += godray_color * rays * corner_falloff * godray_strength;
	}

	// 6. 柔和 S-Curve 对比度、饱和度与《三角战略》胶片微暗角
	lit = clamp((lit - 0.5) * contrast + 0.5, 0.0, 1.0);
	float post_luma = dot(lit, vec3(0.299, 0.587, 0.114));
	lit = mix(vec3(post_luma), lit, saturation);

	vec2 vd = (UV - vec2(0.5, 0.52)) * vec2(1.16, 1.24);
	float vig = 1.0 - clamp(dot(vd, vd) * vignette_strength * 1.35, 0.0, vignette_strength);
	lit *= vig;

	COLOR = vec4(clamp(lit, 0.0, 1.0), 1.0);
}
