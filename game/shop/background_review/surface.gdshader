shader_type canvas_item;

// 诊断模式：0 实时渲染，1 原始底色，2 原始法线。
uniform int diagnostic = 0;
// 法线起伏倍率（无单位倍率）。
uniform float normal_strength : hint_range(0.0, 2.0) = 0.85;
// 材质类别：0 通用木料，1 玻璃药瓶，2 金属五金，3 红绒软包，4 羊皮卷轴/浅物，5 顶棚布料。
uniform int material_kind = 0;
// 景深与体块明度倍率（用于区分背景退让、前景柜台与柜内背板）。
uniform float exposure : hint_range(0.2, 1.6) = 1.0;
// 材质色偏校正（用于压住刺眼灰白道具并区分前后冷暖）。
uniform vec3 albedo_tint = vec3(1.0, 1.0, 1.0);
// 像素色阶步数（硬朗像素感与平滑受光的混合权重）。
uniform float band_blend : hint_range(0.0, 1.0) = 0.58;
// 镜面高光强度（玻璃与金属开启，木料低值，绒面为 0）。
uniform float specular_strength : hint_range(0.0, 1.5) = 0.08;
// 镜面高光阈值（越接近 1.0 越集中在硬朗像素亮点）。
uniform float specular_threshold : hint_range(0.5, 0.995) = 0.92;
// 漫反射包绕倍率（丝绒偏高，木料/金属偏低）。
uniform float wrap_amount : hint_range(0.0, 0.5) = 0.14;
// 1 像素轮廓暗边强度（0 关闭，1 完整暗暖轮廓，消除 3D 低清毛边）。
uniform float outline_strength : hint_range(0.0, 1.0) = 0.0;
// 内部法线折角微暗缝强度（增强木框榫缝与器物折面清晰度）。
uniform float crease_strength : hint_range(0.0, 1.0) = 0.0;
// 是否启用玻璃/绒布微边缘光。
uniform float rim_strength : hint_range(0.0, 0.6) = 0.0;
// 略微柔和过噪纹理的均值混合（仅用于退后的背景/背板，0 为完全原始纹理）。
uniform float grain_soften : hint_range(0.0, 0.6) = 0.0;

varying float v_edge_mask;
varying float v_crease_mask;

vec3 decode_normal(vec3 encoded) {
	return normalize(encoded * 2.0 - 1.0);
}

void fragment() {
	vec4 pigment = texture(TEXTURE, UV);
	if (pigment.a < 0.01) {
		discard;
	}
	vec3 map = texture(NORMAL_TEXTURE, UV).rgb;
	vec3 n = normalize(mix(vec3(0.0, 0.0, 1.0), map * 2.0 - 1.0, normal_strength));
	NORMAL_MAP = n * 0.5 + 0.5;

	if (diagnostic == 1) {
		COLOR = pigment;
		v_edge_mask = 0.0;
		v_crease_mask = 0.0;
	} else if (diagnostic == 2) {
		COLOR = vec4(map, pigment.a);
		v_edge_mask = 0.0;
		v_crease_mask = 0.0;
	} else {
		vec2 px = TEXTURE_PIXEL_SIZE;
		vec3 base_rgb = pigment.rgb;

		// 可选轻柔木纹降噪（让退后的柜内背板不再与前景木框打架）
		if (grain_soften > 0.001) {
			vec4 s1 = texture(TEXTURE, UV + vec2(px.x, 0.0));
			vec4 s2 = texture(TEXTURE, UV - vec2(px.x, 0.0));
			vec4 s3 = texture(TEXTURE, UV + vec2(0.0, px.y));
			vec4 s4 = texture(TEXTURE, UV - vec2(0.0, px.y));
			float wsum = 1.0;
			vec3 acc = base_rgb;
			if (s1.a > 0.5) { acc += s1.rgb; wsum += 1.0; }
			if (s2.a > 0.5) { acc += s2.rgb; wsum += 1.0; }
			if (s3.a > 0.5) { acc += s3.rgb; wsum += 1.0; }
			if (s4.a > 0.5) { acc += s4.rgb; wsum += 1.0; }
			base_rgb = mix(base_rgb, acc / wsum, grain_soften);
		}

		// 1 像素透明轮廓检测（Selective Outline）与内部法线折角检测
		float border_hit = 0.0;
		float crease_hit = 0.0;
		if (outline_strength > 0.001 || crease_strength > 0.001) {
			vec2 dirs[4] = vec2[](vec2(1.0, 0.0), vec2(-1.0, 0.0), vec2(0.0, 1.0), vec2(0.0, -1.0));
			vec3 n_raw = decode_normal(map);
			for (int i = 0; i < 4; i++) {
				vec2 suv = UV + dirs[i] * px;
				bool out_bounds = suv.x < 0.0 || suv.x > 1.0 || suv.y < 0.0 || suv.y > 1.0;
				vec4 nb = out_bounds ? vec4(0.0) : texture(TEXTURE, suv);
				if (nb.a < 0.5) {
					border_hit = 1.0;
				} else if (crease_strength > 0.001) {
					vec3 nb_n = decode_normal(texture(NORMAL_TEXTURE, suv).rgb);
					float ndot = dot(n_raw, nb_n);
					if (ndot < 0.62) {
						crease_hit = max(crease_hit, clamp((0.62 - ndot) * 2.2, 0.0, 1.0));
					}
				}
			}
		}

		v_edge_mask = border_hit * outline_strength;
		v_crease_mask = crease_hit * crease_strength * (1.0 - v_edge_mask * 0.5);

		vec3 styled = base_rgb * albedo_tint * exposure;
		// 轮廓线使用深暖紫褐收边（Sel-out），比死黑更通透高级
		vec3 outline_ink = mix(vec3(0.09, 0.06, 0.09), styled * vec3(0.32, 0.24, 0.30), 0.55);
		styled = mix(styled, outline_ink, v_edge_mask * 0.82);
		styled *= (1.0 - v_crease_mask * 0.34);

		COLOR = vec4(styled, pigment.a);
	}
}

void light() {
	if (diagnostic != 0) {
		LIGHT = vec4(0.0);
	} else {
		float raw_ndotl = dot(NORMAL, LIGHT_DIRECTION);
		float wrapped = clamp((raw_ndotl + wrap_amount) / (1.0 + wrap_amount), 0.0, 1.0);

		// 4 阶硬朗像素明暗带 + 色相偏移（冷紫阴影 → 暖金受光）
		float q_band = floor(wrapped * 4.0 + 0.15) / 4.0;
		float tone = mix(wrapped, q_band, band_blend);
		float atten_q = mix(LIGHT_COLOR.a, floor(LIGHT_COLOR.a * 5.0 + 0.12) / 5.0, 0.40);

		// 冷暖色相偏移：暗部偏冷紫蓝，亮部偏暖琥珀金
		vec3 cool_shadow = (material_kind == 3)
			? vec3(0.58, 0.42, 0.72)
			: vec3(0.56, 0.52, 0.76);
		vec3 warm_highlight = (material_kind == 3)
			? vec3(1.16, 0.96, 0.98)
			: vec3(1.16, 1.06, 0.88);
		vec3 hue_shift = mix(cool_shadow, warm_highlight, smoothstep(0.08, 0.88, tone));

		// 硬边像素镜面高光（玻璃药水瓶、金属器皿与黄铜五金）
		vec3 half_vec = normalize(LIGHT_DIRECTION + vec3(0.0, 0.0, 1.0));
		float spec_dot = max(0.0, dot(NORMAL, half_vec));
		float spec_hard = step(specular_threshold, spec_dot);
		float spec_soft = smoothstep(specular_threshold - 0.08, specular_threshold + 0.02, spec_dot);
		float spec = mix(spec_soft, spec_hard, 0.72) * specular_strength * (1.0 - v_edge_mask * 0.85);
		spec *= step(0.18, atten_q);

		// 玻璃瓶与丝绒的微弱边缘掠射光（提升材质区分度）
		float grazing = pow(1.0 - clamp(NORMAL.z, 0.0, 1.0), 2.2) * rim_strength * smoothstep(0.15, 0.75, wrapped);
		vec3 rim_col = (material_kind == 1)
			? mix(COLOR.rgb * 1.45, vec3(0.95, 0.92, 1.0), 0.35)
			: mix(COLOR.rgb * 1.25, vec3(1.0, 0.78, 0.76), 0.25);

		vec3 spec_tint = (material_kind == 2)
			? mix(vec3(1.0, 0.93, 0.78), COLOR.rgb * 1.6, 0.35)
			: vec3(1.0, 0.97, 0.90);

		vec3 diffuse_term = COLOR.rgb * hue_shift * tone;
		vec3 lit = (diffuse_term + spec_tint * spec + rim_col * grazing) * LIGHT_COLOR.rgb * LIGHT_ENERGY;
		LIGHT = vec4(lit, atten_q);
	}
}
