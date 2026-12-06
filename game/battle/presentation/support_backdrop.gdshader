shader_type canvas_item;
render_mode unshaded;

uniform sampler2D battlefield : hint_screen_texture, repeat_disable, filter_nearest;

void fragment() {
	vec3 scene = texture(battlefield, SCREEN_UV).rgb;
	float gray = dot(scene, vec3(0.299, 0.587, 0.114));
	COLOR = vec4(vec3(mix(gray, COLOR.r, COLOR.a)), 1.0);
}
