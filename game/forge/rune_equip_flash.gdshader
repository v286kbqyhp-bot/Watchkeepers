shader_type canvas_item;
render_mode unshaded;

// 装备时让正面晶石的原有切面短暂映金，再透出下方的常态符石。
uniform float strength : hint_range(0.0, 1.0) = 1.0;
uniform vec4 gold : source_color = vec4(1.0, 0.86, 0.56, 1.0);

void fragment() {
	vec4 stone = texture(TEXTURE, UV);
	float light = dot(stone.rgb, vec3(0.30, 0.59, 0.11));
	vec3 lit = mix(stone.rgb, gold.rgb * (0.48 + 0.52 * light), 0.8 * strength);
	COLOR = vec4(lit, stone.a * strength);
}
