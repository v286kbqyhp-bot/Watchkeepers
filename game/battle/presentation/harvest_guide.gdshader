shader_type canvas_item;
render_mode unshaded;

// 沿用 support_backdrop.gdshader 的压灰算法，仅为原控件和原浮框留出高亮区域。
uniform sampler2D battlefield : hint_screen_texture, repeat_disable, filter_nearest;
uniform vec4 bar_rect;
uniform vec4 detail_rect;

bool inside(vec2 point, vec4 rect) {
	return all(greaterThanEqual(point, rect.xy)) && all(lessThan(point, rect.zw));
}

void fragment() {
	vec3 scene = texture(battlefield, SCREEN_UV).rgb;
	float gray = dot(scene, vec3(0.299, 0.587, 0.114));
	vec3 shaded = vec3(mix(gray, COLOR.r, COLOR.a));
	COLOR = vec4(inside(SCREEN_UV, bar_rect) || inside(SCREEN_UV, detail_rect) ? scene : shaded, 1.0);
}
