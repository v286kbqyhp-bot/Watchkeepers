shader_type canvas_item;

uniform sampler2D page_ink : source_color, filter_nearest, repeat_disable;
uniform vec2 poster_dome;
uniform vec2 comic_dome;
uniform float page_to_poster = 0.154;
uniform vec2 crop_min;
uniform vec2 crop_max;
uniform float seconds = 0.0;
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

vec3 cover_palette(vec3 color) {
	float value = dot(color, vec3(0.27, 0.60, 0.13));
	vec3 ink = mix(vec3(0.376, 0.216, 0.098), vec3(0.718, 0.396, 0.118), smoothstep(0.04, 0.34, value));
	ink = mix(ink, vec3(0.976, 0.706, 0.306), smoothstep(0.30, 0.69, value));
	return mix(ink, vec3(0.988, 0.882, 0.694), smoothstep(0.64, 0.95, value));
}

void fragment() {
	vec4 poster = texture(TEXTURE, UV);
	if (seconds > 0.0) {
		vec2 print_pixel = UV / TEXTURE_PIXEL_SIZE;
		vec2 page_pixel = (print_pixel - poster_dome) / page_to_poster + comic_dome;
		vec2 coarse_pixel = (floor(print_pixel) + 0.5 - poster_dome) / page_to_poster + comic_dome;
		vec2 page_size = vec2(textureSize(page_ink, 0));
		vec4 page = mix(texture(page_ink, coarse_pixel / page_size), texture(page_ink, page_pixel / page_size), smoothstep(0.80, 1.21, seconds));
		vec3 ochre = cover_palette(page.rgb);
		// The cover prints its sky in light gold, even where the original comic has dark blue.
		float sky = smoothstep(0.055, 0.17, page.b - page.r) * smoothstep(0.16, 0.36, page.g);
		sky *= 1.0 - smoothstep(84.0, 108.0, print_pixel.y);
		ochre = mix(ochre, vec3(0.976, 0.706, 0.306), sky);
		page.rgb = mix(ochre, page.rgb, smoothstep(0.82, 1.35, seconds));

		poster.a *= mix(1.0, smoothstep(64.0, 84.0, print_pixel.y), smoothstep(0.04, 0.55, seconds));
		poster.a *= 1.0 - (1.0 - page.a) * smoothstep(1.04, 1.30, seconds);

		float distance_from_dome = length((page_pixel - comic_dome) / vec2(200.0, 350.0));
		float front = mix(-0.14, 1.66, smoothstep(0.42, 1.22, seconds));
		float replace_ink = (1.0 - smoothstep(front - 0.12, front + 0.12, distance_from_dome)) * page.a;
		vec2 page_edge = min(page_pixel - vec2(9.0, 9.0), vec2(335.0, 506.0) - page_pixel);
		vec2 edge_ink = smoothstep(vec2(0.0), vec2(52.0), page_edge);
		replace_ink *= mix(edge_ink.x * edge_ink.y, 1.0, smoothstep(1.08, 1.28, seconds));
		vec4 mixed = mix(vec4(poster.rgb * poster.a, poster.a), vec4(page.rgb, 1.0), replace_ink);
		// A single moving crop narrows the old panorama and enlarges the page together.
		vec2 edge = min(print_pixel - crop_min, crop_max - print_pixel);
		float feather = mix(2.6, 0.005, smoothstep(0.65, 1.30, seconds));
		vec2 aperture = smoothstep(vec2(-feather), vec2(feather), edge);
		poster = vec4(mixed.rgb / max(mixed.a, 0.0001), mixed.a * aperture.x * aperture.y);
	}
	COLOR = poster * tint;
}
