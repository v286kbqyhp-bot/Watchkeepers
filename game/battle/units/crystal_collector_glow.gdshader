shader_type canvas_item;
render_mode unshaded;
#include "res://battle/presentation/silhouette_outline.gdshaderinc"

// 与颜色图集逐帧配准；遮罩已包含前方金属和玻璃的遮挡。
uniform sampler2D crystal_mask : filter_nearest, repeat_disable;
uniform vec4 glow_color : source_color = vec4(0.20, 0.72, 1.0, 1.0);
// 亮度倍率。0 关闭发光；1 为当前默认，不改变底图颜色。
uniform float glow_strength : hint_range(0.0, 2.0) = 1.0;
// 秒，随两秒工作循环推进，暂停工作时一同暂停。
uniform float animation_time = 0.0;
uniform vec2 atlas_grid = vec2(6.0, 4.0);
uniform float damage_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 transfer_light : source_color = vec4(0.0);
varying vec4 sprite_tint;

void vertex() {
	sprite_tint = COLOR;
}

float crystal_at(vec2 uv, vec2 frame_min, vec2 frame_max) {
	vec4 mask_value = texture(crystal_mask, clamp(uv, frame_min, frame_max));
	return mask_value.r * mask_value.a;
}

void fragment() {
	vec4 base = texture(TEXTURE, UV);
	vec2 pixel = TEXTURE_PIXEL_SIZE;
	vec2 frame_size = 1.0 / atlas_grid;
	vec2 frame_min = floor(UV / frame_size) * frame_size + pixel * 0.5;
	vec2 frame_max = frame_min + frame_size - pixel;
	float core = crystal_at(UV, frame_min, frame_max);
	float nearby = 0.0;
	// 两原生像素以内的局部柔光，无需全屏泛光或额外灯光。
	for (int i = 0; i < 8; i++) {
		float angle = float(i) * 0.785398163;
		vec2 direction = vec2(cos(angle), sin(angle));
		nearby += crystal_at(UV + direction * pixel * 1.3, frame_min, frame_max) * 0.075;
		nearby += crystal_at(UV + direction * pixel * 2.5, frame_min, frame_max) * 0.05;
	}
	float pulse = 0.75 + 0.25 * sin(animation_time * 3.141592654);
	float faulty = 0.35 + 0.28 * sin(animation_time * 6.283185307)
		+ 0.12 * sin(animation_time * 15.70796327);
	pulse = mix(pulse, clamp(faulty, 0.12, 0.75), damage_amount);
	float energy = glow_strength * pulse;
	// 保留原晶体切面的明暗，叠加内发光，避免变成整块纯色。
	vec3 crystal_color = base.rgb * (1.0 + core * energy * 0.28)
		+ glow_color.rgb * core * energy * 0.20;
	float halo = max(nearby - core, 0.0) * energy * 0.38;
	// 金属和木材不受外扩柔光提亮，罐内透明区域可透出柔光。
	float added_alpha = halo * (1.0 - base.a);
	float alpha = base.a + added_alpha;
	vec3 rgb = (crystal_color * base.a + glow_color.rgb * added_alpha) / max(alpha, 0.0001);
	vec4 surface_color = outline_silhouette(EDGE_COVERAGE(frame_min,frame_max), base.a, vec4(rgb, alpha));
	surface_color.rgb = mix(surface_color.rgb, transfer_light.rgb, transfer_light.a);
	COLOR = surface_color * sprite_tint;
}
