shader_type canvas_item;
render_mode unshaded;

// 两张既有插画。晶体的取样边界与《御前会议》原排版一致。
uniform sampler2D castle : source_color, filter_linear, repeat_disable;
uniform sampler2D crystal_sheet : source_color, filter_nearest, repeat_disable;
uniform vec2 viewport_px = vec2(1280.0, 720.0);
uniform vec2 crystal_center = vec2(0.733, 0.495);
uniform float crystal_height = 0.89;

float luminance(vec3 rgb) {
	return dot(rgb, vec3(0.24, 0.65, 0.11));
}

void fragment() {
	vec2 paper = UV * viewport_px;
	vec2 painting_size = vec2(textureSize(castle, 0));
	float backdrop_scale = max(viewport_px.x / painting_size.x, viewport_px.y / painting_size.y);
	vec2 panorama = (paper - viewport_px * 0.5) / (painting_size * backdrop_scale) + vec2(0.5, 0.59);
	vec3 landscape = texture(castle, clamp(panorama, vec2(0.0), vec2(1.0))).rgb;
	float distance_ink = smoothstep(0.07, 0.94, UV.x);
	vec3 ink = mix(vec3(0.039, 0.087, 0.116), vec3(0.071, 0.143, 0.183), distance_ink);
	vec3 print_light = vec3(0.152, 0.217, 0.263);
	float impression = pow(luminance(landscape), 1.25) * mix(0.25, 0.79, distance_ink);
	vec3 printed = ink + print_light * impression;

	vec2 crop_size = vec2(470.0, 775.0);
	float height = min(viewport_px.y * crystal_height, viewport_px.x * 0.55 * crop_size.y / crop_size.x);
	vec2 jewel_size = vec2(height * crop_size.x / crop_size.y, height);
	vec2 in_jewel = (paper - viewport_px * crystal_center) / jewel_size + 0.5;
	if (all(greaterThanEqual(in_jewel, vec2(0.0))) && all(lessThan(in_jewel, vec2(1.0)))) {
		vec2 sample_px = vec2(110.0, 50.0) + in_jewel * crop_size;
		vec3 facets = texture(crystal_sheet, sample_px / vec2(textureSize(crystal_sheet, 0))).rgb;
		// 原稿用同一青蓝色键从中性衬纸上取出左侧晶体，保留原晶体的锯齿轮廓。
		if (facets.g > facets.r + 0.06 && facets.b > facets.r + 0.04) {
			float scale_inside = 1.08;
			vec2 inside = (in_jewel - vec2(0.55, 0.515)) * vec2(crop_size.x / crop_size.y * painting_size.y / painting_size.x, 1.0) * scale_inside + vec2(0.45, 0.50);
			vec3 city = texture(castle, clamp(inside, vec2(0.0), vec2(1.0))).rgb;
			vec3 behind_glass = city * mix(vec3(0.56, 0.89, 0.98), vec3(1.0, 0.99, 0.94), smoothstep(0.40, 0.87, luminance(city)));
			float transmission = 0.22 + 0.63 * smoothstep(0.22, 0.78, luminance(facets));
			vec3 exposed = mix(facets * 0.87, behind_glass, transmission);
			float reflection = smoothstep(0.38, 0.87, facets.r) * smoothstep(0.70, 0.96, facets.g);
			printed = mix(exposed, facets, reflection * 0.93);
		}
	}
	COLOR = vec4(printed, 1.0);
}
