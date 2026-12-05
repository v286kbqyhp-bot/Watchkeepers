shader_type canvas_item;
render_mode unshaded;

// Match the paper around the print while preserving fine ink at the edges.
void fragment() {
	vec4 original = texture(TEXTURE, UV);
	vec2 margin = min(UV, 1.0 - UV) / TEXTURE_PIXEL_SIZE;
	float edge = 1.0 - smoothstep(0.0, 14.0, min(margin.x, margin.y));
	float paper = 1.0 - smoothstep(0.025, 0.18, distance(original.rgb, vec3(0.99, 0.90, 0.77)));
	COLOR = vec4(original.rgb, original.a * (1.0 - edge * paper));
}
