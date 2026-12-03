shader_type canvas_item;
// 冷暖与材质精准分离版森林着色器：
// 1. 树干与枝条（周围无绿叶点阵）独立映射为温润胡桃/雪松木褐或远山青灰；
// 2. 灌木球体内部与树冠（本身或邻域含绿叶点阵 G > max(R, B)）映射为深浅橄榄森林绿与暖阳金绿！

uniform vec3 dark_remap = vec3(0.20, 0.14, 0.12);
uniform vec3 mid_remap = vec3(0.35, 0.25, 0.20);
uniform vec3 sky_remap = vec3(0.54, 0.42, 0.33);
uniform vec3 leaf_dark = vec3(0.22, 0.36, 0.19);
uniform vec3 leaf_boost = vec3(0.56, 0.74, 0.32);
uniform float wind_amp_px : hint_range(0.0, 2.5) = 0.0;
uniform float wind_speed : hint_range(0.2, 5.0) = 1.6;
uniform float wind_wave_x : hint_range(0.0, 40.0) = 22.0;
uniform float top_uv_y : hint_range(0.0, 1.0) = 0.58;
uniform float root_uv_y : hint_range(0.0, 1.0) = 0.92;

void fragment() {
	vec2 sample_uv = UV;
	if (wind_amp_px > 0.001) {
		float span = max(0.001, root_uv_y - top_uv_y);
		float w = clamp((root_uv_y - UV.y) / span, 0.0, 1.0);
		float gust = sin(TIME * wind_speed + UV.x * wind_wave_x)
			+ 0.35 * sin(TIME * wind_speed * 1.67 + UV.x * wind_wave_x * 0.5);
		float shift_px = round(gust * wind_amp_px * w);
		sample_uv.x = clamp(UV.x - shift_px * TEXTURE_PIXEL_SIZE.x, 0.0, 1.0);
	}

	vec4 tex = texture(TEXTURE, sample_uv);
	if (tex.a < 0.01) {
		discard;
	}

	float lum = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
	float pure_leaf = clamp((tex.g - max(tex.r, tex.b)) * 6.2, 0.0, 1.0);

	// 探测邻域是否存在绿叶点阵：灌木球体内部立即归入深橄榄叶簇色，而光秃树干保持纯正胡桃木褐！
	vec2 ps = TEXTURE_PIXEL_SIZE;
	float near_g = 0.0;
	vec4 s1 = texture(TEXTURE, sample_uv + vec2(ps.x * 7.0, -ps.y * 7.0));
	vec4 s2 = texture(TEXTURE, sample_uv + vec2(-ps.x * 7.0, -ps.y * 7.0));
	vec4 s3 = texture(TEXTURE, sample_uv + vec2(ps.x * 13.0, -ps.y * 4.0));
	vec4 s4 = texture(TEXTURE, sample_uv + vec2(-ps.x * 13.0, -ps.y * 4.0));
	vec4 s5 = texture(TEXTURE, sample_uv + vec2(0.0, -ps.y * 14.0));
	vec4 s6 = texture(TEXTURE, sample_uv + vec2(0.0, ps.y * 10.0));
	near_g = max(near_g, (s1.g - max(s1.r, s1.b)) * s1.a);
	near_g = max(near_g, (s2.g - max(s2.r, s2.b)) * s2.a);
	near_g = max(near_g, (s3.g - max(s3.r, s3.b)) * s3.a);
	near_g = max(near_g, (s4.g - max(s4.r, s4.b)) * s4.a);
	near_g = max(near_g, (s5.g - max(s5.r, s5.b)) * s5.a);
	near_g = max(near_g, (s6.g - max(s6.r, s6.b)) * s6.a);
	float in_bush = clamp(near_g * 9.0, 0.0, 1.0) * smoothstep(0.56, 0.64, sample_uv.y);

	float canopy_band = (1.0 - smoothstep(0.44, 0.60, sample_uv.y)) * step(0.02, root_uv_y);
	float leaf_w = max(pure_leaf, max(in_bush * 0.88, canopy_band * 0.72));

	vec3 trunk_col = mix(dark_remap, mid_remap, smoothstep(0.07, 0.28, lum));
	trunk_col = mix(trunk_col, sky_remap, smoothstep(0.26, 0.54, lum));

	vec3 foliage_col = mix(leaf_dark, leaf_boost, clamp(pure_leaf * 0.82 + smoothstep(0.08, 0.36, lum) * 0.32, 0.0, 1.0));
	vec3 final_rgb = mix(trunk_col, foliage_col, leaf_w);

	COLOR = vec4(final_rgb, tex.a);
}
