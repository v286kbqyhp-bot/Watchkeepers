shader_type canvas_item;
render_mode unshaded;

// Coordinates are on the author's 1920 × 1080 print. Each mask follows a
// specific printed shape. Portraits, silhouettes and paper never move.
uniform bool use_clock = true;
uniform float proof_time = 0.0;

float ellipse(vec2 p, vec2 center, vec2 radii) {
	return 1.0 - smoothstep(0.78, 1.0, length((p - center) / radii));
}

void fragment() {
	vec2 p = UV / TEXTURE_PIXEL_SIZE;
	float t = use_clock ? TIME : proof_time;
	vec4 ink = texture(TEXTURE, UV);

	// The logs stay put. The thinner, upper tongues travel further than the base.
	float fire = ellipse(p, vec2(321.0, 714.0), vec2(47.0, 69.0));
	if (fire > 0.0) {
		float lift = clamp((777.0 - p.y) / 93.0, 0.0, 1.0);
		float breeze = sin(3.4*t + p.y*0.044) + 0.48*sin(5.1*t - p.y*0.027);
		vec2 sway = vec2(breeze * 3.0 * lift, sin(t*2.6) * 1.5 * lift);
		ink = texture(TEXTURE, UV + sway * fire * TEXTURE_PIXEL_SIZE);
		float hot = smoothstep(0.45, 0.86, ink.r) * smoothstep(0.2, 0.7, ink.g);
		ink.rgb = mix(ink.rgb, vec3(1.0, 0.82, 0.54), fire * hot * (0.10 + 0.06*sin(3.4*t)));
	}

	// Dawn follows the light-colored ink of the curved road up to the gate.
	float path = ellipse(p, vec2(937.0, 809.0), vec2(130.0, 62.0));
	float sunlit_ink = smoothstep(0.76, 0.96, ink.r) * smoothstep(0.35, 0.65, ink.g);
	float sun_y = mix(885.0, 743.0, clamp(fract((t+2.7)/13.0) * 1.7, 0.0, 1.0));
	float sunlight = (1.0 - smoothstep(3.0, 17.0, abs(p.y - sun_y))) * path * sunlit_ink;
	ink.rgb = mix(ink.rgb, vec3(1.0, 0.93, 0.72), 0.32 * sunlight);

	// One slow reflection crosses the pale glass faces, fading before the next.
	float quartz = ellipse(p, vec2(1576.0, 751.0), vec2(79.0, 87.0));
	float facet = smoothstep(0.34, 0.72, ink.g) * smoothstep(0.17, 0.45, ink.r)
			* smoothstep(0.12, 0.29, ink.g - ink.r);
	float shine_x = mix(1480.0, 1690.0, clamp(fract((t+0.8)/8.7) * 3.8, 0.0, 1.0));
	float reflection = 1.0 - smoothstep(2.0, 13.0, abs(p.x + 0.27*(p.y-750.0) - shine_x));
	ink.rgb = mix(ink.rgb, vec3(0.85, 0.95, 0.80), 0.58 * quartz * facet * reflection);
	COLOR = ink;
}
