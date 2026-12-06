extends RefCounted
## 一次合法的玩家指令占一项，整队共用。选人、瞄准和提示不入栈。
const Board = preload("res://battle/board/board_state.gd")
var steps: Array[Dictionary] = []
var restoring := false

func record_move(ui: Control, unit: Node2D, destination: Vector2i) -> void:
	var data: Dictionary = ui.roster.records[unit]
	var step := {"kind": "移动", "id": data.id, "cell": Board.from_world(unit.position),
		"facing": unit.facing_dir, "moves_left": ui.moves_left}
	if ui.host.view.get_child(0).state.chests.has(destination): step["chest"] = destination
	steps.append(step)

func record_combat(ui: Control, kind: String) -> void:
	# 一击可以同时改变多人、整排地形，以及已经公布的敌方意图。
	# 保存稳定的战场编号，死亡动画结束后原节点会被释放。
	var units := {}
	var intents := {}
	for unit: Node2D in ui.roster.records:
		var data: Dictionary = ui.roster.records[unit].duplicate(true)
		data.erase("row")
		units[data.id] = {"data": data, "cell": Board.from_world(unit.position),
			"facing": unit.facing_dir, "reaction_count": unit.reaction_count}
		if ui.goblin_phase.intentions.has(unit):
			intents[data.id] = ui.goblin_phase.intentions[unit].duplicate(true)
	var board: Resource = ui.host.view.get_child(0).state
	var enemy_id: int = ui.roster.records[ui.enemy].id if ui.roster.records.has(ui.enemy) else -1
	steps.append({"kind": kind, "units": units, "intents": intents, "cells": board.cells.duplicate(true),
		"goblin_kills": ui.combat.goblin_kills.duplicate(), "blocked_goblin_kills": ui.combat.blocked_goblin_kills,
		"enemy_id": enemy_id, "next_id": ui.roster.next_id, "fallen": ui.combat.fallen_party.duplicate(), "last_aim": ui.last_attack_cell})

func block_reason(ui: Control) -> String:
	if steps.is_empty(): return "没有可撤回的行动"
	var step: Dictionary = steps.back()
	if step.kind == "移动":
		var unit: Node2D = ui.roster.unit_by_id(step.id)
		var occupant: Node2D = ui.roster.unit_at(step.cell)
		var board: Resource = ui.host.view.get_child(0).state
		if unit == null or (occupant != null and occupant != unit):
			return "原位置已被单位或地形阻挡，无法撤回"
		if not board.terrain_allows_entry(step.cell, true, ui.roster.records[unit].unit_type == "空中"):
			return "原位置已被单位或地形阻挡，无法撤回"
	return ""

func undo(ui: Control) -> String:
	var step: Dictionary = steps.pop_back()
	ui.cancel_attack()
	ui._clear_enemy_range()
	ui.action_notice.dismiss()
	if step.kind == "移动":
		var unit: Node2D = ui.roster.unit_by_id(step.id)
		var data: Dictionary = ui.roster.records[unit]
		unit.position = Board.to_world(step.cell)
		unit.snap_to_cell()
		if step.has("chest") and not ui.collected_chest.is_empty():
			if ui.host.view.get_child(0).state.set_chest(step.chest, ui.collected_chest):
				ui.collected_chest = {}
		unit.set_facing_dir(step.facing)
		data.moves_left = step.moves_left
		data.history.pop_back()
		ui.roster.push_legacy(unit)
	else:
		_restore_combat(ui, step)
	if ui.roster.records.has(ui.actor):
		ui.source_cell = Board.from_world(ui.actor.position)
		ui.action_history = ui.roster.records[ui.actor].history
	if ui.roster.records.has(ui.enemy):
		ui.target_cell = Board.from_world(ui.enemy.position)
	ui.roster.refresh()
	ui.goblin_phase.refresh_intents()
	ui._refresh_forecast()
	ui._refresh_attack_order()
	ui._update_end_turn_button()
	return step.kind

func _restore_combat(ui: Control, step: Dictionary) -> void:
	ui.clear_kill_notices()
	var roster = ui.roster
	var by_id := {}
	var original_order := {}
	for unit: Node2D in roster.records:
		by_id[roster.records[unit].id] = unit
	for id: int in step.units:
		var saved: Dictionary = step.units[id]
		var unit: Node2D = by_id.get(id)
		if unit == null:
			unit = roster._instantiate(saved.data.template, saved.cell)
			unit.set_weapon_visual(saved.data.weapon)
			unit.set_unit_type_visual(saved.data.unit_type)
			by_id[id] = unit
		var data: Dictionary = roster.records[unit]
		data.merge(saved.data, true)
		original_order[unit] = data
		unit.position = Board.to_world(saved.cell)
		unit.restore_action_pose(saved.facing, data.health <= 0, saved.reaction_count)
		unit.visible = data.get("deployed", true)
	# 复活的角色回到原队列，保留行动之后由调试器另加的单位。
	original_order.merge(roster.records)
	roster.records.assign(original_order)
	roster.next_id = step.next_id
	for data: Dictionary in roster.records.values(): roster.next_id = maxi(roster.next_id, data.id + 1)
	ui.enemy = by_id.get(step.enemy_id)
	ui.enemy_status_row = roster.records[ui.enemy].row if ui.enemy != null else null
	if ui.actor != null: roster.push_legacy(ui.actor)
	if ui.enemy != null: roster.push_legacy(ui.enemy)
	ui.combat.fallen_party.assign(step.fallen)
	ui.combat.goblin_kills = step.goblin_kills
	ui.combat.blocked_goblin_kills = step.blocked_goblin_kills
	ui.combat.last_result.clear()
	ui.last_attack_cell = step.last_aim
	ui.goblin_phase.intentions.clear()
	for id: int in step.intents:
		ui.goblin_phase.intentions[by_id[id]] = step.intents[id]
	restoring = true
	ui.host.view.get_child(0).state.restore_cells(step.cells)
	restoring = false
