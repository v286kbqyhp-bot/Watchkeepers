shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

uniform sampler2D pigment_texture : filter_nearest;
uniform sampler2D detail_normal : hint_normal, filter_linear;
uniform bool has_pigment = true;
uniform bool has_normal = true;
uniform bool use_vertex_pigment = false;
uniform vec3 pigment_factor = vec3(1.0);
uniform float material_luma = 0.5;
uniform int export_pass = 0;
uniform bool repeat_horizontal = false;
varying vec3 local_position;
void vertex() { local_position = VERTEX; }
uniform float closest_depth = 0.0;
uniform float farthest_depth = 1.0;

vec3 linear_to_display(vec3 value) {
	return mix(value * 12.92, 1.055 * pow(max(value, vec3(0.0)), vec3(1.0 / 2.4)) - 0.055, step(vec3(0.0031308), value));
}

void fragment() {
	vec2 source_uv = vec2(repeat_horizontal ? fract(UV.x) : UV.x, UV.y);
	vec3 sampled = has_pigment ? texture(pigment_texture, source_uv).rgb : vec3(1.0);
	float luma = max(dot(sampled, vec3(0.2126, 0.7152, 0.0722)), 0.002);
	// Preserve source hue and a small amount of grain, without its painted light/dark range.
	vec3 pigment = sampled / luma * material_luma * clamp(luma / max(material_luma, 0.002), 0.92, 1.08);
	if (use_vertex_pigment) pigment *= linear_to_display(COLOR.rgb);
	pigment *= pigment_factor;
	vec3 surface = normalize(NORMAL);
	if (has_normal) {
		vec3 detail = texture(detail_normal, source_uv).rgb * 2.0 - 1.0;
		surface = normalize(TANGENT * detail.x + BINORMAL * detail.y + NORMAL * detail.z);
	}
	// The renderer already handles double-sided interpolated normals. Keep the visible hemisphere.
	if (surface.z < 0.0) surface *= -1.0;
	vec3 result = clamp(pigment, vec3(0.0), vec3(1.0));
	if (export_pass == 1) result = surface * 0.5 + 0.5;
	if (export_pass == 2) result = vec3(1.0 - clamp((-VERTEX.z - closest_depth) / max(farthest_depth - closest_depth, 0.001), 0.0, 1.0));
	// Geometric face derivative, independent of smoothed vertex normals and texture normals.
	if (export_pass == 3) result = vec3(step(0.9, abs(normalize(cross(dFdx(local_position), dFdy(local_position))).y)), 0.0, 0.0);
	ALBEDO = OUTPUT_IS_SRGB ? result : pow(result, vec3(2.2));
}
