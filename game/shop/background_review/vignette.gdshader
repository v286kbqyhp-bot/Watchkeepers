shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;
// 是否开启后处理氛围定调（诊断模式自动关闭）。
uniform bool enabled = true;
// 四周暗角聚光强度（0~0.5），轻度收边不压死左右货格凹槽。
uniform float vignette_strength : hint_range(0.0, 0.5) = 0.14;
// 对比度微提（去除画面发灰发平感）。
uniform float contrast : hint_range(0.8, 1.4) = 1.06;
// 饱和度微提（让酒红绒、药水玻璃与暖橡木更浓郁）。
uniform float saturation : hint_range(0.7, 1.4) = 1.05;
// 暗部冷紫蓝偏移（提升暖灯冷影层次）。
uniform vec3 shadow_tint = vec3(0.94, 0.92, 1.05);
// 亮部暖金微调。
uniform vec3 highlight_tint = vec3(1.03, 1.00, 0.95);

void fragment() {
	vec4 src = texture(screen_texture, SCREEN_UV);
	if (!enabled) {
		COLOR = src;
	} else {
		vec3 c = src.rgb;
		// 轻微对比度与饱和度收敛
		c = clamp((c - 0.5) * contrast + 0.5, 0.0, 1.0);
		float luma = dot(c, vec3(0.299, 0.587, 0.114));
		c = mix(vec3(luma), c, saturation);
		// 冷暗部 / 暖亮部分离调色
		c *= mix(shadow_tint, highlight_tint, smoothstep(0.12, 0.72, luma));
		// 焦点向前景柜台与吊灯区域聚拢的柔和暗角
		vec2 d = (SCREEN_UV - vec2(0.43, 0.58)) * vec2(1.12, 1.18);
		float vig = 1.0 - clamp(dot(d, d) * vignette_strength * 1.45, 0.0, vignette_strength);
		c *= vig;
		COLOR = vec4(clamp(c, 0.0, 1.0), src.a);
	}
}
