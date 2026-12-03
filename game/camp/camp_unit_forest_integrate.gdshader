shader_type canvas_item;
// 林荫与脚底遮挡沿用营地色稿。火盆和沿昼弧移动的林隙主光共用人物的轮廓法线。

uniform sampler2D dapple_tex : filter_nearest, repeat_enable;
uniform vec2 sheet_grid = vec2(5.0, 2.0);
uniform float dapple_strength = 0.30;
uniform float haze_amount = 0.09;
uniform float foot_uv_y = 0.885;
uniform vec2 world_seed = vec2(0.0, 0.0);

uniform vec3 forest_shadow_col = vec3(0.20, 0.16, 0.21);
uniform vec3 forest_ambient_col = vec3(0.97, 0.92, 0.83);
uniform vec3 forest_haze_col = vec3(0.55, 0.52, 0.45);
uniform vec3 grass_occlusion_col = vec3(0.32, 0.42, 0.22);

varying vec4 v_modulate;

void vertex() {
	v_modulate = COLOR;
}

float hash11(float p) {
	return fract(sin(p * 127.1 + 311.7) * 43758.5453);
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	if (tex.a < 0.45) {
		discard;
	}

	vec2 f_uv = fract(UV * sheet_grid);
	vec2 px = floor(f_uv * 80.0);

	// 1. 像素色阶收拢，压平刺眼棚拍纯白高光
	vec3 col = floor(tex.rgb * 8.0 + 0.5) / 8.0;
	col = min(col, vec3(0.90));
	float luma = dot(col, vec3(0.299, 0.587, 0.114));

	// 2. 温暖林间晨光漫反射 + 暗部归入暖褐靛蓝林荫（冷暖互补，不发绿）
	col *= forest_ambient_col;
	float shadow_w = 1.0 - smoothstep(0.10, 0.48, luma);
	col = mix(col, mix(forest_shadow_col, col * vec3(0.68, 0.64, 0.72), 0.42), shadow_w * 0.68);

	// 3. 树冠叶隙斑驳投影落在头肩与衣袍上
	vec2 d_uv = (px + world_seed) / 96.0;
	float n1 = texture(dapple_tex, d_uv * 0.85 + vec2(0.13, 0.29)).r;
	float n2 = texture(dapple_tex, d_uv * 1.75 + vec2(0.57, 0.11)).r;
	float leaf_shade = smoothstep(0.44, 0.70, n1 * 0.62 + n2 * 0.38);
	col = mix(col, col * vec3(0.68, 0.65, 0.72), leaf_shade * dapple_strength);

	// 角色从火盆和林隙两处受光。轮廓法线让亮面跟随现场光源和角色位置。
	vec2 texel_x = vec2(TEXTURE_PIXEL_SIZE.x, 0.0);
	float rim_x = texture(TEXTURE, UV - texel_x).a - texture(TEXTURE, UV + texel_x).a;
	float torso_x = clamp((f_uv.x - 0.5) * 4.0, -0.85, 0.85);
	vec2 texel_y = vec2(0.0, TEXTURE_PIXEL_SIZE.y);
	float rim_y = texture(TEXTURE, UV - texel_y).a - texture(TEXTURE, UV + texel_y).a;
	NORMAL = normalize(vec3(torso_x + rim_x * 0.75, (f_uv.y - 0.5) + rim_y * 0.7, 0.65));

	// 5. 脚底橄榄苔草与泥影掩映（自然融入草土交界）
	float grass_blade_h = 0.016 + 0.024 * step(0.44, hash11(px.x + world_seed.x));
	float foot_ao = smoothstep(foot_uv_y - 0.060, foot_uv_y, f_uv.y);
	col = mix(col, forest_shadow_col * 0.82, foot_ao * 0.52);
	float blade_cover = smoothstep(foot_uv_y - grass_blade_h, foot_uv_y - grass_blade_h + 0.008, f_uv.y);
	col = mix(col, grass_occlusion_col, blade_cover * 0.76);

	// 6. 极轻柔的暖灰晨雾空气透视
	col = mix(col, forest_haze_col, haze_amount);

	COLOR = vec4(col * v_modulate.rgb, tex.a * v_modulate.a);
}
