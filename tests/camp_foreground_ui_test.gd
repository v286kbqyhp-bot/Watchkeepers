extends SceneTree
## 营地导航、前景时间线、镜头分层与真实渲染；Mac GPU 验证。
var failures := 0
var camp: Control
var out := "res://../docs/art/camp/foreground-ui/"
func _init() -> void:
	if "--review" in OS.get_cmdline_user_args(): review.call_deferred()
	else: run.call_deferred()
func review() -> void:
	root.title = "营地 · 前景与导航审阅"
	root.size = Vector2i(1280,720)
	camp = load("res://camp/camp_scene.tscn").instantiate()
	root.add_child(camp)
	await frames(4)
	camp.get_node("CampWorld/04_ForegroundCliffBlur/MysteryShadowSlot").apply_time(24)

func check(value: bool, message: String) -> void:
	if not value:
		failures += 1
		printerr("FAIL: ",message)
func frames(n:=4) -> void:
	for i in n: await process_frame
func capture(label: String) -> void:
	await frames()
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path(out+label+".png"))
func click_control(control: Control) -> void:
	# 实际 Viewport 输入派发，不触碰系统鼠标。
	var pt := control.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position=pt
	root.push_input(motion)
	await frames(1)
	for held in [true,false]:
		var event := InputEventMouseButton.new()
		event.button_index=MOUSE_BUTTON_LEFT
		event.pressed=held
		event.position=pt
		root.push_input(event)
		await frames(1)

func check_shop_layout(shop: Control, expected: Rect2, margin: Vector2i) -> void:
	var background: Sprite2D = shop.bg_review.preview
	check((background.global_transform * background.get_rect()).is_equal_approx(expected), "shop counter fits %s" % root.size)
	check(shop.ui_stage.get_global_rect().is_equal_approx(expected), "shop controls align with counter at %s" % root.size)
	var back := camp.subscene_host.find_child("ReturnToCampButton", true, false) as Control
	check(back != null and expected.encloses(back.get_global_rect()), "return button sits inside the shop")
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	for point in [margin, image.get_size() - Vector2i.ONE - margin]:
		check(image.get_pixelv(point).to_html(false) == "120d11", "shop margin covers the camp at %s" % point)

func run() -> void:
	root.size=Vector2i(1280,720)
	camp=load("res://camp/camp_scene.tscn").instantiate()
	root.add_child(camp)
	await frames(8)
	var observer: Sprite2D=camp.get_node("CampWorld/04_ForegroundCliffBlur/MysteryShadowSlot")
	observer.animation_paused=true
	var home:Vector2=observer.home_position
	for spec in [[0.0,"absent"],[19.9,"absent"],[21.0,"arriving"],[24.0,"staying"],[143.9,"staying"],[144.0,"turning"],[146.0,"leaving"],[151.5,"absent"],[171.49,"absent"],[171.5,"arriving"],[175.5,"staying"]]:
		observer.apply_time(spec[0])
		check(observer.phase==spec[1],"observer phase at %s"%spec[0])
	observer.apply_time(24)
	check(observer.position==home,"arrival keeps authored home position")
	# 新版近景按画面下缘裁切，不再以可见鞋脚贴侧视山顶作为标准。
	var bottom:Vector2=observer.to_global(Vector2(75,399))
	check(bottom.y>root.size.y,"lower body stays outside the camera frame")
	var frame_0:int=observer.frame
	observer.apply_time(26)
	check(observer.frame!=frame_0,"breathing frame advances")
	check(camp.get_node("03c_CampLens").z_index==14,"lens below foreground")
	check(camp.get_node("CampWorld/04_ForegroundCliffBlur").z_index==15,"foreground after lens")
	check(camp.ui_stage.z_index==30,"UI after foreground")
	check(camp.ui_stage.get_node_or_null("GuardianBays")==null,"no loadout bays on hub")
	check(camp.ui_stage.get_node_or_null("ScavengerButton")==null,"no standalone redemption on hub")
	check(camp.nav_buttons.size()==5,"five navigation entries")
	for dimensions in [Vector2i(1280,720),Vector2i(800,600),Vector2i(1150,647),Vector2i(1600,1000)]:
		root.size=dimensions
		await frames(5)
		var bounds:=Rect2(Vector2.ZERO,Vector2(dimensions))
		var prev:=Rect2()
		for button in camp.nav_buttons:
			var rect:Rect2=button.get_global_rect()
			check(bounds.encloses(rect),"navigation contained %s/%s"%[dimensions,button.name])
			check(rect.size.y>=44,"minimum target height")
			check(prev.size==Vector2.ZERO or not prev.intersects(rect),"navigation not overlapping")
			prev=rect
		check(not camp.header.get_global_rect().intersects(camp.wallet.get_global_rect()),"header wallet separation")
		await capture("hub-%dx%d"%[dimensions.x,dimensions.y])
	root.size=Vector2i(1280,720)
	await frames()
	await click_control(camp.nav_buttons[0])
	check(camp.current_modal_id=="squad","equipment real input")
	check(camp.bay_widgets.size()==3,"all loadouts moved into equipment")
	await capture("equipment")
	var before:Dictionary=camp.expedition.loadout("ranger_1")
	await click_control(camp.bay_widgets.ranger_1.w_btn)
	check(camp.expedition.loadout("ranger_1").weapon!=before.weapon,"equipment still changes loadout")
	root.size=Vector2i(800,600)
	await capture("equipment-800x600")
	check(camp.bay_hosts.vertical,"narrow equipment stacks")
	camp._close_modal()
	root.size=Vector2i(1280,720)
	await frames()
	camp.nav_buttons[3].grab_focus()
	check(camp.nav_buttons[3].focus_outline.visible,"keyboard focus is visible above button")
	var key:=InputEventAction.new()
	key.action="ui_accept"
	key.pressed=true
	root.push_input(key)
	await frames()
	check(camp.current_modal_id=="catalog","catalog real input")
	await capture("catalog")
	camp._close_modal()
	root.size = Vector2i(800, 600)
	await frames()
	var camp_title := root.title
	await click_control(camp.nav_buttons[1])
	check(camp.active_subscene_kind=="shop","shop real input")
	check(root.size == Vector2i(800, 600) and root.title == camp_title, "entering the shop preserves the game window")
	check(observer.animation_paused,"observer paused behind shop")
	var shop:Control=camp.active_subscene
	await check_shop_layout(shop, Rect2(0, 75, 800, 450), Vector2i(400, 38))
	root.size = Vector2i(1440, 720)
	await frames()
	await check_shop_layout(shop, Rect2(80, 0, 1280, 720), Vector2i(24, 360))
	root.size = Vector2i(1280, 720)
	await frames()
	await click_control(shop.ui_stage.get_node("RedemptionButton"))
	check(camp.current_modal_id=="scavenger" and camp.modal_host.visible,"redemption opens over shop")
	check(camp.modal_host.z_index>camp.subscene_host.z_index,"redemption above shop")
	check(shop.ui_stage.get_node("ReturnToCampButton").focus_mode==Control.FOCUS_NONE,"background return button excluded from modal focus")
	await capture("shop-redemption")
	var redeem_button:Button=null
	for node in camp.modal_host.find_children("*","Button",true,false):
		if node.text=="赎回纹章": redeem_button=node
	check(redeem_button!=null,"redeem action present")
	if redeem_button!=null:
		var old_balance:int=camp.dust_balance_g
		await click_control(redeem_button)
		check(camp.dust_balance_g==old_balance-7,"redemption cost")
		check(shop.balance_g==camp.dust_balance_g,"shop balance synchronized after redemption")
		check(camp.redeemable_crests.is_empty(),"redemption removed entry")
		check(not camp.redeem_crest("crest_common_2") and camp.dust_balance_g==old_balance-7,"duplicate redeem cannot charge twice")
		check(camp.expedition.loadout("ranger_3").crest=="crest_common_2","existing auto-equip preserved")
	camp._close_modal()
	check(camp.active_subscene_kind=="shop","redemption close returns to shop")
	camp.close_subscene()
	check(not observer.animation_paused,"observer resumes on return")
	observer.animation_paused=true
	observer.apply_time(0)
	await capture("observer-absent")
	observer.apply_time(24)
	await capture("observer-present")
	observer.apply_time(26)
	await capture("observer-breath")
	print("Camp foreground UI failures=",failures)
	quit(failures)
