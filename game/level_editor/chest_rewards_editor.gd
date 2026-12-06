extends VBoxContainer
## 只显示箱中已有的奖励。每个数量框绑定自己的物品，关卡草稿保存实际内容。
signal quantity_changed(item: String, amount: int)
signal delete_requested

const Rewards := preload("res://levels/mission_rewards.gd")
var add_reward := MenuButton.new()
var delete_chest := Button.new()
var quantities: Dictionary[String, SpinBox] = {}

func _ready() -> void:
	var actions := HBoxContainer.new()
	add_child(actions)
	add_reward.text = "添加奖励"
	add_reward.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.add_child(add_reward)
	delete_chest.text = "删除宝箱"
	delete_chest.focus_mode = Control.FOCUS_NONE
	delete_chest.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	delete_chest.pressed.connect(func(): delete_requested.emit())
	actions.add_child(delete_chest)

	var menu := add_reward.get_popup()
	for id: String in Rewards.chest_items():
		var title := Rewards.title(id)
		if id == Rewards.CRYSTAL: title += "（克）"
		menu.add_item(title)
		menu.set_item_metadata(menu.item_count - 1, id)
		var row := HBoxContainer.new()
		add_child(row)
		var label := Label.new()
		label.text = title
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(label)
		var quantity := SpinBox.new()
		quantity.max_value = 999
		quantity.allow_greater = true
		quantity.rounded = true
		quantity.custom_minimum_size.x = 60
		row.add_child(quantity)
		quantities[id] = quantity
		quantity.value_changed.connect(func(value: float):
			if row.is_visible_in_tree(): quantity_changed.emit(id, int(value))
		)
		var remove := Button.new()
		remove.text = "移除"
		remove.tooltip_text = "移除" + Rewards.title(id)
		remove.focus_mode = Control.FOCUS_NONE
		remove.pressed.connect(func(): quantity_changed.emit(id, 0))
		row.add_child(remove)
		row.hide()
	menu.id_pressed.connect(func(choice: int):
		var index := menu.get_item_index(choice)
		quantity_changed.emit(menu.get_item_metadata(index), 1)
	)

func show_rewards(contents: Dictionary) -> void:
	var menu := add_reward.get_popup()
	for index in menu.item_count:
		var id: String = menu.get_item_metadata(index)
		var active := contents.has(id)
		menu.set_item_disabled(index, active)
		var quantity := quantities[id]
		quantity.get_parent().visible = active
		var amount: int = contents.get(id, 0)
		if quantity.value != amount:
			quantity.set_value_no_signal(amount)
	add_reward.disabled = contents.size() == menu.item_count
