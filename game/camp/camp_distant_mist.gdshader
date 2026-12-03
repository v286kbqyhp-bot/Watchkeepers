shader_type canvas_item;
render_mode unshaded;

// 该雾带绘制在前后两排远树之间，用营地原画像素定位，边缘渐隐。
uniform sampler2D cloud_noise : repeat_enable, filter_linear;
uniform vec4 mist_tint : source_color = vec4(0.78, 0.81, 0.75, 1.0);
uniform float density = 0.28;
uniform float wind_seconds = 0.0;
varying vec2 local_px;

void vertex() {
	local_px = VERTEX;
}

void fragment() {
	vec2 p = floor(local_px);
	float t = wind_seconds;
	float bank = texture(cloud_noise, vec2((p.x - t * 1.8) / 1480.0, p.y / 435.0)).r;
	float wisp = texture(cloud_noise, vec2((p.x - t * 2.8) / 880.0 + 0.32, p.y / 280.0 + 0.18)).r;
	float height = UV.y + (bank - 0.5) * 0.33;
	float band = smoothstep(0.06, 0.49, height) * (1.0 - smoothstep(0.63, 0.94, height));
	float vapor = smoothstep(0.16, 0.84, bank * 0.64 + wisp * 0.36);
	COLOR = vec4(mist_tint.rgb, density * band * (0.24 + 0.76 * vapor));
}
