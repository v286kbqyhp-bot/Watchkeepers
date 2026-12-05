shader_type canvas_item;
render_mode unshaded;

// 两张现有图集都以 48 像素为一格。中心保留原图，边缘沿正圆复用该状态的底色和金属边。
varying vec4 draw_tint;
uniform bool settings_gear = false;

void vertex() {
	draw_tint = COLOR;
}

void fragment() {
	vec2 pixel = UV / TEXTURE_PIXEL_SIZE;
	vec2 tile = floor(pixel / 48.0) * 48.0;
	float radius = length(pixel - tile - vec2(24.0));
	float column = min(23.5 + radius, 47.0);
	vec2 source = tile + vec2(floor(column) + 0.5, 24.5);
	vec4 inner = texture(TEXTURE, source * TEXTURE_PIXEL_SIZE);
	vec4 outer = texture(TEXTURE, min(source + vec2(1.0, 0.0), tile + vec2(47.5, 24.5)) * TEXTURE_PIXEL_SIZE);
	float aa = clamp(0.5 * fwidth(radius), 0.01, 0.5);
	vec4 rim = mix(inner, outer, smoothstep(0.5 - aa, 0.5 + aa, fract(column)));
	// 设置图集的齿轮比底盘中心高两像素，旧方框的下边也在圆内。
	// 只取该图集的齿轮；从齿轮外围起复用中线的底色与圆边。
	vec2 glyph_uv = settings_gear ? UV - vec2(0.5, 2.0) * TEXTURE_PIXEL_SIZE : UV;
	float blend_radius = settings_gear ? 14.0 : 19.5;
	COLOR = draw_tint * mix(texture(TEXTURE, glyph_uv), rim, smoothstep(blend_radius, blend_radius + 1.0, radius));
}
