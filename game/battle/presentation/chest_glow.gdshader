shader_type canvas_item;
render_mode unshaded;

// 同采集器的做法，遮罩与原动画逐帧配准，箱盖和前壁已遮掉不可见的内腔。
uniform sampler2D interior : filter_nearest, repeat_disable;
uniform float strength : hint_range(0.0, 1.0) = 0.0;
uniform vec4 gold : source_color = vec4(0.941, 0.710, 0.255, 1.0);
uniform vec4 highlight : source_color = vec4(1.000, 0.957, 0.733, 1.0);
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec2 pixel = TEXTURE_PIXEL_SIZE;
	vec2 uv = (floor(UV / pixel) + 0.5) * pixel;
	vec4 base = texture(TEXTURE, uv);
	float core = texture(interior, uv).r;
	float rim = max(max(texture(interior, uv + vec2(pixel.x, 0.)).r, texture(interior, uv - vec2(pixel.x, 0.)).r),
		max(texture(interior, uv + vec2(0., pixel.y)).r, texture(interior, uv - vec2(0., pixel.y)).r));
	vec3 light = mix(gold.rgb, highlight.rgb, smoothstep(0.54, 0.91, core));
	float amount = strength * (core * 0.92 + max(rim - core, 0.0) * 0.24);
	COLOR = vec4(mix(base.rgb, light, amount), base.a) * tint;
}
