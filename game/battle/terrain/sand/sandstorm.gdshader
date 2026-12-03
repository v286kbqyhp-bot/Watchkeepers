// Adapted from REKIEX, Sandstorm / Fog Shader (Godot 4.X), MIT.
// https://godotshaders.com/shader/sandstorm-fog-shader-godot-4-x/
// Original detail-noise domain warp retained; cel-shaded pixel billowing sand clouds,
// internal wind wisps, and fine grit particles strictly clipped to the active cloud volume.
shader_type canvas_item;
render_mode unshaded;
uniform sampler2D noise_tex : filter_linear, repeat_enable;
uniform sampler2D dust_cells : filter_linear, repeat_disable;
uniform float clock = 0.0;
uniform float fog_speed = 0.14;
// Per-slice density and overall opacity cap so units inside remain clearly readable.
uniform float density : hint_range(0.0, 1.0) = 0.72;
uniform float max_opacity : hint_range(0.0, 1.0) = 0.70;
uniform float cloud_height = 32.0;
uniform vec4 sand_shadow : source_color = vec4(0.41, 0.29, 0.16, 1.0);
uniform vec4 sand_dark : source_color = vec4(0.69, 0.53, 0.31, 1.0);
uniform vec4 sand_light : source_color = vec4(0.95, 0.87, 0.65, 1.0);
varying vec2 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

vec2 patch_hash(vec2 key) {
	return fract(sin(vec2(dot(key, vec2(127.1, 311.7)), dot(key, vec2(269.5, 183.3)))) * 43758.5453);
}

// Cohesive overlapping pixel-art sand billows returning vec2(coverage, sunlit_crest).
vec2 billowing_puffs(vec2 point, float layer_idx, float noise) {
	vec2 span = vec2(20.0, 12.0);
	vec2 lattice = point / span;
	vec2 base = floor(lattice);
	float coverage = 0.0;
	float crest = 0.5;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 key = base + vec2(float(x), float(y));
			vec2 rnd = patch_hash(key + layer_idx * vec2(17.0, 43.0));
			vec2 center = (key + vec2(0.20) + rnd * 0.60) * span;
			vec2 radius = vec2(mix(8.5, 13.5, rnd.x), mix(4.2, 6.8, rnd.y));
			vec2 q = point - center;
			q.x += q.y * 0.30;
			q.y += sin(q.x * 0.18 + rnd.x * 6.28318) * 1.0;
			float edge = length(q / radius) + (noise - 0.5) * 0.68;
			float puff = 1.0 - smoothstep(0.68, 0.96, edge);
			float w = puff * mix(0.75, 1.0, rnd.y);
			if (w > coverage) {
				coverage = w;
				// Upper-left crest is sunlit pale gold; lower trailing edge carries dark ochre shadow.
				crest = clamp(0.54 - (q.y / max(radius.y, 0.1)) * 0.44 - (q.x / max(radius.x, 0.1)) * 0.14 + (noise - 0.5) * 0.35, 0.0, 1.0);
			}
		}
	}
	return vec2(coverage, crest);
}

// Subtle 1px wind-whipped wisps strictly inside the active cloud silhouette.
float wind_wisp(vec2 p, float t, float layer_idx) {
	vec2 flow = p + floor(vec2(1.0, 0.14) * t * (46.0 + layer_idx * 18.0)) + vec2(layer_idx * 37.0, layer_idx * 23.0);
	vec2 sheared = vec2(flow.x, floor(flow.y - flow.x * 0.12));
	vec2 cell_size = vec2(24.0, 6.0);
	vec2 cid = floor(sheared / cell_size);
	vec2 loc = sheared - cid * cell_size;
	vec2 rnd = patch_hash(cid + vec2(layer_idx * 61.0, 13.0));
	if (rnd.x < 0.64) {
		return 0.0;
	}
	float row_y = floor(rnd.y * 5.0) + 0.5;
	float start_x = floor(rnd.x * 10.0);
	float len = floor(mix(4.0, 8.0, fract(rnd.x * 5.7)));
	float on_row = 1.0 - step(0.6, abs(loc.y - row_y));
	float in_x = step(start_x, loc.x) * step(loc.x, start_x + len);
	return on_row * in_x * mix(0.28, 0.48, rnd.y);
}

// Fine 1px flying sand motes clipped to the cloud volume.
vec2 sand_motes(vec2 p, float t) {
	vec2 gp = p + floor(vec2(1.0, 0.12) * t * 56.0);
	vec2 cid = floor(gp / vec2(11.0, 8.0));
	vec2 loc = gp - cid * vec2(11.0, 8.0);
	vec2 rnd = patch_hash(cid + vec2(29.0, 83.0));
	if (rnd.x < 0.66) {
		return vec2(0.0);
	}
	vec2 target = floor(rnd * vec2(9.0, 6.0)) + vec2(1.5);
	float hit = (1.0 - step(0.6, abs(loc.x - target.x))) * (1.0 - step(0.6, abs(loc.y - target.y)));
	return vec2(hit * 0.60, step(0.40, rnd.y));
}

void fragment() {
	vec2 p = floor(world_pos) + 0.5;
	vec3 accumulated = vec3(0.0);
	float opacity = 0.0;

	// 0. Ground-hugging swirling ochre base shadow so affected sand tiles are unmistakable.
	vec2 g_delta = p - vec2(320.0, 80.0);
	vec2 g_cell = vec2(g_delta.x / 24.0 + g_delta.y / 12.0, -g_delta.x / 24.0 + g_delta.y / 12.0) * 0.5;
	float g_region = texture(dust_cells, (g_cell + vec2(2.5)) / 12.0).r;
	if (g_region > 0.03) {
		vec2 g_uv = p * vec2(0.0075, 0.015) + vec2(1.0, 0.15) * clock * fog_speed * 0.65;
		float g_det = texture(noise_tex, g_uv).r;
		float g_n = texture(noise_tex, g_uv + g_det * 0.65).r;
		float g_mask = smoothstep(0.18, 0.64, g_region - (g_n - 0.5) * 0.14);
		float g_a = g_mask * mix(0.20, 0.36, smoothstep(0.38, 0.62, g_n));
		vec3 g_col = mix(sand_shadow.rgb, sand_dark.rgb, smoothstep(0.45, 0.68, g_n));
		accumulated = g_col * g_a;
		opacity = g_a;
	}

	// 1. Six height-sliced cel-shaded billowing sand clouds (REKIEX domain warp).
	for (int i = 0; i < 6; i++) {
		float layer = float(i) / 5.0;
		vec2 ground = p + vec2(0.0, layer * cloud_height);
		vec2 delta = ground - vec2(320.0, 80.0);
		vec2 cell = vec2(delta.x / 24.0 + delta.y / 12.0, -delta.x / 24.0 + delta.y / 12.0) * 0.5;
		float region = texture(dust_cells, (cell + vec2(2.5)) / 12.0).r;
		// Rise progressively from ground up during 1.6s fade-in.
		float rise_gate = smoothstep(layer * 0.60, layer * 0.60 + 0.38, region);
		if (rise_gate <= 0.001) {
			continue;
		}
		vec2 uv = ground * vec2(0.006, 0.012) + vec2(layer * 0.16, layer * 0.11);
		vec2 move_uv = vec2(1.0, 0.16) * clock * fog_speed * (0.70 + layer * 0.85);
		float detail_noise = texture(noise_tex, uv + move_uv * 0.5).r;
		float noise = texture(noise_tex, uv + move_uv + detail_noise * 0.72).r;
		// Taper upper slices inward into a natural billowing dome so dust reaches waist/chest of 44px units
		// without spilling awkwardly over adjacent north tiles.
		float border_lo = mix(0.15, 0.42, layer);
		float border = smoothstep(border_lo, 0.72, region - (noise - 0.5) * 0.14) * rise_gate;

		vec2 swirl = vec2(cos(clock * 1.9 + layer * 3.8), sin(clock * 2.4 + layer * 2.9) * 0.4) * 1.8;
		vec2 drift = vec2(1.0, 0.14) * clock * fog_speed * (32.0 + layer * 28.0) + swirl;
		vec2 patch_point = p + floor(drift) + vec2(layer * 49.0, layer * 27.0);
		vec2 billow = billowing_puffs(patch_point, float(i), noise);

		// Continuous REKIEX swirl core blended with crisp pixel puff silhouettes.
		float swirl_body = smoothstep(0.30, 0.62, noise) * 0.44;
		float shape = clamp(max(billow.x, swirl_body), 0.0, 1.0);
		float height_fade = mix(1.0, 0.48, layer);
		float a = border * shape * density * height_fade * 0.58;

		// 3-step cel-shaded sand tone (dark umber base -> warm ochre body -> sunlit cream-gold crest).
		float tone = clamp(billow.y * 0.60 + noise * 0.28 + layer * 0.24, 0.0, 1.0);
		vec3 col = tone < 0.36 ? sand_shadow.rgb : (tone < 0.72 ? sand_dark.rgb : sand_light.rgb);
		accumulated = col * a + accumulated * (1.0 - a);
		opacity = a + opacity * (1.0 - a);
	}

	// 2. Delicate wind wisps & fine 1px sand motes strictly clipped inside the actual cloud body.
	if (opacity > 0.12) {
		float inner_mask = smoothstep(0.12, 0.34, opacity);
		float wisp_a = max(wind_wisp(p, clock, 0.0), wind_wisp(p, clock, 1.0)) * inner_mask;
		if (wisp_a > 0.01) {
			accumulated = sand_light.rgb * wisp_a + accumulated * (1.0 - wisp_a);
			opacity = wisp_a + opacity * (1.0 - wisp_a);
		}
		vec2 mote = sand_motes(p, clock);
		float mote_a = mote.x * inner_mask;
		if (mote_a > 0.01) {
			vec3 mcol = mix(sand_shadow.rgb, sand_light.rgb, mote.y);
			accumulated = mcol * mote_a + accumulated * (1.0 - mote_a);
			opacity = mote_a + opacity * (1.0 - mote_a);
		}
	}

	COLOR = vec4(accumulated / max(opacity, 0.001), min(opacity, max_opacity));
}
