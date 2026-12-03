shader_type canvas_item;
render_mode unshaded;
// 消除像素篝火原图自带的纯黑人工描边，将其软化为森林暗松木褐，与无黑边角色及森林画风完全统一。

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	if (tex.a < 0.2) {
		discard;
	}
	float luma = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
	vec3 col = tex.rgb;
	float out_a = tex.a;
	if (luma < 0.10) {
		col = vec3(0.16, 0.22, 0.13);
		out_a *= 0.72;
	} else if (tex.g > tex.r * 0.92 && tex.b > tex.r * 0.88) {
		// 石圈冷白灰微染森林暖苔色
		col *= vec3(0.86, 0.92, 0.78);
	}
	COLOR = vec4(col, out_a);
}
