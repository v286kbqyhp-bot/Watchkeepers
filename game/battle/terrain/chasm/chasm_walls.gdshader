shader_type canvas_item;
render_mode unshaded;
#include "res://battle/board/board_projection.gdshaderinc"

uniform sampler2D terrain_regions : filter_nearest, repeat_disable;
uniform sampler2D rock_faces : source_color, filter_nearest, repeat_disable;
uniform sampler2D earth : source_color, filter_nearest, repeat_enable;
uniform sampler2D breakup : filter_nearest, repeat_enable;
// 原生像素。单格高 36 像素，单格塌陷时也能在崖脚读到深处。
const float WALL_DEPTH = 30.0;
varying vec2 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

bool collapsed(ivec2 tile) {
	if (any(lessThan(tile, ivec2(0))) || any(greaterThanEqual(tile, ivec2(int(BOARD_SIDE))))) {
		return false;
	}
	return texelFetch(terrain_regions, tile + ivec2(2), 0).a < 0.5;
}

vec3 cliff_color(float depth, float along, bool left_face, vec3 dark) {
	// 两种朝向分别读取原剖面的一侧。沿整条崖壁连续取样。
	ivec2 atlas_size = textureSize(rock_faces, 0);
	int face_height = atlas_size.y / 2;
	float across = along * BOARD_HALF_TILE.x * (left_face ? 1.0 : -1.0);
	int u = int(mod(floor(across), float(atlas_size.x)));
	int v = min(int(depth / WALL_DEPTH * float(face_height)), face_height - 1);
	vec3 basalt = texelFetch(rock_faces, ivec2(u, v + (left_face ? 0 : face_height)), 0).rgb;
	vec3 soil = texture(earth, vec2(across * 1.35, depth * 2.0) / 128.0).rgb;
	float grain = clamp((soil.g - 0.46) * 6.0, 0.0, 1.0);
	float weathering = texture(breakup, vec2(across * 1.6, depth * 0.8) / 128.0).r;
	// 土皮、岩层与深处共用纹理的起伏，使各层接缝在同一像素尺度上咬合。
	float z = max(0.0, depth + (weathering - 0.5) * 4.0);
	float stratum = min(floor(z / 5.5), 4.0);
	vec3 sun = left_face ? vec3(1.03, 0.91, 0.76) : vec3(0.69, 0.84, 1.07);
	vec3 rock = (basalt * 1.35 + soil * 0.36) * sun;
	vec3 wall = rock * (1.0 - stratum * 0.115) * (0.85 + grain * 0.22 + weathering * 0.12);
	if (z < 2.6) {
		wall = mix(wall, soil * sun, 0.50);
	}
	// 完好土块的竖向接缝只出现在露出的侧面，消失的地块之间没有围栏。
	float joint = abs(fract(along + 0.5) - 0.5) * BOARD_HALF_TILE.x;
	wall *= mix(0.68, 1.0, step(0.65, joint));
	return mix(wall, dark, smoothstep(WALL_DEPTH - 5.0, WALL_DEPTH, depth) * 0.80);
}

void fragment() {
	vec2 pixel = floor(world_pos) + 0.5;
	vec2 grid = board_cell(pixel) + 0.5;
	ivec2 tile = ivec2(floor(grid));
	if (!collapsed(tile)) {
		discard;
	}
	vec3 soil = texture(earth, (grid * 30.0 + vec2(17.0, 53.0)) / 128.0).rgb;
	float recess = texture(breakup, (grid * 16.0 + vec2(41.0, 9.0)) / 128.0).r;
	vec3 dark = (vec3(0.048, 0.058, 0.074) + soil * vec3(0.095, 0.125, 0.165)) * (0.70 + 0.46 * recess);
	vec3 result = dark;
	// 从当前像素向屏幕上方找最近的实体断面。同一塌陷区的共边直接跨过。
	// 深度小于一格投影高度，所以每条棋盘轴最多跨过一条边。
	float row_height = 2.0 * BOARD_HALF_TILE.y;
	vec2 edge_distances = fract(grid) * row_height;
	for (int i = 0; i < 2; i++) {
		float depth = min(edge_distances.x, edge_distances.y);
		if (depth >= WALL_DEPTH) {
			break;
		}
		bool left_face = edge_distances.y <= edge_distances.x;
		ivec2 crossed = ivec2(lessThanEqual(edge_distances, vec2(depth + 0.0001)));
		tile -= crossed;
		if (!collapsed(tile)) {
			vec2 rim = grid - vec2(depth / row_height);
			result = cliff_color(depth, left_face ? rim.x : rim.y, left_face, dark);
			break;
		}
		edge_distances += vec2(crossed) * row_height;
	}
	COLOR = vec4(result, 1.0);
}
