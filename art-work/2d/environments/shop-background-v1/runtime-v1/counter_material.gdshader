shader_type canvas_item;
render_mode unshaded;

// 原件只存底色与法线。此处在原始像素分辨率计算色阶、接触暗线和受光边。
uniform sampler2D surface_normal : filter_nearest, repeat_disable;
uniform sampler2D scene_normal : filter_nearest, repeat_disable;
uniform sampler2D scene_parts : filter_nearest, repeat_disable;
uniform vec2 scene_size = vec2(560.0, 224.0);
uniform vec2 source_size = vec2(560.0, 224.0);
uniform vec2 source_offset = vec2(0.0);
uniform int role = 1; // 1 木框；2 台面；3 背板；4 层板；5 盒木框；6 绒面；7 五金。
uniform vec3 light_direction = vec3(-0.25, 0.83, 0.50); // +Y 向上，+Z 朝观察者。
uniform bool contact_enabled = true;
uniform int debug_mode = 0; // 1 原底色，2 四档光照，3 法线。

vec3 decode_normal(vec3 pixel) {
	return normalize(pixel * 2.0 - 1.0);
}

vec4 part_at(vec2 pixel) {
	if (any(lessThan(pixel, vec2(0.0))) || any(greaterThanEqual(pixel, scene_size))) {
		return vec4(0.0);
	}
	return texture(scene_parts, (pixel + 0.5) / scene_size);
}

vec3 shade_tint(float band, bool velvet) {
	if (velvet) {
		if (band < 0.5) return vec3(0.43, 0.34, 0.57);
		if (band < 1.5) return vec3(0.68, 0.56, 0.76);
		if (band < 2.5) return vec3(1.00, 0.90, 0.96);
		return vec3(1.18, 1.03, 1.04);
	}
	if (band < 0.5) return vec3(0.38, 0.30, 0.50);
	if (band < 1.5) return vec3(0.65, 0.57, 0.70);
	if (band < 2.5) return vec3(0.96, 0.86, 0.82);
	return vec3(1.20, 1.11, 0.94);
}

void fragment() {
	vec4 pigment = texture(TEXTURE, UV);
	if (pigment.a < 0.5) discard;
	vec3 n = decode_normal(texture(surface_normal, UV).rgb);
	vec3 key = normalize(light_direction);
	vec2 pixel = floor(UV * source_size) + source_offset;
	bool velvet = role == 6;
	float ndotl = max(0.0, dot(n, key));
	float illumination = 0.10 + ndotl * 0.90;
	// 新增五金保留可读的黄铜底色，弧面明暗仍取自独立法线。
	if (role == 7) illumination = 0.35 + ndotl * 0.90;
	if (role == 3) illumination *= 0.55;
	if (role == 4 && n.y > 0.6) illumination *= 0.78;
	// 粗糙绒面只在少量卷边处进入最亮一档，不出现塑料镜面。
	if (velvet) illumination = 0.12 + ndotl * 0.59;
	float band = step(0.23, illumination) + step(0.50, illumination) + step(0.78, illumination);
	float contact = 0.0;
	float edge = 0.0;
	vec2 screen_normal = vec2(n.x, -n.y);
	vec2 screen_key = normalize(vec2(key.x, -key.y));
	vec2 directions[4] = vec2[](vec2(-1.0, 0.0), vec2(1.0, 0.0), vec2(0.0, -1.0), vec2(0.0, 1.0));
	for (int i = 0; i < 4; i++) {
		vec2 d = directions[i];
		vec4 neighbor = part_at(pixel + d);
		int other_role = int(round(neighbor.g * 255.0));
		if (neighbor.a > 0.5) {
			vec3 other_n = decode_normal(texture(scene_normal, (pixel + d + 0.5) / scene_size).rgb);
			float turn = dot(vec2(other_n.x, -other_n.y) - screen_normal, d);
			if (turn < -0.42) contact = max(contact, 1.0);
			if (role == 3 && other_role != 3) contact = max(contact, 1.0);
			if (velvet && other_role == 5) contact = max(contact, 1.0);
			if (role != 3 && turn > (velvet ? 0.12 : 0.42) && dot(d, screen_key) > 0.25 && ndotl > 0.48) {
				edge = 1.0;
			}
		} else if (role == 2 && d.y < -0.5 && ndotl > 0.65) {
			edge = 1.0;
		}
	}
	// 木边的受光断续，避免整圈描金；绒面的光照不额外加入随机亮点。
	float broken_edge = step(0.25, fract(sin(floor(pixel.x / 4.0) * 13.17 + floor(pixel.y / 3.0) * 7.31) * 174.23));
	if (!velvet) edge *= broken_edge;
	if (contact_enabled) {
		band = clamp(band - contact + edge * (1.0 - contact), 0.0, 3.0);
	}
	vec3 result = pigment.rgb * shade_tint(band, velvet);
	if (debug_mode == 1) result = pigment.rgb;
	if (debug_mode == 2) result = vec3((band + 1.0) / 4.0);
	if (debug_mode == 3) result = n * 0.5 + 0.5;
	COLOR = vec4(result, pigment.a);
}
