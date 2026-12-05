extends RefCounted
## 所有出战者共用同一套骨白按钮和脚边弧线。
const Field = preload("res://battle/presentation/field_skin.gd")
const FieldBadge = preload("res://battle/presentation/field_badge.gd")
var character := ""
var outline := Field.INK

func select(id: String, ui: Control) -> void:
	if id == character: return
	character = id
	ui.action_arc.default_color = Color("#d9cfbd")
	style_footer_button(ui.redeploy_button)

func style_footer_button(control: Node) -> void:
	if control is Button and not control is FieldBadge: Field.button(control)
