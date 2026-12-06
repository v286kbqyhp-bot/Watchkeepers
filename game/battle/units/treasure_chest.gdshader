shader_type canvas_item;
render_mode unshaded;
#include "res://battle/presentation/silhouette_outline.gdshaderinc"

uniform vec4 transfer_light : source_color = vec4(0.0);
varying vec4 sprite_tint;

void vertex() {
	sprite_tint = COLOR;
}

void fragment() {
	vec4 base = texture(TEXTURE, UV);
	vec4 surface = outline_silhouette(EDGE_COVERAGE(vec2(0.0), vec2(1.0)), base.a, base);
	surface.rgb = mix(surface.rgb, transfer_light.rgb, transfer_light.a);
	COLOR = surface * sprite_tint;
}
