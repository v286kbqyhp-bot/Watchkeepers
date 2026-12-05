shader_type canvas_item;
render_mode unshaded, skip_vertex_transform;

uniform vec4 lighting; // 太阳投影的 XY、日照强度、篝火实际能量
uniform vec4 camp_frame; // 营地画布原点与 XY 缩放的倒数
uniform vec4 hearth_field; // 纹理中心的画布坐标、画布宽高的倒数
uniform sampler2D hearth_falloff : repeat_disable, filter_linear;
uniform vec4 floor_rect; // 地面贴图在画布上的左上角、宽高的倒数
uniform sampler2D floor_art : repeat_disable, filter_linear;
uniform vec3 sun_u;
uniform vec3 sun_v;
uniform sampler2D sun_mask : repeat_disable, filter_linear;
varying float height_px;
varying flat float shadow_kind;
varying flat float painted_horizon;
varying float opacity;
varying vec2 fire_uv;
varying vec2 floor_uv;
varying vec2 sun_uv;

void vertex() {
	float kind = round(COLOR.r * 255.0);
	painted_horizon = step(2.5, kind);
	shadow_kind = mod(kind, 3.0);
	UV += INSTANCE_CUSTOM.rg;
	height_px = round(COLOR.g * 255.0) + 256.0 * round(COLOR.b * 255.0);
	vec2 root = VERTEX + vec2(0.0, height_px);
	vec2 canvas_root = (MODEL_MATRIX * vec4(root, 0.0, 1.0)).xy;
	vec2 camp_root = (canvas_root - camp_frame.xy) * camp_frame.zw;
	float depth = smoothstep(25.0, 300.0, camp_root.y);
	float perspective = mix(0.30, 1.0, depth);
	// 原贴图每一竖列从实际树根开始投影。按画布高度投射，兼容近树的非等比缩放。
	float camp_height = (MODEL_MATRIX * vec4(0.0, height_px, 0.0, 0.0)).y * camp_frame.w;
	vec2 canvas_height = camp_height / camp_frame.zw;
	vec2 offset;
	if (shadow_kind < 0.5) {
		// 最远林仍保留一至两行接地像素。
		offset = canvas_height * vec2(0.0, mix(0.06, 0.10, depth));
		opacity = mix(0.20, 0.43, depth);
	} else if (shadow_kind < 1.5) {
		offset = canvas_height * lighting.xy;
		opacity = mix(0.22, 0.49, depth) * lighting.z;
	} else {
		vec2 from_fire = (canvas_root - hearth_field.xy) * hearth_field.zw;
		float distance_to_fire = length(from_fire);
		vec2 away = (canvas_root - hearth_field.xy) * camp_frame.zw;
		offset = canvas_height * away / max(length(away), 1.0) * 0.62 * perspective;
		opacity = lighting.w * 0.85 * (1.0 - smoothstep(0.13, 0.50, distance_to_fire));
	}
	VERTEX = canvas_root + (opacity > 0.0001 ? offset : vec2(0.0));
	fire_uv = (VERTEX - hearth_field.xy) * hearth_field.zw + 0.5;
	floor_uv = (VERTEX - floor_rect.xy) * floor_rect.zw;
	sun_uv = vec2(dot(sun_u, vec3(VERTEX, 1.0)), dot(sun_v, vec3(VERTEX, 1.0)));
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
	} else {
		if (any(lessThan(floor_uv, vec2(0.0))) || any(greaterThan(floor_uv, vec2(1.0)))) {
			discard;
		}
		reach *= texture(floor_art, floor_uv).a;
		if (shadow_kind > 1.5) {
			reach *= texture(hearth_falloff, fire_uv).a;
		} else {
			// 原林隙贴图的全亮光芯 alpha 为 31/255。无直射光的地面只留接触影和火影。
			reach *= clamp(texture(sun_mask, sun_uv).a * (255.0 / 31.0), 0.0, 1.0);
		}
	}
	COLOR = vec4(0.12, 0.09, 0.13, mask * reach * opacity);
}
