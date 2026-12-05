shader_type canvas_item;
render_mode unshaded;

// 从原武器的轮廓和法线提取墨线。排线之间透出书页自己的底色与纸纹。
uniform sampler2D normal_tex : filter_nearest, repeat_disable;
uniform vec4 outline_ink : source_color = vec4(0.08, 0.11, 0.08, 1.0);
uniform vec4 hatch_ink : source_color = vec4(0.25, 0.23, 0.15, 1.0);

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

	vec2 ipx = floor(UV / px);
	float shade = clamp(dot(n_center, normalize(vec3(-0.45, 0.55, 0.70))), 0.0, 1.0);
	float hatch = 1.0 - step(1.0, mod(ipx.x + ipx.y, 5.0));
	float crosshatch = (1.0 - step(1.0, mod(ipx.x - ipx.y, 7.0))) * (1.0 - smoothstep(0.15, 0.45, shade));
	float ruled = max(hatch * mix(0.48, 0.20, shade), crosshatch * 0.4);
	float structure = max(edge * 0.96, crease * 0.78);
	COLOR = vec4(mix(hatch_ink.rgb, outline_ink.rgb, structure), pig.a * max(0.055, max(structure, ruled)));
}
