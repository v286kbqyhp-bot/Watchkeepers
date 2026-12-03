shader_type canvas_item;
render_mode unshaded;
varying vec4 sprite_tint;
void vertex() { sprite_tint = COLOR; }
// 前景悬崖与神秘人影专用二维高斯模糊景深 Shader（供作者在 06_ForegroundCliffBlur 图层直接拖入贴图并调节）：
// - blur_radius_px：高斯模糊采样半径（像素，0 为清晰原图，建议近景悬崖 3.5~7.0，人影 1.5~3.5）；
// - silhouette_mix / tint_color：可按需压暗为近景剪影或叠加环境雾色。

uniform float blur_radius_px : hint_range(0.0, 16.0, 0.1) = 4.5;
uniform float silhouette_mix : hint_range(0.0, 1.0, 0.01) = 0.0;
uniform vec3 tint_color = vec3(0.12, 0.20, 0.16);
uniform float opacity : hint_range(0.0, 1.0, 0.01) = 1.0;
// 图集内的单帧原生尺寸。单张坡面使用默认值，采样到纹理边缘。
uniform vec2 frame_size_px = vec2(0.0);

void fragment() {
	vec4 vertex_tint = sprite_tint;
	// 以原生像素格输出光学模糊，避免把像素前景变成连续平滑矢量边。
	vec2 pixel_uv = (floor(UV / TEXTURE_PIXEL_SIZE) + vec2(0.5)) * TEXTURE_PIXEL_SIZE;
	if (blur_radius_px <= 0.05) {
		vec4 raw = texture(TEXTURE, pixel_uv);
		vec3 c = mix(raw.rgb, tint_color, silhouette_mix);
		COLOR = vec4(c, raw.a * opacity) * vertex_tint;
	} else {
		vec2 first_uv = vec2(0.0);
		vec2 last_uv = vec2(1.0);
		if (frame_size_px.x > 0.0 && frame_size_px.y > 0.0) {
			vec2 stride = frame_size_px * TEXTURE_PIXEL_SIZE;
			vec2 origin = floor(pixel_uv / stride) * stride;
			first_uv = origin + 0.5 * TEXTURE_PIXEL_SIZE;
			last_uv = origin + stride - 0.5 * TEXTURE_PIXEL_SIZE;
		}
		// 二维 5×5 真高斯核（25-tap 分离权重），兼顾平滑光学虚化边缘与 gl_compatibility 实时帧率
		float weights[5] = float[](0.06136, 0.24477, 0.38774, 0.24477, 0.06136);
		vec2 step_uv = TEXTURE_PIXEL_SIZE * (blur_radius_px * 0.5);
		vec4 acc = vec4(0.0);
		float w_sum = 0.0;

		for (int iy = -2; iy <= 2; iy++) {
			float wy = weights[iy + 2];
			for (int ix = -2; ix <= 2; ix++) {
				float w = wy * weights[ix + 2];
				vec2 suv = clamp(pixel_uv + vec2(float(ix), float(iy)) * step_uv, first_uv, last_uv);
				vec4 s = texture(TEXTURE, suv);
				acc += vec4(s.rgb * s.a, s.a) * w;
				w_sum += w;
			}
		}

		float a = acc.a / max(w_sum, 0.0001);
		if (a < 0.005) {
			discard;
		}
		vec3 avg_rgb = acc.rgb / max(acc.a, 0.0001);
		vec3 final_rgb = mix(avg_rgb, tint_color, silhouette_mix);
		COLOR = vec4(final_rgb, clamp(a * opacity, 0.0, 1.0)) * vertex_tint;
	}
}
