shader_type canvas_item;
render_mode unshaded;

void fragment() {
	float luminance = dot(COLOR.rgb, vec3(0.299, 0.587, 0.114));
	COLOR.rgb = vec3(luminance * 0.72);
}
