// 路线 C 的分叉裂纹。p 原点为受力位置，单位是表面的宽／高。
float crack_hash(float n, float seed) {
	return fract(sin(n * 127.1 + seed * 311.7) * 43758.5453);
}

float crack_segment(vec2 p, vec2 a, vec2 b) {
	vec2 v = b - a;
	return length(p - a - v * clamp(dot(p - a, v) / max(dot(v, v), 0.0001), 0.0, 1.0));
}

float crack_mask(vec2 p, float growth, float seed, float width_scale) {
	if (max(abs(p.x), abs(p.y)) > 0.455 || growth <= 0.0) {
		return 0.0;
	}
	float mask = 0.0;
	for (int arm = 0; arm < 5; arm++) {
		float n = float(arm);
		float angle = n * 1.256637 + crack_hash(n + 3.0, seed) * 0.55;
		vec2 direction = vec2(cos(angle), sin(angle));
		vec2 side = vec2(-direction.y, direction.x);
		float reach = 0.32 + crack_hash(n + 7.0, seed) * 0.17;
		vec2 start = vec2(0.0);
		for (int part = 1; part <= 4; part++) {
			float t = float(part) / 4.0;
			vec2 end = direction * (reach * t) + side * ((crack_hash(n * 9.0 + float(part) + 20.0, seed) - 0.5) * 0.10 * t);
			float visible = clamp((growth - (t - 0.25)) * 4.0, 0.0, 1.0);
			if (visible > 0.0) {
				float width = mix(0.040, 0.025, t) * width_scale;
				mask = max(mask, 1.0 - step(width, crack_segment(p, start, mix(start, end, visible))));
			}
			if (part == 2 && arm % 2 == 0 && growth > 0.64) {
				vec2 branch = end + direction * 0.10 + side * (0.10 + crack_hash(n + 42.0, seed) * 0.05);
				mask = max(mask, 1.0 - step(0.023 * width_scale, crack_segment(p, end, mix(end, branch, clamp((growth - 0.64) / 0.36, 0.0, 1.0)))));
			}
			start = end;
		}
	}
	return mask;
}
