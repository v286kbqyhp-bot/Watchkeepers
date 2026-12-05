// Extended river distance and baked visibility from the actual perimeter models.
// Native field is centred at Board.CENTER; the photographed props use the review pitch.
vec2 review_river_uv(vec2 pixel) {
	return (pixel - vec2(320.0, 206.0)) / vec2(1024.0, 640.0) + 0.5;
}
float review_exterior(vec2 cell) {
	vec2 edge = abs(cell - 3.5) - 4.0;
	return smoothstep(-0.02, 0.45, max(edge.x, edge.y));
}
vec3 review_bank(vec3 land, vec3 dirt, vec3 grass, vec2 cell, vec2 pixel, float patch_a, float patch_b) {
	float exterior = review_exterior(cell);
	float distance_to_water = texture(water_field, review_river_uv(pixel)).b;
	float silt = 1.0 - smoothstep(0.04, 0.77, distance_to_water + (patch_b - 0.5) * 0.19);
	vec3 shore = mix(dirt * vec3(0.88, 0.84, 0.76), grass, smoothstep(.20, .75, distance_to_water));
	// Vary the soil beneath the outer groves with the same dirt and erosion texture as the board.
	vec3 clearing = mix(land, dirt, smoothstep(.46, .69, patch_a) * .32);
	return mix(land, mix(clearing, shore, silt), exterior);
}
vec3 review_ground_light(vec3 pigment, vec2 pixel) {
	float sun = texture(water_field, review_river_uv(pixel)).a;
	return pigment * mix(vec3(.56, .64, .79), vec3(1.14, 1.07, .92), sun);
}
