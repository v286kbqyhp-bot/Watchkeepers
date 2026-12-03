shader_type canvas_item;
// 纯 2D 像素花草微风摇曳 Shader（整数纹素位移，绝不产生亚像素模糊或锯齿破边）：
// - 根部（UV.y >= root_uv_y）完全锚定不动；
// - 冠部/草尖（UV.y < root_uv_y）随横风正弦波产生整像素（1px）左右轻摆。

uniform float speed : hint_range(0.2, 6.0) = 2.1;
uniform float amp_px : hint_range(0.0, 3.0) = 1.15;
uniform float phase : hint_range(0.0, 6.28318) = 0.0;
uniform float wave_x_scale : hint_range(0.0, 40.0) = 0.0;
uniform float root_uv_y : hint_range(0.0, 1.0) = 0.75;
uniform float top_uv_y : hint_range(0.0, 1.0) = 0.0;
// 图集中的采样矩形，单位为纹素。宽度为零时使用整张纹理。
uniform vec4 atlas_rect = vec4(0.0);
uniform float wind_seconds = -1.0;
uniform float shade_floor : hint_range(0.0, 1.0) = 0.0;
uniform vec2 wind_field = vec2(0.0);
varying vec4 sprite_tint;
varying float plant_phase;

void vertex() {
	sprite_tint = COLOR;
	plant_phase = phase + MODEL_MATRIX[3].x * wind_field.x + wind_field.y;
}

void fragment() {
	vec2 origin = atlas_rect.xy * TEXTURE_PIXEL_SIZE;
	vec2 extent = atlas_rect.z > 0.0 ? atlas_rect.zw * TEXTURE_PIXEL_SIZE : vec2(1.0);
	vec2 local_uv = (UV - origin) / extent;
	float t = wind_seconds < 0.0 ? TIME : wind_seconds;
	float span = max(0.001, root_uv_y - top_uv_y);
	float weight = clamp((root_uv_y - local_uv.y) / span, 0.0, 1.0);
	float gust = sin(t * speed + plant_phase + local_uv.x * wave_x_scale)
		+ 0.35 * sin(t * speed * 1.73 + plant_phase * 1.7 + local_uv.x * wave_x_scale * 0.5);
	float shift_px = round(gust * amp_px * weight) * sign(dFdx(UV.x));
	vec2 sample_uv = vec2(UV.x - shift_px * TEXTURE_PIXEL_SIZE.x, UV.y);
	if (sample_uv.x < origin.x || sample_uv.x >= origin.x + extent.x) {
		COLOR = vec4(0.0);
	} else {
		vec4 leaf = texture(TEXTURE, sample_uv);
		COLOR = vec4(mix(vec3(shade_floor), vec3(1.0), leaf.rgb), leaf.a) * sprite_tint;
	}
}
