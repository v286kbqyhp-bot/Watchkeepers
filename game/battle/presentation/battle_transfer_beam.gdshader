shader_type canvas_item;
render_mode unshaded, blend_mix;

uniform float progress = 0.0;
uniform float sky_height = 180.0;
uniform float width = 19.0;
varying vec2 beam_position;

void vertex() {
	beam_position = VERTEX;
}

float falloff(float distance) {
	return exp(-distance * distance);
}

void fragment() {
	// 光束沿屏幕竖直落到脚底。正反播放共用 progress，连余辉也随同倒放。
	vec2 pixel = floor(beam_position) + 0.5;
	float front = mix(-sky_height, 0.0, smoothstep(0.0, 0.24, progress));
	float delivery = smoothstep(0.0, 0.06, progress) * (1.0 - smoothstep(0.63, 0.94, progress));
	float length_mask = (1.0 - smoothstep(front - 2.0, front + 3.0, pixel.y))
		* (1.0 - smoothstep(-1.0, 2.0, pixel.y));
	// 细束抵达地面才张开。地面附近最宽，让轮廓在光柱背面长大。
	float opening = smoothstep(0.24, 0.66, progress);
	float closing = 1.0 - 0.78 * smoothstep(0.68, 0.94, progress);
	float taper = mix(0.44, 1.00, clamp(1.0 + pixel.y / sky_height, 0.0, 1.0));
	float column_width = mix(3.3, width, opening) * closing * taper;
	float halo = falloff(pixel.x / column_width);
	float core = falloff(pixel.x / max(0.85, column_width * 0.28));
	float veil = falloff(pixel.x / (column_width * 0.62));
	float strand = falloff((abs(pixel.x) - column_width * 0.63) / 0.9);
	strand *= opening * (0.35 + 0.65 * smoothstep(0.0, 0.8, sin(pixel.y * 0.07 + progress * 14.0)));
	float blue = (0.24 * halo + 0.13 * strand) * length_mask * delivery;
	float white = (0.59 * core + 0.37 * opening * veil) * length_mask * delivery;
	float tip = falloff(pixel.x / max(1.15, column_width * 0.55)) * falloff((pixel.y - front) / 5.0);
	white += 0.45 * tip * delivery * (1.0 - smoothstep(0.19, 0.29, progress));

	// 落点一圈短暂的铺地光和更窄的白芯，均限于实际占格附近。
	float spread = smoothstep(0.20, 0.57, progress);
	float contact = smoothstep(0.20, 0.27, progress) * (1.0 - smoothstep(0.36, 0.80, progress));
	vec2 ground = pixel / (vec2(0.92, 0.36) * width * mix(0.42, 1.0, spread));
	float radius = length(ground);
	blue += contact * (0.51 * falloff(radius * 1.75) + 0.22 * falloff((radius - 0.75) / 0.11));
	white += 0.67 * falloff(radius * 4.0) * contact * (1.0 - smoothstep(0.29, 0.40, progress));

	float energy = blue + white;
	vec3 tint = mix(vec3(0.33, 0.88, 1.0), vec3(0.96, 1.0, 1.0), white / max(energy, 0.0001));
	COLOR = vec4(tint, clamp(energy, 0.0, 1.0));
}
