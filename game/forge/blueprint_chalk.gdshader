shader_type canvas_item;
render_mode unshaded;

// 铁匠蓝图粉笔线稿着色器：读取武器像素固有色与法线贴图，在靛蓝图纸底布上提取 1px 外轮廓与内部法线折线，
// 绘制手绘铁匠工程白/青粉笔线稿与斜向排线，彻底替代廉价的半透明纯色剪影。
uniform sampler2D normal_tex : filter_nearest, repeat_disable;
uniform float reveal_progress : hint_range(0.0, 1.0) = 0.0;
uniform vec3 chalk_bright : source_color = vec3(0.86, 0.95, 1.00);
uniform vec3 chalk_mid : source_color = vec3(0.44, 0.72, 0.90);
uniform vec3 fill_wash : source_color = vec3(0.15, 0.30, 0.46);

vec3 decode_n(vec3 c) {
	return normalize(c * 2.0 - 1.0);
}

void fragment() {
	vec4 pig = texture(TEXTURE, UV);
	if (pig.a < 0.1) {
		discard;
	}
	vec2 px = TEXTURE_PIXEL_SIZE;
	vec3 n_center = decode_n(texture(normal_tex, UV).rgb);

	float edge = 0.0;
	float crease = 0.0;
	vec2 dirs[4] = vec2[](vec2(1.0, 0.0), vec2(-1.0, 0.0), vec2(0.0, 1.0), vec2(0.0, -1.0));
	for (int i = 0; i < 4; i++) {
		vec2 suv = UV + dirs[i] * px;
		bool outside = suv.x < 0.0 || suv.x > 1.0 || suv.y < 0.0 || suv.y > 1.0;
		vec4 npig = outside ? vec4(0.0) : texture(TEXTURE, suv);
		if (npig.a < 0.2) {
			edge = 1.0;
		} else {
			vec3 nn = decode_n(texture(normal_tex, suv).rgb);
			float d = dot(n_center, nn);
			if (d < 0.78) {
				crease = max(crease, clamp((0.78 - d) * 3.2, 0.0, 1.0));
			}
		}
	}

	// 像素坐标斜向工程排线（阴影面加密）
	vec2 ipx = floor(UV / px);
	float shade = clamp(dot(n_center, normalize(vec3(-0.45, 0.55, 0.70))), 0.0, 1.0);
	float hatch = step(0.74, fract((ipx.x + ipx.y) * 0.25)) * (1.0 - smoothstep(0.25, 0.75, shade));

	vec3 col = fill_wash * (0.72 + shade * 0.45);
	col = mix(col, chalk_mid, clamp(hatch * 0.55 + crease * 0.75, 0.0, 1.0));
	col = mix(col, chalk_bright, edge * 0.95);

	COLOR = vec4(col, 0.94);
}
