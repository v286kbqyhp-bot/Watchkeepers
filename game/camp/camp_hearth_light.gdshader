shader_type canvas_item;
render_mode blend_add, unshaded;
// 经典 16-bit Bayer 4x4 像素有序抖动 + 平方反比柔和衰减篝火地面暖光 Shader：
// 彻底取代生硬的多边形椭圆黄圈，让暖橘火光以像素颗粒渐变自然渗入泥土与草叶！

uniform vec2 pixel_res = vec2(150.0, 56.0);
uniform vec3 inner_col = vec3(1.0, 0.62, 0.20);
uniform vec3 outer_col = vec3(0.88, 0.36, 0.08);
uniform float intensity = 0.26;

float bayer4x4(vec2 p) {
	ivec2 ip = ivec2(mod(p, 4.0));
	int idx = ip.y * 4 + ip.x;
	float m[16] = float[16](
		0.0,  8.0,  2.0, 10.0,
		12.0, 4.0, 14.0,  6.0,
		3.0, 11.0,  1.0,  9.0,
		15.0, 7.0, 13.0,  5.0
	);
	return (m[idx] + 0.5) / 16.0;
}

void fragment() {
	vec2 px = floor(UV * pixel_res);
	vec2 q_uv = (px + 0.5) / pixel_res;
	vec2 d = (q_uv - vec2(0.5, 0.52)) * 2.0;
	float r2 = dot(d, d);
	if (r2 >= 1.0) {
		discard;
	}

	float flicker = 0.90 + 0.10 * sin(TIME * 6.4) + 0.05 * cos(TIME * 11.7);
	// 平滑平方反比点光源衰减，在边缘完全归零无硬界线
	float falloff = pow(1.0 - r2, 2.2) / (1.0 + r2 * 2.6);
	float dither = (bayer4x4(px) - 0.5) * 0.14;
	float lit = clamp(floor((falloff * flicker + dither) * 6.0) / 6.0, 0.0, 1.0);

	vec3 col = mix(outer_col, inner_col, clamp(falloff * 1.5, 0.0, 1.0));
	COLOR = vec4(col * lit * intensity, 1.0);
}
