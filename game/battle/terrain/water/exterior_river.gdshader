shader_type canvas_item;
render_mode unshaded;

uniform sampler2D dirt_tex : source_color, filter_nearest, repeat_enable;
uniform sampler2D grass_tex : source_color, filter_nearest, repeat_enable;
#include "res://battle/terrain/water/water_surface.gdshaderinc"

varying vec2 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 0., 1.)).xy;
}

void fragment() {
	vec2 pixel = floor(world_pos) + .5;
	vec2 cell = board_cell(pixel) + .5;
	if (all(greaterThanEqual(cell, vec2(0.))) && all(lessThan(cell, vec2(BOARD_SIDE)))) {
		discard;
	}
	vec3 field = texture(water_field, UV).rgb;
	if (field.r < .5 && field.b >= .99) {
		discard;
	}
	// The stock water function addresses its field through board_field_uv().
	// Give it the matching sample in this larger field. Sample the bed in actual world space.
	vec2 field_pixel = board_world(vec2((BOARD_SIDE - 1.) * .5))
			+ (UV - .5) * (2. * BOARD_HALF_TILE * BOARD_SIDE);
	vec2 ground_uv = cell / 4.;
	vec3 dirt = texture(dirt_tex, ground_uv).rgb;
	vec3 bed = mix(dirt, texture(grass_tex, ground_uv).rgb, smoothstep(0., .45, field.g) * .65);
	vec3 water = shade_water(bed, field_pixel, ground_uv);
	if (field.r < .5) {
		COLOR = vec4(water * vec3(.88, .84, .76), (1. - smoothstep(.08, .98, field.b)) * .90);
	} else {
		// B runs across the stream. Highlights follow the bends downstream.
		float along = (dot(pixel, vec2(.8, .6)) - clock * 8.) / 9.;
		float streak = water_noise(vec2(field.b * 13. + .3 * water_noise(vec2(along * .6, field.b)), along * .47));
		float crest = smoothstep(.63, .84, streak) * smoothstep(.08, .52, field.g);
		water = mix(water, vec3(.56, .72, .73), crest * .23);
		COLOR = vec4(water, 1.);
	}
}
