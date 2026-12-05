shader_type canvas_item;
render_mode unshaded;
#include "res://battle/presentation/silhouette_outline.gdshaderinc"
#include "res://battle/terrain/cracks/crack_pattern.gdshaderinc"

// 从当前战场草地/泥土地表取色。保留精灵透明度和纹理的明暗细节。
uniform vec4 stone_shadow : source_color = vec4(0.18, 0.22, 0.19, 1.0);
uniform vec4 stone_light : source_color = vec4(0.66, 0.63, 0.52, 1.0);
uniform vec4 moss_shadow : source_color = vec4(0.30, 0.39, 0.23, 1.0);
uniform vec4 moss_light : source_color = vec4(0.447, 0.588, 0.329, 1.0);
uniform float palette_strength : hint_range(0.0, 1.0) = 1.0;
uniform bool cracked = false;
uniform float crack_seed = 1.0;

void fragment() {
	vec4 original = texture(TEXTURE, UV);
	float lightness = dot(original.rgb, vec3(0.299, 0.587, 0.114));
	float green_excess = min(original.g - original.r, original.g - original.b);
	float moss = smoothstep(0.025, 0.15, green_excess);
	float stone_value = pow(clamp((lightness - 0.055) / 0.32, 0.0, 1.0), 0.75);
	vec3 stone = mix(stone_shadow.rgb, stone_light.rgb, stone_value);
	float moss_value = clamp((lightness - 0.12) / 0.65, 0.0, 1.0);
	vec3 vegetation = mix(moss_shadow.rgb, moss_light.rgb, moss_value);
	vec3 recolored = mix(stone, vegetation, moss);
	vec4 surface = vec4(mix(original.rgb, recolored, palette_strength), original.a);
	if (cracked && original.a > 0.5) {
		// 从 64×64 图集的岩顶向可见石面取一段分叉；苔面降低裂口对比。
		vec2 pixel = floor(UV / TEXTURE_PIXEL_SIZE) + 0.5;
		vec2 face = (pixel - vec2(26.0, 14.0)) / vec2(51.0, 86.0);
		float seam = crack_mask(vec2(-face.y, face.x), 1.0, crack_seed, 0.62);
		surface.rgb *= 1.0 - seam * mix(0.70, 0.48, moss);
	}
	vec2 inset = TEXTURE_PIXEL_SIZE * 0.5;
	COLOR = outline_silhouette(EDGE_COVERAGE(inset,vec2(1.0) - inset), original.a, surface);
}
