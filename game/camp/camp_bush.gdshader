shader_type canvas_item;

uniform vec3 leaf_dark;
uniform vec3 leaf_boost;

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec4 texel = texture(TEXTURE, UV);
	if (texel.a < 0.01) {
		discard;
	}

	// 原图只有暗叶和叶尖两色。两者相差最大的是绿色通道。
	float leaf_tip = smoothstep(0.17, 0.29, texel.g);
	vec3 albedo = mix(leaf_dark, leaf_boost, leaf_tip);
	vec2 pixel_uv = (floor(UV / TEXTURE_PIXEL_SIZE) + 0.5) * TEXTURE_PIXEL_SIZE;
	vec2 local_uv = (pixel_uv - REGION_RECT.xy) / REGION_RECT.zw;
	// 半圆叶冠的左右侧面朝外，顶端朝上。日光和火盆都使用场内实际的点灯。
	vec2 outward = vec2(local_uv.x * 2.0 - 1.0, (local_uv.y - 1.0) * 0.9);
	NORMAL = normalize(vec3(outward, sqrt(max(0.12, 1.0 - dot(outward, outward)))));
	COLOR = vec4(albedo * tint.rgb, texel.a * tint.a);
}

void light() {
	float facing = max(dot(NORMAL, LIGHT_DIRECTION), 0.0);
	// 漫反射保留叶色，迎光的叶面也反射光源本身的颜色。
	vec3 reflected = COLOR.rgb * facing + vec3(0.38 * facing * facing);
	LIGHT = vec4(reflected * LIGHT_COLOR.rgb * LIGHT_ENERGY, LIGHT_COLOR.a);
}
