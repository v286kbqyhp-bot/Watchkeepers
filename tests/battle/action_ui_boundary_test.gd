extends SceneTree
## 在独立真实渲染视口复现嵌入窗口，不移动系统鼠标。
var failures := 0
var ui
var scene
var capture: SubViewport
var folder := "res://../docs/art/battle/action-ui-boundary"

func _initialize() -> void: run.call_deferred()
func check(value: bool, message: String) -> void:
	if not value:
		failures += 1
		push_error(message)

func verify() -> void:
	ui._layout_action_balls()
	var safe := Rect2(Vector2(7,7),Vector2(capture.size)-Vector2(14,14))
	for i in range(ui.action_balls.size()):
		var ball: Button = ui.action_balls[i]
		var rect := Rect2(ball.position,ball.size*ball.scale)
		check(safe.encloses(rect),"Action button fully inside viewport: %s %s" % [capture.size,rect])
		check(rect.end.y <= ui.panel.position.y-7,"Action buttons avoid bottom hint")
		if scene.editor_panel.visible:
			check(not rect.intersects(scene.editor_panel.get_global_rect()),"Action buttons avoid GM")
		if ui.action_visibility == 1.0:
			check(ui._ball_at(rect.get_center()) == i,"Translated button retains circle hit target")

func shot(name: String) -> void:
	ui.update_status_icons()
	await process_frame
	RenderingServer.force_draw(false)
	check(capture.get_texture().get_image().save_png(folder.path_join(name+".png")) == OK,"Save GPU screenshot")

func run() -> void:
	folder = ProjectSettings.globalize_path(folder)
	DirAccess.make_dir_recursive_absolute(folder)
	capture = SubViewport.new()
	capture.size = Vector2i(2700,1519)
	capture.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(capture)
	scene = load("res://level_editor/level_editor.tscn").instantiate()
	capture.add_child(scene)
	for i in range(4): await process_frame
	ui = scene.interaction
	ui.set_process(false)
	ui.selected = true
	ui.pop_time = 1.0
	ui.action_visibility = 1.0
	scene.editor_panel.show()
	ui.move_actor_to_cell(Vector2i(1,1))
	verify()
	await shot("screenshot-position-2700x1519")
	# 三种窗口与边缘格子，GM 展开/隐藏均验证。
	for dimensions in [Vector2i(2700,1519),Vector2i(1280,720),Vector2i(800,600)]:
		capture.size = dimensions
		for i in range(3): await process_frame
		for gm_visible in [true,false]:
			scene.editor_panel.visible = gm_visible
			for cell in [Vector2i(0,0),Vector2i(0,11),Vector2i(11,0),Vector2i(11,11),Vector2i(1,1),Vector2i(6,6)]:
				ui.move_actor_to_cell(cell)
				verify()
				var center: Vector2 = ui.action_balls[1].position + ui.action_balls[1].size*ui.action_balls[1].scale*.5
				ui.action_visibility = .5
				verify()
				check(center.is_equal_approx(ui.action_balls[1].position+ui.action_balls[1].size*ui.action_balls[1].scale*.5),"Shrinking keeps group center stable")
				ui.action_visibility = 1.0
		ui.move_actor_to_cell(Vector2i(1,1))
		verify()
		await shot("top-%dx%d" % [dimensions.x,dimensions.y])
	# 原始布局在安全区不改变，攻击收起与恢复仍沿正式处理链。
	ui.move_actor_to_cell(Vector2i(6,6))
	verify()
	var expected: Vector2 = ui._screen_point(ui._unit_head_position(ui.actor)) + Vector2(0,-112)*scene.display.size.x/scene.view.size.x/3.0
	var middle: Button = ui.action_balls[1]
	check((middle.position+middle.size*middle.scale*.5).is_equal_approx(expected),"Interior keeps original layout")
	ui.begin_attack()
	ui._process(.09)
	check(ui.action_visibility > 0.0 and ui.action_visibility < 1.0,"Attack animates shrinking")
	check(ui._ball_at(middle.position+middle.size*middle.scale*.5) == -1,"Shrinking buttons cannot be clicked during attack")
	ui._process(.10)
	check(not middle.visible,"Attack hides buttons")
	ui.cancel_attack()
	ui._process(.20)
	check(middle.visible and ui.action_visibility == 1.0,"Cancel restores buttons")
	verify()
	print("Action UI boundary failures=",failures)
	quit(1 if failures else 0)
