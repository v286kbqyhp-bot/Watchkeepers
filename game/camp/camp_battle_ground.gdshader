shader_type canvas_item;
render_mode unshaded;
// 1:1 复刻战斗场景原版地面（game/battle/terrain/base/patch_ground.gdshader）：
// 全屏铺满原版像素草地（grass.png + blend_breakup.png 连片深浅色块），偶发点缀独立自然泥土斑块（dirt.png），使用局部像素坐标确保在 2D 编辑器任意缩放下像素比例与战斗完全一致。

uniform sampler2D dirt_tex : source_color, filter_nearest, repeat_enable;
uniform sampler2D grass_tex : source_color, filter_nearest, repeat_enable;
uniform sampler2D blend_breakup : filter_nearest, repeat_enable;

varying vec2 local_px;

void vertex() {
	local_px = VERTEX;
}

float patch_dist(vec2 p, vec2 center, vec2 radii) {
	return length((p - center) / radii);
}

void fragment() {
	vec2 delta = floor(local_px) + 0.5 - vec2(320.0, 120.0);
	vec2 cell = vec2(delta.x / 24.0 + delta.y / 12.0, -delta.x / 24.0 + delta.y / 12.0) * 0.5;
	vec2 uv = (cell + 0.5) / 4.0;

	float breakup = texture(blend_breakup, uv * 0.69 + vec2(0.17, 0.31)).r;
	float fine = texture(blend_breakup, uv * 1.91 + vec2(0.47, 0.09)).r;
	vec2 warped = cell + vec2(breakup - 0.5, fine - 0.5) * 0.72;

	// 零星独立的自然泥土斑块（全图以绿地为主，仅偶现几片泥土，与战斗地面算法完全一致）
	float soil_shape = min(
		patch_dist(warped, vec2(2.6, 3.6), vec2(2.1, 1.7)),
		patch_dist(warped, vec2(-2.4, 2.2), vec2(1.6, 1.3))
	);
	soil_shape = min(soil_shape, patch_dist(warped, vec2(6.8, 1.2), vec2(1.7, 1.4)));
	soil_shape = min(soil_shape, patch_dist(warped, vec2(1.2, 8.2), vec2(1.8, 1.4)));
	soil_shape = min(soil_shape, patch_dist(warped, vec2(7.6, 6.8), vec2(1.5, 1.2)));
	soil_shape = min(soil_shape, patch_dist(warped, vec2(-1.8, 6.6), vec2(1.4, 1.15)));

	float soil_weight = 1.0 - smoothstep(0.90, 1.14, soil_shape + (fine - 0.5) * 0.36);

	vec3 dirt = texture(dirt_tex, uv).rgb;
	vec3 grass = texture(grass_tex, uv).rgb;
	float tone = texture(blend_breakup, uv * 0.31 + vec2(0.53, 0.70)).r;
	grass *= mix(vec3(0.91, 0.95, 0.87), vec3(1.06, 1.035, 1.0), tone);

	vec3 terrain = mix(grass, dirt, soil_weight);
	COLOR = vec4(terrain, 1.0);
}
