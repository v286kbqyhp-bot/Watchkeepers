shader_type canvas_item;
render_mode unshaded;
uniform float scene_time = 0.0;
uniform float phase = 0.0;

void fragment() {
	vec2 p = floor(UV * vec2(5.0, 8.0));
	float height = 6.0 + step(0.2, sin(scene_time * 6.0 + phase));
	float y = 7.0 - p.y;
	float bend = floor(sin(scene_time * 4.3 + phase) * 0.7 + 0.5) * y / 6.0;
	float x = abs(p.x - 2.0 - bend);
	float width = 1.5 - y * 0.19;
	if (y < 0.0 || y > height || x > width) discard;
	vec3 color = vec3(1.0, 0.42, 0.10);
	if (x < width - 0.45) color = vec3(1.0, 0.70, 0.22);
	if (y < 2.0 && x < 0.7) color = vec3(1.0, 0.94, 0.64);
	COLOR = vec4(color, 1.0);
}
