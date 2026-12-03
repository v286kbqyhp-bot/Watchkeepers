shader_type canvas_item;
render_mode unshaded;

uniform vec4 lighting; // 太阳投影的 XY、日照强度、篝火实际能量
uniform vec4 camp_frame; // 营地画布原点与 XY 缩放的倒数
uniform vec4 hearth_field; // 纹理中心的画布坐标、画布宽高的倒数
uniform sampler2D hearth_falloff : repeat_disable, filter_linear;
varying float height_px;
varying flat float shadow_kind;
varying flat float painted_horizon;
varying float opacity;
varying vec2 fire_uv;

void vertex() {
	float kind = round(COLOR.r * 255.0);
	painted_horizon = step(2.5, kind);
	shadow_kind = mod(kind, 3.0);
	height_px = round(COLOR.g * 255.0) + 256.0 * round(COLOR.b * 255.0);
	vec2 root = VERTEX + vec2(0.0, height_px);
	vec2 canvas_root = (MODEL_MATRIX * vec4(root, 0.0, 1.0)).xy;
	vec2 camp_root = (canvas_root - camp_frame.xy) * camp_frame.zw;
	float depth = smoothstep(25.0, 300.0, camp_root.y);
	float perspective = mix(0.30, 1.0, depth);
	vec2 axis;
	if (shadow_kind < 0.5) {
		// 最远林仍保留一至两行接地像素。
		axis = vec2(0.0, mix(0.06, 0.10, depth));
		opacity = mix(0.20, 0.43, depth);
	} else if (shadow_kind < 1.5) {
		// 镜头朝北。日影在地面上向纵深延伸，越近的树纵向投影越长。
		// 以草地原画的 (320,120) 为消失点，画幅变化时仍以树根定位。
		float ground_depth = clamp((camp_root.y - 120.0) / 240.0, 0.09, 1.0);
		float toward_center = clamp((320.0 - camp_root.x) / 360.0, -0.90, 0.90);
		axis = vec2(lighting.x + toward_center * lighting.y, -ground_depth * lighting.y) * perspective;
		opacity = mix(0.22, 0.49, depth) * lighting.z;
	} else {
		vec2 from_fire = (canvas_root - hearth_field.xy) * hearth_field.zw;
		float distance_to_fire = length(from_fire);
		axis = from_fire / max(distance_to_fire, 0.02) * vec2(0.62, 0.30) * perspective;
		opacity = lighting.w * 0.85 * (1.0 - smoothstep(0.13, 0.50, distance_to_fire));
	}
	VERTEX = root + (opacity > 0.0001 ? axis * height_px : vec2(0.0));
	fire_uv = ((MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy - hearth_field.xy) * hearth_field.zw + 0.5;
}

void fragment() {
	vec4 art = texture(TEXTURE, UV);
	float mask = art.a;
	if (painted_horizon > 0.5) {
		// 最远一排树画在不透明的天际底图上，取原稿中树的色号。
		mask *= 1.0 - step(0.5 / 255.0, abs(art.r - 79.0 / 255.0));
	}
	float reach = 1.0 - smoothstep(24.0, 242.0, height_px);
	if (shadow_kind < 0.5) {
		reach = 1.0 - smoothstep(0.0, 58.0, height_px);
	} else if (shadow_kind > 1.5) {
		reach *= texture(hearth_falloff, clamp(fire_uv, vec2(0.0), vec2(1.0))).a;
	}
	COLOR = vec4(0.12, 0.09, 0.13, mask * reach * opacity);
}
