// 与 BoardState 的 8×8 棋盘共用脚点约定。半格宽高是唯一一组 GPU 投影尺寸。
const vec2 BOARD_ORIGIN = vec2(320.0,80.0);
const vec2 BOARD_HALF_TILE = vec2(24.0,18.0);
const float BOARD_SIDE = 8.0;

vec2 board_cell_offset(vec2 pixel_offset) {
	vec2 axis = pixel_offset / BOARD_HALF_TILE;
	return vec2(axis.x + axis.y, axis.y - axis.x) * 0.5;
}

vec2 board_cell(vec2 world_pixel) {
	return board_cell_offset(world_pixel - BOARD_ORIGIN);
}

vec2 board_world(vec2 cell) {
	return BOARD_ORIGIN + vec2(cell.x - cell.y, cell.x + cell.y) * BOARD_HALF_TILE;
}

vec2 board_field_uv(vec2 world_pixel) {
	vec2 top_left = BOARD_ORIGIN - vec2(BOARD_HALF_TILE.x * BOARD_SIDE, BOARD_HALF_TILE.y);
	return (world_pixel - top_left) / (2.0 * BOARD_HALF_TILE * BOARD_SIDE);
}
