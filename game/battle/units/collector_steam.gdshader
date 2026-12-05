shader_type canvas_item;
render_mode unshaded;

uniform float effect_time = 0.0;
uniform float opacity : hint_range(0.0, 1.0) = 0.0;
// 从同一 Blender 镜头投影得到，单位为相对脚底的原生像素。
uniform vec2 pipe_leak = vec2(8.65, -35.27);
uniform vec2 glass_leak = vec2(-6.43, -3.18);
varying vec2 local_pixel;
varying float sprite_alpha;

void vertex() {
	local_pixel = VERTEX;
	sprite_alpha = COLOR.a;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), f.x),
		mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0)), f.x), f.y);
}

float plume(vec2 p, vec2 origin, float side, float seed) {
	float density = 0.0;
	for (int i = 0; i < 6; i++) {
		float phase = fract(effect_time * 0.5 + float(i) / 6.0 + seed);
		float age = phase * 2.0;
		float travel = 7.0 * (1.0 - exp(-age * 1.8)) + age * 2.0;
		vec2 center = origin + vec2(side * travel, -age * 5.0 - age * age * 2.2);
		center.x += sin(age * 4.0 + float(i) * 2.1) * age * 0.7;
		vec2 q = p - center;
		q += vec2(noise(p * 0.3 + vec2(seed, -effect_time)) - 0.5,
			noise(p.yx * 0.35 + vec2(effect_time, seed)) - 0.5) * 1.8;
		float radius = 1.4 + age * 2.7;
		q /= vec2(radius, radius * 0.65);
		float body = pow(max(0.0, 1.0 - dot(q,q)), 1.2);
		float life = smoothstep(0.0, 0.10, age) * (1.0 - smoothstep(0.65, 2.0, age));
		density += body * life * 0.52;
	}
	return density;
}

void fragment() {
	vec2 p = floor(local_pixel) + 0.5;
	float density = plume(p, pipe_leak, 1.0, 0.0) + plume(p, glass_leak, -1.0, 0.37);
	float alpha = min(density, 0.64) * opacity;
	alpha = floor(alpha * 32.0) / 32.0;
	vec3 color = mix(vec3(0.77, 0.82, 0.80), vec3(0.97, 0.99, 0.96), clamp(density * 2.0, 0.0, 1.0));
	COLOR = vec4(color, alpha * sprite_alpha);
}
