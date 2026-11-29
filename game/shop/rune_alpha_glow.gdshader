shader_type canvas_item;
render_mode unshaded;

// 透明背景 3D 符文像素视口专用外发光着色器：保留透明通道并叠加暖烛光色调，避免遮挡盒内红绒。
uniform float glow_strength : hint_range(0.0, 2.0) = 0.55;
uniform float glow_radius : hint_range(1.0, 12.0) = 1.6;
uniform vec3 warm_tint = vec3(1.02, 0.96, 0.89);

void fragment() {
	vec4 base = texture(TEXTURE, UV);
	vec3 bloom = vec3(0.0);
	float bloom_a = 0.0;
	float total = 0.0;
	for (int y = -2; y <= 2; y++) {
		for (int x = -2; x <= 2; x++) {
			vec2 offset = vec2(float(x), float(y));
			float weight = exp(-dot(offset, offset) / 3.0);
			vec4 s = texture(TEXTURE, UV + offset * TEXTURE_PIXEL_SIZE * glow_radius);
			vec3 hi = max(s.rgb - vec3(0.58), vec3(0.0)) * s.a;
			bloom += hi * weight;
			bloom_a += max(max(hi.r, hi.g), hi.b) * weight;
			total += weight;
		}
	}
	vec3 halo = (bloom / total) * glow_strength;
	float halo_a = clamp((bloom_a / total) * glow_strength * 1.25, 0.0, 0.72);
	float out_a = clamp(base.a + halo_a * (1.0 - base.a), 0.0, 1.0);
	vec3 base_graded = base.rgb * warm_tint;
	vec3 out_rgb = base_graded * base.a + halo;
	if (out_a > 0.001) {
		out_rgb /= out_a;
	}
	COLOR = vec4(out_rgb, out_a);
}
