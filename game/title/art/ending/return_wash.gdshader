shader_type canvas_item;
render_mode unshaded;

// Reuse the cover's wash silhouette; soften its alpha without blurring the text.
void fragment() {
	float alpha = 0.0;
	float total = 0.0;
	for (int y = -4; y <= 4; y++) {
		for (int x = -4; x <= 4; x++) {
			vec2 tap = vec2(float(x), float(y));
			float weight = exp(-dot(tap, tap) / 8.0);
			alpha += texture(TEXTURE, UV + tap * TEXTURE_PIXEL_SIZE * 2.0).a * weight;
			total += weight;
		}
	}
	COLOR = vec4(vec3(1.0, 0.98, 0.94), min(alpha / total * 2.0, 0.94));
}
