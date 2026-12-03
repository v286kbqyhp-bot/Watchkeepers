shader_type canvas_item;
render_mode unshaded, blend_add;

// 原森林的天空底色。亮区在天穹内移动，前方的远树、地面与人物自然遮挡。
uniform vec4 sky_frame = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec2 sun_position = vec2(520.0, 50.0);
varying vec2 sky_pixel;
varying vec4 daylight;

void vertex() {
	sky_pixel = ((MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy - sky_frame.xy) * sky_frame.zw;
	daylight = COLOR;
}

void fragment() {
	vec2 distance_to_sun = (sky_pixel - sun_position) / vec2(235.0, 146.0);
	float glow = exp(-dot(distance_to_sun, distance_to_sun));
	vec4 sky = texture(TEXTURE, UV);
	COLOR = vec4(sky.rgb * daylight.rgb, sky.a * daylight.a * (0.01 + 0.54 * glow));
}
