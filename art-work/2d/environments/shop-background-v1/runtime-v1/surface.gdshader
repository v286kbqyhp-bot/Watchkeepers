shader_type canvas_item;
render_mode unshaded;
uniform sampler2D surface_normal : filter_nearest;
uniform sampler2D geometry_depth : filter_nearest;
uniform vec2 source_size = vec2(160.0, 206.0);
uniform vec2 source_position = vec2(0.0);
uniform vec2 candle_position = vec2(320.0, 38.0);
uniform int surface_type = 1;
uniform bool glass = false;
uniform int diagnostic = 0;
uniform float scene_time = 0.0;

vec3 band_tint(float band) {
	if (band < 0.5) return vec3(0.34, 0.28, 0.37);
	if (band < 1.5) return vec3(0.58, 0.46, 0.46);
	if (band < 2.5) return vec3(0.83, 0.71, 0.64);
	return vec3(1.10, 0.99, 0.83);
}

void fragment() {
	vec4 pigment = texture(TEXTURE, UV);
	if (pigment.a < 0.5) discard;
	vec3 n = normalize(texture(surface_normal, UV).rgb * 2.0 - 1.0);
	vec2 pixel = floor(UV * source_size) + source_position;
	vec2 delta = candle_position - pixel;
	vec3 light = normalize(vec3(delta.x * 0.32, -delta.y * 0.75, 100.0));
	float flicker = 0.025 * sin(scene_time * 5.7) + 0.015 * sin(scene_time * 9.1);
	float illumination = 0.39 + max(dot(n, light), 0.0) * 0.56;
	float depth = texture(geometry_depth, UV).r;
	if (surface_type == 1) illumination *= mix(0.57, 0.91, depth);
	if (surface_type == 3) illumination += 0.14;
	float band = step(0.30, illumination) + step(0.52, illumination) + step(0.75, illumination);
	vec3 result = pigment.rgb * band_tint(band);
	// Candle breathing is gentle and continuous; it never jumps between material light bands.
	result *= 1.0 + flicker * 0.20 * exp(-length(delta) / 150.0);
	if (glass) {
		float glint = pow(max(dot(reflect(-light, n), vec3(0.0, 0.0, 1.0)), 0.0), 12.0);
		result += vec3(0.09, 0.075, 0.045) * step(0.78, glint);
	}
	if (diagnostic == 1) result = pigment.rgb;
	if (diagnostic == 2) result = n * 0.5 + 0.5;
	if (diagnostic == 3) result = vec3(depth);
	COLOR = vec4(result, pigment.a);
}
