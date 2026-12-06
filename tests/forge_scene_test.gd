extends SceneTree
## 武器锻造界面（res://forge/forge_scene.tscn）功能、经济口径、低储备提醒、逐层返回与营地联动回归测试。
## 支持无头逻辑验证（--headless）、真实 GPU 渲染出图，以及交互审阅（追加 -- --review）。

const FORGE_SCENE := preload("res://forge/forge_scene.tscn")
const CAMP_SCENE := preload("res://camp/camp_scene.tscn")
const ECONOMY := preload("res://economy/prototype.tres")
const BOOK_SKIN := preload("res://forge/forge_book_skin.gd")
const SHOP_GLYPHS := preload("res://runes/glow_study/glyphs-outlined-noglow-alpha.png")
const RUNE_CELLS := {
	"rune_sharp": Vector2i(4,0), "rune_flame": Vector2i(0,0), "rune_value": Vector2i(3,1),
	"rune_tough": Vector2i(6,1), "rune_xi": Vector2i(24,1),
}
const CAMP_PALETTE := preload("res://camp/camp_palette.gd")

var failures := 0
var out_dir := ""


func _init() -> void:
	out_dir = OS.get_environment("FORGE_CAPTURE_DIR")
	if out_dir.is_empty():
		out_dir = ProjectSettings.globalize_path("res://../docs/art/forge")
	if "--motion" in OS.get_cmdline_user_args():
		call_deferred("_motion_review")
	elif "--stones" in OS.get_cmdline_user_args():
		call_deferred("_stone_review")
	elif "--drawer" in OS.get_cmdline_user_args():
		call_deferred("_run_backpack")
	elif "--review" in OS.get_cmdline_user_args():
		call_deferred("_run_review")
	else:
		call_deferred("_run")


func _check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		printerr("FAIL: ", msg)


func _frames(n: int = 4) -> void:
	for _i in n:
		await process_frame


func _is_headless() -> bool:
	return DisplayServer.get_name() == "headless"


func _capture(filename: String, settle_frames := 5) -> void:
	if _is_headless():
		return
	DirAccess.make_dir_recursive_absolute(out_dir)
	await _frames(settle_frames)
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if img != null:
		img.save_png(out_dir.path_join(filename))


func _text_contrast(foreground: Color, background: Color) -> float:
	var a := foreground.srgb_to_linear().get_luminance()
	var b := background.srgb_to_linear().get_luminance()
	return (maxf(a, b) + 0.05) / (minf(a, b) + 0.05)

func _check_visual_palette(forge: Control) -> void:
	var folio := Image.load_from_file(ProjectSettings.globalize_path(BOOK_SKIN.WORKBOOK.resource_path))
	var controls := Image.load_from_file(ProjectSettings.globalize_path(BOOK_SKIN.CONTROLS.resource_path))
	var paper := folio.get_pixel(100, 140)
	var recipe := folio.get_pixel(360, 160)
	var selection := controls.get_pixelv(BOOK_SKIN.region(&"entry", &"selected").position + Vector2i(32, 12))
	_check(paper.is_equal_approx(CAMP_PALETTE.TEXT_SECONDARY), "the loose sheet carries the camp paper color")
	_check(forge.slips_frame.texture == BOOK_SKIN.PAPER_BACK and forge.cover_frame.texture == BOOK_SKIN.WORKBOOK and forge.slips_frame.region_rect != forge.cover_frame.region_rect, "independent loose paper and bound recipe artwork")
	_check(not forge.loose_papers.get_global_rect().intersects(forge.recipe_cover.get_global_rect()) and forge.loose_papers.size.y < forge.recipe_cover.size.y*0.9, "separate silhouettes with one taller recipe book")
	_check(controls.get_size() == Vector2i(BOOK_SKIN.COLUMNS.size(), BOOK_SKIN.ROWS.size()) * BOOK_SKIN.CELL, "all control UV cells are present")
	for component in [forge.top_back_btn, forge.find_child("UpgradeAction_weapon_sword_damage", true, false), forge.find_child("OpenBuyCoinButton", true, false)]:
		var painted: StyleBoxTexture = component._face_panel.get_theme_stylebox("panel")
		_check(painted.texture == BOOK_SKIN.CONTROLS and painted.region_rect.position.y == BOOK_SKIN.region(component.skin_family).position.y, "the action reads its own painted material")
	for chosen in [false,true]:
		for side in [false,true]:
			_check(BOOK_SKIN.index_tab(chosen,side).atlas==BOOK_SKIN.WORKBOOK,"both flat indices use the paper master")
	for tab in [forge.weapon_tabs,forge.note_switch]:
		_check(tab.get_parent()==forge.front_paper.get_parent() and tab.get_index()>forge.loose_papers.get_index() and tab.get_index()<forge.front_paper.get_index(),"paper tab physically sandwiched between rear stock and front sheet")
	var tab_face := folio.get_pixel(15,270)
	var title: Label = forge.heading_content.get_child(0).get_child(0)
	var confirm: Control = forge.find_child("UpgradeAction_weapon_sword_damage", true, false)
	var action_text: Label = confirm.get_content_root().get_node("Caption")
	_check(confirm.face_color.is_equal_approx(CAMP_PALETTE.HERO_BORDER), "primary action uses the camp expedition ochre")
	for pair in [[Color("#30382f"), tab_face], [title.get_theme_color("font_color"), recipe], [forge.MUTED, recipe], [forge.MUTED, selection], [forge.AQUA, recipe], [action_text.get_theme_color("font_color"), confirm.face_color]]:
		_check(_text_contrast(pair[0], pair[1]) >= 4.5, "contrast of %s on %s" % [pair[0], pair[1]])
	_check(forge.forge_bg.grade.material == forge.forge_bg.optics, "camp lens renders inside the furnace viewport")

func _sample_frame(point: Vector2) -> float:
	if _is_headless():
		return 0.0
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image().get_pixelv(Vector2i(point)).get_luminance()

func _click_control(ctrl: Control) -> void:
	var pt := ctrl.get_global_rect().get_center()
	if not _is_headless():
		root.warp_mouse(pt)
		await _frames(2)
	_point(pt, root.get_mouse_position())
	await _frames(1)
	_mouse(pt, true)
	await _frames(5)
	_mouse(pt, false)
	await _frames(1)


func _point(point: Vector2, previous: Vector2, held := false) -> void:
	var event := InputEventMouseMotion.new()
	event.position = point
	event.global_position = point
	event.relative = point - previous
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if held else 0
	root.push_input(event, true)

func _mouse(point: Vector2, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.position = point
	event.global_position = point
	event.button_index = MOUSE_BUTTON_LEFT
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	event.pressed = down
	root.push_input(event, true)

func _dwell(point: Vector2, seconds: float) -> void:
	var elapsed := 0.0
	while elapsed < seconds:
		_point(point, point)
		await process_frame
		elapsed += root.get_process_delta_time()

func _check_weapon_ink(forge: Control, item: Control) -> void:
	var art: TextureRect = item.art
	var atlas: AtlasTexture = art.texture
	var source := Image.load_from_file(ProjectSettings.globalize_path(atlas.atlas.resource_path)).get_region(Rect2i(atlas.region))
	var tex_size := Vector2(source.get_size())
	var scale_px := minf(art.size.x / tex_size.x, art.size.y / tex_size.y)
	var origin := (art.size - tex_size * scale_px) * 0.5
	var to_view := art.get_global_transform()
	var top := INF
	var bottom := -INF
	for y in source.get_height():
		for x in source.get_width():
			if source.get_pixel(x, y).a > 0.1:
				var p := to_view * (origin + (Vector2(x, y) + Vector2(0.5, 0.5)) * scale_px)
				top = minf(top, p.y)
				bottom = maxf(bottom, p.y)
	var bounds: Rect2 = item.get_global_rect()
	_check(top >= bounds.position.y and bottom <= bounds.end.y and bottom < forge.diagram_title.get_global_rect().position.y,"weapon glyph stays inside its index and above the paper title")

func _accept_key(down: bool, echo := false) -> void:
	var key := InputEventKey.new()
	key.keycode = KEY_ENTER
	key.pressed = down
	key.echo = echo
	root.push_input(key, true)
	await _frames(2)

func _check_action_surface(forge: Control) -> void:
	var confirm: Control = forge.find_child("UpgradeAction_weapon_sword_damage", true, false)
	var point := confirm.get_global_rect().get_center()
	var outside := Vector2(2, 2)
	_point(point, outside)
	await _frames(2)
	_check(confirm._face_panel.get_theme_stylebox("panel").region_rect == Rect2(BOOK_SKIN.region(&"brass", &"hover")), "the brass face changes to its hover color")
	_mouse(point, true)
	await _frames(5)
	_check(confirm._face_panel.get_theme_stylebox("panel").region_rect == Rect2(BOOK_SKIN.region(&"brass", &"pressed")), "held brass uses its depressed UV")
	_point(outside, point, true)
	_mouse(outside, false)
	await _frames(2)
	_check(forge.state.coins == 2, "releasing the brass button off its face cancels the payment")
	confirm.grab_focus()
	_check(confirm.focus_outline.visible and confirm.focus_outline.get_theme_stylebox("panel").region_rect == Rect2(BOOK_SKIN.region(&"focus")), "keyboard focus displays the painted corners")
	await _accept_key(true)
	await _accept_key(true, true)
	_check(forge.state.coins == 2 and confirm._face_panel.get_theme_stylebox("panel").region_rect == Rect2(BOOK_SKIN.region(&"brass", &"pressed")), "holding and repeating Enter depresses the button without paying")
	var buy := forge.find_child("OpenBuyCoinButton", true, false) as Control
	buy.grab_focus()
	var secondary_focus: StyleBoxTexture = buy.focus_outline.get_theme_stylebox("panel")
	_check(secondary_focus.region_rect == Rect2(BOOK_SKIN.region(&"focus", &"selected")), "dark buttons use a pale symmetric keyboard focus")
	await _accept_key(false)
	_check(forge.state.coins == 2 and forge.active_modal.is_empty(), "transferring focus cancels the held payment")
	await _accept_key(true)
	_check(forge.active_modal.is_empty(), "buy dialog waits for release")
	await _accept_key(false)
	_check(forge.active_modal == "buy_coin" and forge.state.coins == 2, "only releasing Enter opens the coin quote")
	await _escape()

func _check_item_input(forge: Control) -> void:
	var sword = forge.find_child("WeaponTab_weapon_sword",true,false)
	var bow = forge.find_child("WeaponTab_weapon_bow",true,false)
	var rect: Rect2 = bow.get_global_rect()
	var before: Rect2 = bow.art.get_global_rect()
	var old_uv: Rect2 = bow.tab_paper.texture.region
	var outside := Vector2(3,3)
	_point(rect.get_center(),outside)
	await _dwell(rect.get_center(),0.30)
	_mouse(rect.get_center(),true)
	await _frames(5)
	_check(not forge.item_hint.visible and bow.art.get_global_rect().is_equal_approx(before) and bow.tab_paper.texture.region==old_uv and forge.selected_weapon_id=="weapon_sword","hovering and holding the index adds no highlight, motion, tooltip or purchase")
	_point(outside,rect.get_center(),true)
	_mouse(outside,false)
	await _frames(3)
	_check(forge.selected_weapon_id=="weapon_sword","release outside cancels the index selection")
	await _click_control(bow)
	_check(forge.selected_weapon_id=="weapon_bow" and bow.art.get_global_rect().is_equal_approx(before) and bow.tab_paper.texture.region==BOOK_SKIN.index_tab(true).region and not bow.underline.visible,"release switches only the tab color and the selected weapon")
	sword.grab_focus()
	for down in [true,false]:
		var key := InputEventKey.new()
		key.keycode = KEY_SPACE
		key.pressed = down
		root.push_input(key)
		await _frames(5 if down else 1)
	_check(forge.selected_weapon_id=="weapon_sword","space selects the focused weapon")
	sword.release_focus()
	_point(outside,outside)
	await _check_drawn_marks(forge)
	await _click_named(forge,"WeaponRuneSlotBtn_1")
	await create_timer(0.26).timeout
	var uid: String = forge.state.rune_inventory[0].uid
	var rune: Button = forge.find_child("BackpackRune_"+uid,true,false)
	var center := rune.get_global_rect().get_center()
	_point(center,outside)
	_mouse(center,true)
	await _frames(5)
	_check(rune.button_pressed and forge.selected_inventory_uid.is_empty(), "holding a backpack rune waits for a release or drag")
	_mouse(center,false)
	await _frames(3)
	_check(forge.current_view=="rune" and forge.selected_rune_slot==1 and forge.selected_inventory_uid==uid and forge.state.dust_g==24,"a cell click previews its instance at the selected socket without spending")
	await _click_control(sword)
	_check(forge.current_view=="upgrade" and not forge.drawer.opened,"weapon index closes the backpack and returns to upgrades")
	var effects_button: Button = forge.find_child("OwnedWeaponsSummaryTab",true,false)
	var effects_rect := effects_button.get_global_rect()
	await _click_control(effects_button)
	_check(forge.current_view=="record" and forge.selected_weapon_id=="weapon_sword","owned weapon description remains accessible")
	await _frames(3)
	var return_button: Button = forge.find_child("OwnedWeaponUpgrade",true,false)
	_check(is_equal_approx(return_button.get_global_rect().end.x, effects_rect.end.x) and return_button.text == "<" and return_button.size.y >= 44, "the same page corner returns to upgrades with the larger back glyph")
	await _capture("23-weapon-effects.png")
	await _click_control(return_button)
	_check(forge.current_view=="upgrade" and forge.selected_weapon_id=="weapon_sword", "the return arrow reopens the same weapon")
	_point(outside,outside)

func _check_drawn_marks(forge: Control) -> void:
	var slot = forge.find_child("WeaponRuneSlotBtn_0",true,false)
	var row = forge.find_child("OptRow_rune_0",true,false)
	var mark: TextureRect = row.get_parent().find_child("RuneStone",true,false)
	var sharp: Texture2D = BOOK_SKIN.RUNE_STONES["rune_sharp"]
	_check(slot.art.texture == sharp and mark.texture == sharp and mark.material.shader == BOOK_SKIN.SHOP_RUNE_GLOW and slot.art.material == mark.material and is_zero_approx(mark.rotation), "the socket and upgrade row share the shop stone and glow")
	_check(not slot.empty_slot.visible and forge.socket_items[1].empty_slot.visible, "a filled socket shows the crystal silhouette and an empty socket shows its mount")
	for id: String in RUNE_CELLS:
		var source := Image.load_from_file(ProjectSettings.globalize_path(BOOK_SKIN.RUNE_STONES[id].resource_path))
		_check(source.get_size() == Vector2i(48,48) and Rect2i(1,1,46,46).encloses(source.get_used_rect()), "the whole faceted stone fits its native frame: " + id)
		_check(_inscription_errors(source, Rect2(Vector2.ZERO,source.get_size()), id, 3) == 0, "all 24 by 24 frontal inscription pixels agree with the original stone: " + id)
	if _is_headless(): return
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	var raw := Image.load_from_file(ProjectSettings.globalize_path(BOOK_SKIN.INK_ART.resource_path))
	var blade := raw.get_region(Rect2i(BOOK_SKIN.glyph(&"weapon_sword").region))
	var mismatch := 0
	var sword = forge.find_child("WeaponTab_weapon_sword",true,false)
	for icon: TextureRect in [sword.art,forge.heading_content.find_child("AttackIcon",true,false)]:
		var bounds := icon.get_global_rect()
		for y in 16:
			for x in 16:
				if blade.get_pixel(x,y).a==0: continue
				var p := bounds.position + (Vector2(x,y)+Vector2(0.5,0.5))*bounds.size/16.0
				var q := bounds.position + (Vector2(15-y,15-x)+Vector2(0.5,0.5))*bounds.size/16.0
				if frame.get_pixelv(Vector2i(p)).to_rgba32()!=frame.get_pixelv(Vector2i(q)).to_rgba32(): mismatch+=1
	_check(mismatch==0,"tab and attack statistic retain diagonal color symmetry in the actual framebuffer")
	_check(_inscription_errors(frame, mark.get_global_rect(), "rune_sharp") == 0, "the sharpened weapon row shows the stone's upright 8 by 8 inscription in the framebuffer")
	await _check_paper_beside_sockets(forge)

func _check_paper_beside_sockets(forge: Control) -> void:
	if _is_headless():
		return
	await RenderingServer.frame_post_draw
	var with_sockets := root.get_texture().get_image()
	var strips: Array[Rect2i] = []
	for slot in forge.socket_items:
		var face: TextureRect = slot.art if slot.art.visible else slot.empty_slot
		var bounds := Rect2i(face.get_global_rect())
		var gap := maxi(2, bounds.size.x / 16)
		var width := maxi(6, bounds.size.x / 4)
		for x in [bounds.position.x - gap - width, bounds.end.x + gap]:
			strips.append(Rect2i(x, bounds.position.y + bounds.size.y / 4, width, bounds.size.y / 2))
	var normal_color: Color = forge.display_area.modulate
	forge.display_area.modulate.a = 0.0
	await RenderingServer.frame_post_draw
	var paper := root.get_texture().get_image()
	forge.display_area.modulate = normal_color
	for strip in strips:
		_check(with_sockets.get_region(strip).get_data() == paper.get_region(strip).get_data(), "only notebook paper appears beside each socket: " + str(strip))

func _inscription_errors(frame: Image, bounds: Rect2, id: String, samples_per_cell := 1) -> int:
	var atlas := Image.load_from_file(ProjectSettings.globalize_path(SHOP_GLYPHS.resource_path))
	var origin: Vector2i = RUNE_CELLS[id] * 8
	var errors := 0
	var steps := 8 * samples_per_cell
	for y in steps:
		for x in steps:
			var cell := Vector2i(x,y) / samples_per_cell
			var original := atlas.get_pixelv(origin + cell)
			# 刻印占正面图的中间一半。用明亮的浅色核心对照有颜色的深晶面。
			var uv := Vector2(0.25,0.25) + (Vector2(x,y) + Vector2(0.5,0.5)) * (0.5 / steps)
			var color := frame.get_pixelv(Vector2i(bounds.position + uv*bounds.size))
			var lit := minf(color.r, minf(color.g,color.b)) > 0.52
			if lit != (original.a > 0.0 and original.r >= 0.8):
				errors += 1
	return errors

func _check_health_row(forge: Control, upgrade_id: String, expected: String) -> void:
	var button := forge.find_child("OptRow_weapon_" + upgrade_id, true, false) as Button
	_check(is_instance_valid(button), "health option exists for " + upgrade_id)
	if button == null:
		return
	var wrap := button.get_parent()
	var found := false
	for label: Label in wrap.find_children("*", "Label", true, false):
		if label.is_visible_in_tree() and label.text == expected:
			found = true
	_check(found and wrap.find_child("UpgradePreview", true, false) == null, "one visible health line reads " + expected)
	_check(button.accessibility_name.begins_with(expected + "，"), "health choice announces actual values")

## 对照正式帧缓冲与原图的原生外沿。单独比较边框颜色，纸张纹理与行内文字不计入。
func _frame_ink_at(swatch: Image, ink: Color, extent: Vector2i, point: Vector2) -> bool:
	var p := Vector2i(point.floor()).clamp(Vector2i.ZERO, extent - Vector2i.ONE)
	var far := extent - Vector2i.ONE - p
	var x := p.x if p.x < 8 else (63 - far.x if far.x < 8 else 32)
	var y := p.y if p.y < 8 else (23 - far.y if far.y < 8 else 12)
	return swatch.get_pixel(x, y) == ink

func _check_health_frames(forge: Control) -> void:
	var wallet_coin := forge.wallet_card.find_child("CoinIcon",true,false) as TextureRect
	var wallet_dust := forge.wallet_card.find_child("DustIcon",true,false) as TextureRect
	var bow_action := forge.find_child("UpgradeAction_weapon_bow_hp", true, false)
	var payment_coin := bow_action.find_child("CoinIcon", true, false) as TextureRect
	var buy_dust := forge.find_child("OpenBuyCoinButton",true,false).get_node("Price/DustIcon") as TextureRect
	_check(wallet_coin.texture == payment_coin.texture and wallet_dust.texture == buy_dust.texture, "both denominations use the same approved textures in the wallet and prices")
	_check(wallet_coin.size==Vector2(32,32) and payment_coin.size==Vector2(16,16), "wallet and prices use integer multiples of native size")
	if _is_headless():
		return
	await RenderingServer.frame_post_draw
	var icons_frame := root.get_texture().get_image()
	var currency_errors := 0
	for pair in [[wallet_coin,Color("#344331")], [wallet_dust,Color("#344331")], [payment_coin,CAMP_PALETTE.HERO_BORDER], [buy_dust,Color("#344331")]]:
		var icon: TextureRect = pair[0]
		var glyph := Image.load_from_file(ProjectSettings.globalize_path(icon.texture.resource_path))
		var bounds := icon.get_global_rect()
		for y in 16:
			for x in 16:
				var from_art := glyph.get_pixel(x,y)
				var expected: Color = from_art if from_art.a > 0 else pair[1]
				var at := bounds.position + (Vector2(x,y)+Vector2(0.5,0.5))*bounds.size/16
				if icons_frame.get_pixelv(Vector2i(at)) != expected:
					currency_errors += 1
	_check(currency_errors == 0, "wallet and prices keep all native currency pixels and transparent gaps")
	print("Currency pixels checked=1024 errors=", currency_errors)
	var art := Image.load_from_file(ProjectSettings.globalize_path(BOOK_SKIN.CONTROLS.resource_path))
	var swatch := art.get_region(BOOK_SKIN.region(&"entry",&"selected"))
	var ink := swatch.get_pixel(0,12)
	var sizes := [Vector2i(800,540), Vector2i(800,600), Vector2i(1150,647), Vector2i(1600,1000), Vector2i(1280,720)]
	if DisplayServer.screen_get_usable_rect().size.x >= 2560 and DisplayServer.screen_get_usable_rect().size.y >= 1440:
		sizes.push_front(Vector2i(2560,1440))
	for viewport_size: Vector2i in sizes:
		root.size = viewport_size
		_point(Vector2(2,2),Vector2.ZERO)
		await _frames(6)
		var row: Button = forge.find_child("OptRow_weapon_bow_hp",true,false)
		var record: Button = forge.find_child("OwnedWeaponsSummaryTab",true,false)
		var title: Label = forge.heading_content.get_child(0).get_child(0)
		_check(title.get_global_rect().end.x <= record.get_global_rect().position.x and record.icon.region == BOOK_SKIN.navigation_arrow(true).region, "the effect link clears the weapon title at %s" % viewport_size)
		var screen := row.get_viewport_transform() * row.get_global_transform()
		var logical := Vector2i(row.size)
		var bounds := screen * Rect2(Vector2.ZERO, row.size)
		var area := Rect2i(bounds.position.floor(), bounds.end.ceil() - bounds.position.floor())
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		var errors := 0
		for y in area.size.y:
			for x in area.size.x:
				var pixel := area.position + Vector2i(x,y)
				var sample_at := (Vector2(pixel) + Vector2(0.5,0.5) - screen.origin) / screen.get_scale()
				var local := Vector2i(sample_at.floor())
				var u := local.x
				var v := local.y
				if not Rect2i(Vector2i.ZERO, logical).has_point(local): continue
				var dx := mini(u,logical.x-1-u)
				var dy := mini(v,logical.y-1-v)
				if mini(dx,dy) >= 5:
					continue
				var actual := image.get_pixelv(pixel) == ink
				if _frame_ink_at(swatch, ink, logical, sample_at) == actual: continue
				# 非整数缩放时，像素中心恰在两纹素交界，最近邻可取任一侧。
				var tie := 0.0001
				var matches_neighbor := false
				for offset: Vector2 in [Vector2(-tie,-tie),Vector2(tie,-tie),Vector2(-tie,tie),Vector2(tie,tie)]:
					if _frame_ink_at(swatch, ink, logical, sample_at + offset) == actual:
						matches_neighbor = true
						break
				if not matches_neighbor:
					errors += 1
		_check(errors==0,"actual selected life frame differs from the mirrored native edge at %s in %d pixels" % [viewport_size,errors])
		print("Life frame ",viewport_size," screen scale=",screen.get_scale()," border mismatches=",errors)

func _click_named(forge: Control, node_name: String) -> void:
	var control := forge.find_child(node_name, true, false) as Control
	_check(control != null and control.is_visible_in_tree(), "available GUI control " + node_name)
	if control != null:
		if forge.drawer.grid.is_ancestor_of(control):
			await create_timer(0.24).timeout
			forge.drawer.scroll.ensure_control_visible(control)
		if forge.side_scroll.is_ancestor_of(control):
			forge.side_scroll.ensure_control_visible(control)
		await _frames(2)
		await _click_control(control)


func _escape() -> void:
	for pressed in [true, false]:
		var key := InputEventKey.new()
		key.keycode = KEY_ESCAPE
		key.pressed = pressed
		root.push_input(key)
		await _frames(1)


## 使用原生鼠标的按住、越过拖动阈值、移动和松开事件。
func _carry(cell: Control, destination: Vector2, steps := 12) -> void:
	var origin := cell.get_global_rect().get_center()
	if not _is_headless():
		root.warp_mouse(origin)
		await _frames(2)
	_point(origin, root.get_mouse_position())
	await _frames(2)
	_mouse(origin, true)
	await _frames(3)
	var last := origin
	for i in range(1, steps+1):
		var point := origin.lerp(destination, float(i)/steps)
		_point(point, last, true)
		last = point
		await _frames(1)
	_check(root.gui_is_dragging(), "the viewport is carrying the inventory instance before release")

func _put_down(destination: Vector2) -> void:
	_mouse(destination, false)
	await _frames(2)
	_check(not root.gui_is_dragging(), "the pointer release completes the native drag")

func _check_carried_mark(forge: Control, at: Vector2) -> void:
	var ghost: Control = forge.drawer.drag_ghost
	_check(ghost.visible and ghost.get_global_rect().get_center().distance_to(at) <= 2.0, "the carried mark follows the pointer outside the bag at the active pixel scale")
	if not _is_headless():
		await RenderingServer.frame_post_draw
		var stone: Control = ghost.get_node("CarriedStone")
		_check(_inscription_errors(root.get_texture().get_image(), stone.get_viewport_transform() * stone.get_global_rect(), "rune_value") == 0, "all 64 cells of the carried shop stone stay upright and visible beyond the bag")

func _run_backpack() -> void:
	await _check_backpack_drag()
	print("Forge rune backpack failures: ", failures)
	quit(0 if failures == 0 else 1)

func _check_backpack_drag() -> void:
	root.size = Vector2i(1280,720)
	var camp: Control = CAMP_SCENE.instantiate()
	root.add_child(camp)
	await _frames(4)
	await _click_control(camp.ui_stage.get_node("BlacksmithButton"))
	await _frames(6)
	var forge: Control = camp.active_subscene
	var st: ForgeState = forge.state
	var twin := st.add_inventory_rune("rune_value")
	var uid := String(twin.uid)
	var original := String(st.rune_inventory[0].uid)
	_check(forge.upgrade_tab.is_visible_in_tree() and not forge.craft_tab.is_visible_in_tree() and not forge.drawer.visible, "only the upgrade mode tab is visible and the pocket starts closed")
	await _click_named(forge,"WeaponRuneSlotBtn_0")
	await create_timer(0.04).timeout
	_check(forge.drawer.reveal > 0 and forge.drawer.reveal < 1 and forge.drawer.panel.position.y > 0, "the backpack rises through its lower sheet mask")
	await create_timer(0.24).timeout
	_check(forge.find_child("PaidRemoveRuneBtn",true,false) != null and forge.find_child("FreeClearRuneLink",true,false) != null, "one click on an equipped mark shows both removal commands")
	for dims in [Vector2i(800,540), Vector2i(1150,647), Vector2i(2718,1529), Vector2i(1280,720)]:
		root.size = dims
		await _frames(5)
		var pocket: Rect2 = forge.drawer.get_global_rect()
		_check(forge.loose_papers.get_global_rect().encloses(pocket) and not pocket.intersects(forge.rail.get_global_rect()), "the open pocket stays on the loose sheet at %s" % dims)
		for slot in forge.socket_items:
			_check(slot.get_global_rect().end.y <= pocket.position.y, "both drop targets and labels stay above the pocket at %s" % dims)
		var cell: Control = forge.drawer.grid.get_child(0)
		_check(cell.size.x == cell.size.y and forge.drawer.grid.get_child_count() >= forge.drawer.grid.columns*2, "two rows of square backpack cells at %s" % dims)
		for i in forge.drawer.grid.columns * 2:
			var rect: Rect2 = forge.drawer.grid.get_child(i).get_global_rect()
			_check(pocket.encloses(rect.grow(-1)), "all visible cells remain inside the pocket at %s" % dims)
		if dims == Vector2i(2718,1529):
			var sheet_edge: Vector2 = forge.loose_papers.get_global_rect().end - Vector2(6,6)
			await _carry(cell, sheet_edge)
			await _check_carried_mark(forge, sheet_edge)
			await _put_down(sheet_edge)
			_check(st.dust_g == 24 and st.find_inventory_index(original) >= 0, "an off-target drop at double pixel scale returns the carried rune")
	var filled: Control = forge.find_child("BackpackRune_"+uid,true,false)
	var taken: Control = forge.socket_items[0]
	var empty: Control = forge.socket_items[1]
	var rejected: Vector2 = taken.empty_slot.get_global_rect().get_center()
	await _carry(filled,rejected)
	_check(empty.drop_corners.visible and not taken.drop_corners.visible, "drag highlights just the empty compatible socket")
	await _put_down(rejected)
	_check(st.dust_g == 24 and st.find_inventory_index(uid)>=0 and filled.get_node("RuneStone").visible and not empty.drop_corners.visible, "dropping on an occupied socket restores the mark and does not charge")
	var accepted: Vector2 = empty.empty_slot.get_global_rect().get_center()
	await _carry(filled,accepted)
	await _escape()
	_mouse(accepted,false)
	await _frames(2)
	_check(not root.gui_is_dragging() and forge.drawer.opened and st.dust_g == 24 and st.find_inventory_index(uid) >= 0, "Escape cancels a held rune without an install or a closed bag")
	await _carry(filled,accepted)
	_check(forge.selected_rune_slot == 0 and st.get_slot_entry("weapon_sword",1) == null, "dragging targets an unselected socket without committing early")
	await _check_carried_mark(forge, accepted)
	await _put_down(accepted)
	var installed: Variant = st.get_slot_entry("weapon_sword",1)
	_check(installed != null and installed.uid == uid and st.find_inventory_index(original) >= 0 and st.find_inventory_index(uid) < 0, "dropping one of two identical runes equips that precise instance")
	_check(camp.dust_balance_g == 23 and forge.selected_rune_slot == 1 and forge.find_child("PaidRemoveRuneBtn",true,false) != null, "successful drop spends once and opens the new rune actions")
	var imprint := empty.art.get_node_or_null("EquipImprint") as TextureRect
	_check(imprint != null and not taken.art.has_node("EquipImprint"), "only the successfully equipped stone flashes")
	if imprint:
		_check(imprint.texture == empty.art.texture and imprint.get_global_rect().is_equal_approx(empty.art.get_global_rect()), "the gold flash follows the stone's exact alpha mask and bounds")
	await _capture("24-equipped-rune.png",1)
	await _check_paper_beside_sockets(forge)
	await create_timer(0.5).timeout
	_check(not empty.art.has_node("EquipImprint"), "the socket effect finishes cleanly")
	await _click_named(forge,"PaidRemoveRuneBtn")
	_check(st.find_inventory_index(uid) >= 0 and st.dust_g == 22, "the exact removed instance comes back to the backpack")
	forge.set_balance_and_coins(0,2)
	filled = forge.find_child("BackpackRune_"+uid,true,false)
	await _carry(filled,accepted)
	_check(not empty.drop_corners.visible, "a player without sufficient dust has no payable drop target")
	await _put_down(accepted)
	_check(st.find_inventory_index(uid) >= 0 and st.get_slot_entry("weapon_sword",1)==null and not empty.art.has_node("EquipImprint"), "an unaffordable drop leaves inventory and the socket intact")
	st.next_level = st.next_level.duplicate()
	st.next_level.tax_override_g = 10
	forge.set_balance_and_coins(8,2)
	await _carry(filled,accepted)
	await _put_down(accepted)
	_check(forge.active_modal == "low_reserve" and st.dust_g == 8 and not empty.art.has_node("EquipImprint"), "low reserve holds the exact item and the effect until confirmation")
	await _click_named(forge,"ModalCancelButton")
	_check(st.find_inventory_index(uid) >= 0 and st.dust_g == 8 and st.get_slot_entry("weapon_sword",1)==null, "canceling the low-reserve drop returns its original inventory instance")
	await _carry(filled,accepted)
	await _put_down(accepted)
	await _click_named(forge,"ModalContinuePayButton")
	installed = st.get_slot_entry("weapon_sword",1)
	_check(installed != null and installed.uid == uid and st.dust_g == 7 and empty.art.has_node("EquipImprint"), "confirming a deferred drop spends exactly once and plays the equip effect")
	await _click_named(forge,"FreeClearRuneLink")
	await _click_named(forge,"ModalCancelButton")
	_check(st.get_slot_entry("weapon_sword",1) != null, "canceling the clear preserves the equipped rune")
	forge.switch_mode("craft")
	await create_timer(0.2).timeout
	_check(not forge.drawer.visible and forge.current_view == "craft" and forge.find_child("CraftPrimaryButton",true,false) != null, "switching to craft retracts the bag and opens an unlocked blueprint")
	await _click_named(forge,"UpgradeModeTab")
	st.rune_inventory.clear()
	await _click_named(forge,"WeaponRuneSlotBtn_0")
	await create_timer(0.25).timeout
	for cell in forge.drawer.grid.get_children():
		_check(cell.disabled and cell.size.x == cell.size.y, "an empty backpack keeps its grid and has no draggable items")
	await _click_named(forge,"CloseRuneBackpack")
	await create_timer(0.2).timeout
	_check(forge.current_view == "upgrade" and not forge.drawer.visible, "the pocket clasp returns to upgrades on the same weapon")
	camp.queue_free()
	await _frames(4)

## 以固定 24 fps 录下从营地背包拖入空槽、落印和查看拆卸的同一段操作。
func _motion_review() -> void:
	root.size = Vector2i(1280,720)
	var camp: Control = CAMP_SCENE.instantiate()
	root.add_child(camp)
	await _frames(4)
	camp.open_forge()
	var forge: Control = camp.active_subscene
	await _frames(13)
	await _click_named(forge, "WeaponRuneSlotBtn_0")
	await _frames(15)
	var uid := String(forge.state.rune_inventory[1].uid)
	var cell: Control = forge.find_child("BackpackRune_"+uid,true,false)
	var target: Control = forge.socket_items[1]
	var dest: Vector2 = target.empty_slot.get_global_rect().get_center()
	await _carry(cell,dest,28)
	await _frames(4)
	await _put_down(dest)
	_point(Vector2(4,4),dest)
	await _frames(20)
	var installed: Variant = forge.state.get_slot_entry("weapon_sword",1)
	_check(installed != null and installed.uid == uid and forge.state.dust_g == 23, "the recorded drag spends once and equips the chosen instance")
	print("Forge motion failures: ", failures)
	quit(0 if failures == 0 else 1)

func _stone_review() -> void:
	if _is_headless():
		printerr("商店与锻造符石对照需要图形渲染。")
		quit(1)
		return
	root.size = Vector2i(1280,720)
	var shop := preload("res://shop/shop_scene.tscn").instantiate()
	root.add_child(shop)
	await _frames()
	shop.set_process(false)
	var ids: Array[String] = []
	var originals: Array[Image] = []
	var fronts: Array[Image] = []
	for offer: Dictionary in shop.RUNE_POOL:
		ids.append(offer.id)
		shop.offers[0] = offer
		shop._populate_slot_visual(0, false)
		shop.slot_rune_hovered[0] = false
		shop.slot_rune_lift[0] = 0.0
		shop._process(0.0)
		var rune: Node3D = shop.slot_rune_nodes[0]
		rune.set_process(false)
		rune.stone.transform = Transform3D.IDENTITY
		rune.update_materials()
		await _frames(3)
		var host: Control = shop.slot_goods_hosts[0]
		var viewport: SubViewport = shop.slot_rune_viewports[0]
		var display: TextureRect
		for child in host.get_children():
			if child is TextureRect and child.texture == viewport.get_texture():
				display = child
		_check(display != null and display.material.shader == BOOK_SKIN.SHOP_RUNE_GLOW, "the source is the actual shop crystal and glow for " + offer.id)
		originals.append(await _capture_region(display.get_global_rect()))
	shop.queue_free()
	await _frames(2)

	var forge: Control = FORGE_SCENE.instantiate()
	var state := ForgeState.create_default()
	state.setup_inventory(["weapon_sword"], [], ids)
	forge.bind_state(state)
	root.add_child(forge)
	await _frames()
	for i in ids.size():
		var id := ids[i]
		state._set_slot_direct("weapon_sword",0,id,false,0)
		forge.switch_mode("upgrade")
		var upgrade: Button = forge.find_child("OptRow_rune_0", true, false)
		var row_stone: TextureRect = upgrade.get_parent().find_child("RuneStone", true, false)
		_check(row_stone.texture == BOOK_SKIN.RUNE_STONES[id], "the upgrade uses the corresponding front stone for " + id)
		forge.open_rune_assembly(0)
		await create_timer(0.28).timeout
		var socket: TextureRect = forge.socket_items[0].art
		var details: TextureRect = forge.heading_content.find_child("RuneStone",true,false)
		var cell: Control = forge.drawer.grid.get_node("BackpackRune_" + String(state.rune_inventory[i].uid))
		var stone: TextureRect = cell.get_node("RuneStone")
		for surface: TextureRect in [socket, details, stone]:
			_check(surface.texture == BOOK_SKIN.RUNE_STONES[id] and surface.material == BOOK_SKIN.stone_glow and is_zero_approx(surface.get_global_transform().get_rotation()), "front texture, shop lighting and upright orientation for " + id)
		fronts.append(await _capture_region(socket.get_global_rect()))
		await _check_paper_beside_sockets(forge)
		var pointer: Vector2 = forge.socket_items[1].get_global_rect().get_center()
		await _carry(cell,pointer)
		var carried: TextureRect = forge.drawer.drag_ghost.get_node("CarriedStone")
		_check(carried.texture == stone.texture and carried.material == stone.material, "the lifted stone keeps its identity and facets: " + id)
		await RenderingServer.frame_post_draw
		_check(_inscription_errors(root.get_texture().get_image(), carried.get_global_rect(), id) == 0, "the carried inscription matches its original 8 by 8 pixels for " + id)
		await _escape()
		_mouse(pointer,false)
		await _frames(2)
	forge.queue_free()
	await _frames(2)
	var sheet := ColorRect.new()
	sheet.color = Color("#e4d6bb")
	sheet.size = Vector2(700,274)
	root.add_child(sheet)
	for row in 2:
		var top := 39 + row*113
		_stone_caption(sheet, "商店" if row == 0 else "锻造手册", Rect2(5,top,95,96))
		for i in ids.size():
			var x := 106 + i * 118
			if row == 0:
				_stone_caption(sheet, String(preload("res://forge/forge_catalog.gd").get_rune(ids[i]).name), Rect2(x,4,96,30))
			var image := TextureRect.new()
			image.texture = ImageTexture.create_from_image(originals[i] if row == 0 else fronts[i])
			image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			image.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			image.position = Vector2(x,top)
			image.size = Vector2(96,96)
			sheet.add_child(image)
	var proof := await _capture_region(sheet.get_global_rect())
	DirAccess.make_dir_recursive_absolute(out_dir)
	_check(proof.save_png(out_dir.path_join("25-shop-stone-fronts.png")) == OK, "save the shop and forge framebuffer comparison")
	print("Forge shop stone faces failures: ", failures)
	quit(0 if failures == 0 else 1)

func _stone_caption(parent: Control, caption: String, box: Rect2) -> void:
	var label := Label.new()
	label.text = caption
	label.add_theme_font_override("font", preload("res://camp/art/fonts/ark-pixel-12px-proportional-zh_hans.ttf"))
	label.add_theme_font_size_override("font_size", 18)
	label.add_theme_color_override("font_color", Color("#34402f"))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.position = box.position
	label.size = box.size
	parent.add_child(label)

func _capture_region(bounds: Rect2) -> Image:
	await _frames(2)
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image().get_region(Rect2i(bounds.position.round(),bounds.size.round()))

func _run_review() -> void:
	root.title = "营地锻造手册 · 正面符石"
	var usable := DisplayServer.screen_get_usable_rect(root.current_screen)
	var fit := minf((usable.size.x - 40) / 1280.0, (usable.size.y - 84) / 720.0)
	var zoom := minf(2, floorf(fit)) if fit >= 1.0 else fit
	root.size = Vector2i(Vector2(1280, 720) * zoom)
	root.position = usable.position + (usable.size - root.size) / 2
	var camp: Control = CAMP_SCENE.instantiate()
	root.add_child(camp)
	await _frames(3)
	camp.open_forge()
	camp.active_subscene.open_rune_assembly(0)


func _run() -> void:
	await _check_backpack_drag()
	root.size = Vector2i(1280, 720)
	var forge: Control = FORGE_SCENE.instantiate()
	root.add_child(forge)
	await _frames(6)

	var st: ForgeState = forge.state
	_check(st.dust_g == 24 and st.coins == 2, "default resources 24g / 2 coins")
	_check(st.coin_price_g() == ECONOMY.price_g("coin", 1), "coin price matches economy table")
	_check(st.craft_price_g("weapon_hammer") == ECONOMY.price_g("weapon_craft", 1), "craft price matches economy table")
	_check(st.rune_install_cost_g() == ECONOMY.rune_install_g, "rune install cost matches economy table")
	_check(st.rune_remove_cost_g() == ECONOMY.rune_remove_g, "rune remove cost matches economy table")

	# 1. 升级界面初始状态与截图
	_check(forge.current_view == "upgrade", "starts on upgrade view")
	_check(forge.selected_weapon_id == "weapon_sword", "default selected weapon is sword")
	_check_visual_palette(forge)
	await _capture("01-upgrade-view.png")
	_check(forge.find_children("*", "Node3D", true, false).is_empty() and forge.forge_bg.stage.disable_3d, "forge runs entirely in 2D")
	var stage_sprites: Array[Node] = forge.forge_bg.world.find_children("*", "Sprite2D", true, false)
	var has_arch := false
	for sprite: Sprite2D in stage_sprites:
		var texture := sprite.texture as CanvasTexture
		if texture and texture.diffuse_texture:
			var path := texture.diffuse_texture.resource_path
			has_arch = has_arch or path.ends_with("Wall_HearthArch.png")
			_check(not path.contains("shop/background_review/"), "furnace scene excludes shop furniture " + path)
	_check(has_arch and forge.weapon_tabs.get_child_count() == 3 and forge.socket_items.size()==2, "stone hearth, the three owned weapons and both sword sockets on the upgrade page")
	await _check_action_surface(forge)
	await _check_item_input(forge)
	root.size = Vector2i(800, 600)
	await _frames()
	var saved_balance := ForgeState.create_default()
	saved_balance.dust_g = 987654
	saved_balance.coins = 12345
	forge.bind_state(saved_balance)
	await _frames(5)
	var wallet_bounds: Rect2 = forge.wallet_plaque.get_global_rect()
	_check(wallet_bounds.encloses(forge.dust_amount.get_global_rect()) and wallet_bounds.encloses(forge.coin_amount.get_global_rect()) and forge.header.get_global_rect().encloses(wallet_bounds) and not wallet_bounds.intersects(forge.title_plaque.get_global_rect()), "long balances fit beside the stage at compact width")
	forge.bind_state(st)
	await _frames(4)
	_check(not forge.context_label.get_global_rect().intersects(forge.weapon_tabs.get_global_rect()), "tax label fits before the mode tabs at 800 px")
	var buy_button := forge.find_child("OpenBuyCoinButton", true, false) as Control
	_check(forge.page_column.get_global_rect().encloses(buy_button.get_global_rect()) and not forge.side_scroll.is_ancestor_of(buy_button), "payments stay inside the compact page independently of the scroll area")
	var text: Label = buy_button.get_content_root().get_node("Caption")
	var quote: Control = buy_button.get_node("Price")
	_check(text.get_global_rect().end.x <= quote.get_global_rect().position.x and quote.get_global_rect().end.x < buy_button.get_global_rect().end.x, "the action and price each fit their own columns")
	await _capture("08-upgrade-800.png")
	root.size = Vector2i(1280, 720)
	await _frames(8)
	if not _is_headless():
		await RenderingServer.frame_post_draw

	# 2. 直接打开暂时隐藏的制作页，回归图纸和制作流程。
	forge.switch_mode("craft")
	await _click_named(forge,"WeaponTab_weapon_hammer")
	_check(forge.current_view == "craft" and forge.weapon_tabs.get_child_count() == 1, "switched to craft view")
	var plan: Control = forge.find_child("WeaponTab_weapon_hammer", true, false)
	_check(forge.portrait.texture.region == BOOK_SKIN.weapon_plate("weapon_hammer").region and forge.state.dust_g==24,"the hammer index opens its drawing and price without buying")
	for fraction: float in [0.18, 0.82]:
		var target := plan.get_global_rect().position + plan.get_global_rect().size * Vector2(fraction, 0.5)
		_point(target, Vector2(3, 3))
		await _dwell(target, 0.3)
		_check_weapon_ink(forge, plan)
	_point(Vector2(3, 3), plan.get_global_rect().get_center())
	await create_timer(0.3).timeout
	await _capture("02-craft-view.png")
	await _click_named(forge,"UpgradeModeTab")
	await _click_named(forge,"WeaponTab_weapon_sword")
	_check(forge.current_view == "upgrade", "returned to upgrade view")

	# 3. 右侧硬币直接强化，原位撤回后可再升级。
	var sword_action: Control = forge.find_child("UpgradeAction_weapon_sword_damage", true, false)
	var sword_action_rect := sword_action.get_global_rect()
	await _click_control(sword_action)
	_check(st.coins == 1, "upgraded sword_damage for 1 coin")
	_check(not forge.trigger_selected_upgrade() and st.coins == 1 and forge.selected_option_key == "weapon:sword_damage", "a second press cannot pay for the next ability")
	_check(forge.forge_bg.strikes_landed > 0 or forge.coin_amount.digits.get_parsed_text() == "2", "wallet holds its display until hammer contact")
	var deadline := Time.get_ticks_msec() + 2500
	while forge.forge_bg.strikes_landed == 0 and Time.get_ticks_msec() < deadline:
		await process_frame
	_check(forge.forge_bg.strikes_landed >= 1, "upgrade visibly strikes the billet")
	await create_timer(0.08).timeout
	_check(forge.coin_amount.digits.get_parsed_text() == "1" and forge.wallet_card.scale == Vector2.ONE and (DisplayServer.accessibility_should_reduce_animation() or forge.coin_amount.digits.scale.x > 1.0), "hammer contact updates the amount and pulses only its digits")
	await _capture("07-anvil-strike-sparks.png", 0)
	_check(forge.toast.visible and forge.toast.size.y <= 54, "short transaction feedback fits the caption at %s" % forge.toast.size)
	_check(forge.header.get_global_rect().encloses(forge.toast.get_global_rect()) and not forge.toast.get_global_rect().intersects(forge.wallet_card.get_global_rect()), "the transaction receipt fits between the stage and wallet")
	await create_timer(1.0).timeout
	_check(forge.forge_bg.strikes_landed == 3, "all three hammer contacts play")
	_check(st.upgrade_option("weapon_sword", "weapon:sword_damage") == ERR_ALREADY_EXISTS, "duplicate weapon upgrade rejected")
	sword_action = forge.find_child("UpgradeAction_weapon_sword_damage", true, false)
	_check(sword_action.get_global_rect().is_equal_approx(sword_action_rect) and sword_action.find_child("Caption", true, false).text == "撤回", "the coin button becomes Undo in the same place")
	await _click_control(sword_action)
	_check(st.coins == 2 and not st.get_upgrade_option("weapon_sword", "weapon:sword_damage").upgraded, "Undo refunds the coin and clears the weapon upgrade")
	_check(st.revert_upgrade("weapon_sword", "weapon:sword_damage") != OK and st.coins == 2, "a stale Undo cannot refund again")
	await _click_named(forge, "UpgradeAction_weapon_sword_damage")
	_check(st.coins == 1 and st.get_upgrade_option("weapon_sword", "weapon:sword_damage").upgraded, "the reverted enhancement is purchasable again")

	forge.select_upgrade_option("rune:0")
	var up2: bool = forge.trigger_selected_upgrade()
	_check(up2 and st.coins == 0, "upgraded equipped rune_sharp for 1 coin")
	var undo_rune: Control = forge.find_child("UpgradeAction_rune_0", true, false)
	_check(not undo_rune.disabled and undo_rune.find_child("Caption", true, false).text == "撤回", "Undo is available with zero coins")
	var slot0_data: Dictionary = st.get_slot_entry("weapon_sword", 0)
	_check(bool(slot0_data.upgraded) and int(slot0_data.invested_coins) == 1, "slot 0 records invested coin")
	var installed_uid := String(slot0_data.uid)
	await _click_named(forge, "UpgradeAction_rune_0")
	_check(st.coins == 1 and not slot0_data.upgraded and slot0_data.invested_coins == 0 and slot0_data.uid == installed_uid, "Undo refunds a rune enhancement while keeping the same rune installed")
	await _click_named(forge, "UpgradeAction_rune_0")

	forge.select_upgrade_option("weapon:sword_hp")
	_check(not forge.trigger_selected_upgrade() and st.coins == 0, "upgrade blocked when coins == 0")

	# 4. 进入符文界面（已强化锋锐详情 + 空槽 2 装配预览截图）
	await _click_named(forge, "WeaponRuneSlotBtn_0")
	_check(forge.current_view == "rune" and forge.selected_rune_slot == 0 and forge.rune_detail_open, "opened rune assembly focused on slot 0")
	await create_timer(0.25).timeout
	await _capture("03-rune-remove-detail.png")
	_check(forge.coin_amount.digits.get_parsed_text() == "0", "entering a different view shows the current balance immediately")

	var value_uid := String(st.rune_inventory[0].uid)
	await _click_named(forge, "WeaponRuneSlotBtn_1")
	await _click_named(forge, "BackpackRune_" + value_uid)
	_check(forge.selected_rune_slot == 1 and forge.selected_inventory_uid == value_uid and forge.rune_detail_open, "clicking slot and rune selects UID and destination")
	_check(st.dust_g == 24 and st.rune_inventory.size() == 2 and st.get_slot_entry("weapon_sword", 1) == null, "selection previews only; confirmation is required to spend")
	await _capture("04-rune-install-detail.png")

	# 验证 Esc 逐层返回：详情侧框 -> 符文大框 -> 升级界面
	await _escape()
	_check(forge.current_view == "rune" and not forge.rune_detail_open, "first Esc closes rune detail sidebar only")
	await _escape()
	_check(forge.current_view == "upgrade" and forge.selected_weapon_id == "weapon_sword", "second Esc returns to upgrade view on same weapon")

	# 5. 购买强化硬币浮层截图与成交验证（买币不自动强化武器）
	var sample_at: Vector2 = forge.furnace.get_global_rect().get_center()
	var bare_value := await _sample_frame(sample_at)
	await _click_named(forge, "OpenBuyCoinButton")
	_check(forge.active_modal == "buy_coin" and forge.modal_backdrop.visible, "buy coin modal opened")
	await _capture("05-buy-coin-modal.png")
	if not _is_headless():
		var dimmed := await _sample_frame(sample_at)
		_check(not forge.modal_card.get_global_rect().has_point(sample_at) and dimmed < bare_value * 0.75, "modal overlay dims the scene surrounding the dialog")
	var cancel := forge.find_child("ModalCancelButton", true, false) as Control
	var dialog_bottom: float = forge.modal_card.get_global_rect().end.y
	_check(dialog_bottom - cancel.get_global_rect().end.y < 32, "confirmation ends directly below its actions")
	await _click_named(forge, "ModalConfirmBuyCoinButton")
	_check(st.dust_g == 14 and st.coins == 1, "bought 1 coin: dust 24 -> 14, coins 0 -> 1")
	_check(not bool(st.weapon_upgrades["weapon_sword"].get("sword_hp", false)), "buying coin must not auto-upgrade weapon")

	# 6. 制作战锤（14g -> 8g，恰好等于下次税额 10g 的 80% 线，不打断成交）并测试「前往升级」
	forge.switch_mode("craft")
	forge.select_blueprint("weapon_hammer")
	await _click_named(forge, "CraftPrimaryButton")
	_check(st.dust_g == 8 and st.owned_weapons.has("weapon_hammer"), "crafted warhammer: dust 14 -> 8")
	_check(st.craft_weapon("weapon_hammer") == ERR_ALREADY_EXISTS, "duplicate weapon crafting rejected")
	await _click_named(forge, "CraftPrimaryButton")
	_check(forge.current_view == "upgrade" and forge.selected_weapon_id == "weapon_hammer", "go-to-upgrade jumps to newly crafted warhammer")
	_check(st.get_slots("weapon_hammer").size() == 1, "warhammer uses 1 rune slot from catalog")

	# 7. 拆卸已强化锋锐触发低储备提醒（8g -> 7g < 8g）：先取消不扣费，再继续成交并验证退回 1 枚硬币
	forge.select_weapon("weapon_sword")
	forge.open_rune_assembly(0)
	var immediate_rm: bool = forge.trigger_remove_rune_paid()
	_check(not immediate_rm and forge.active_modal == "low_reserve", "dust 8 -> 7 (<80% of 10g tax) opens low-reserve warning")
	await _capture("06-low-reserve-modal.png")
	await _click_named(forge, "ModalCancelButton")
	_check(st.dust_g == 8 and st.get_slot_entry("weapon_sword", 0) != null and not st.warned_this_visit, "canceling low-reserve warning keeps resources untouched")

	await _click_named(forge, "PaidRemoveRuneBtn")
	await _click_named(forge, "ModalContinuePayButton")
	_check(st.dust_g == 7 and st.coins == 2 and st.warned_this_visit, "confirming paid removal deducts 1g, refunds 1 coin (1 -> 2), marks warned")
	_check(st.get_slot_entry("weapon_sword", 0) == null and st.rune_inventory.size() == 3, "removed rune returned to inventory")

	# 8. 本次回营已提醒过一次，再次消费粉尘（装配符文 7g -> 6g）不再重复打断；同时验证已占用槽位禁止覆盖与免费清除
	forge.select_rune_slot(0)
	forge.select_inventory_rune(String(st.rune_inventory[0].uid))
	await _click_named(forge, "ConfirmInstallRuneBtn")
	_check(forge.active_modal == "" and st.dust_g == 6, "second low-reserve spend in same visit proceeds without duplicate modal")

	# 选中已占用的槽位 0 再选库存符文，禁止直接覆盖
	forge.select_rune_slot(0)
	forge.select_inventory_rune(String(st.rune_inventory[0].uid))
	_check(not forge.trigger_install_rune(), "occupied slot refuses direct overwrite")

	# 免费永久清除槽位 0 上的符文（0g，库存数量不增加）
	var inv_count_before: int = st.rune_inventory.size()
	forge.select_rune_slot(0)
	await _click_named(forge, "FreeClearRuneLink")
	_check(forge.active_modal == "clear_rune", "free clear opens confirmation modal")
	var clear_button: Control = forge.find_child("ModalConfirmClearButton", true, false)
	_check(clear_button.skin_family == &"wax", "permanent destruction uses its wax seal")
	await _capture("15-clear-rune.png")
	await _click_named(forge, "ModalConfirmClearButton")
	_check(st.get_slot_entry("weapon_sword", 0) == null and st.dust_g == 6 and st.rune_inventory.size() == inv_count_before, "free clear permanently removes rune at 0g")

	# 9. 多分辨率自适应包含检查
	for dims in [Vector2i(1280, 720), Vector2i(1150, 647), Vector2i(800, 600), Vector2i(800, 540), Vector2i(1600, 1000)]:
		root.size = dims
		await _frames(3)
		var win_rect := Rect2(Vector2.ZERO, Vector2(dims))
		var stage_rect: Rect2 = forge.ui_stage.get_global_rect()
		var drawable := root.get_visible_rect()
		_check(((forge.get_viewport_transform() * drawable).size - win_rect.size).abs().length() <= 1.5, "drawable matches requested %s: %s" % [dims, drawable])
		_check(stage_rect.is_equal_approx(drawable), "responsive UI fills drawable %s: %s vs %s" % [dims, stage_rect, drawable])
		for surface in [forge.header, forge.drawer, forge.rail, forge.workshop]:
			_check(drawable.encloses(surface.get_global_rect().grow(-1)), "visible %s in %s" % [surface.name, dims])
		_check(not forge.loose_papers.get_global_rect().intersects(forge.rail.get_global_rect()), "an open gap separates the loose sheets and single cover at %s" % [dims])
		_check(forge.weapon_tabs.get_global_rect().position.y < forge.loose_papers.get_global_rect().position.y and not forge.weapon_tabs.get_global_rect().intersects(forge.rail.get_global_rect()), "weapon index above the left paper at %s" % [dims])
		_check(forge.portrait.size.x / 64.0 == floorf(forge.portrait.size.x/64.0) and forge.portrait.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST,"integer weapon display at %s" % [dims])
		for hit: Control in forge.item_layer.get_children():
			if not hit.visible: continue
			_check(forge.display_area.get_global_rect().encloses(hit.get_global_rect().grow(-1)), "item input visible in %s" % [dims])
		_check(not forge.context_label.get_global_rect().intersects(forge.wallet_card.get_global_rect()), "stage and currency remain separate")

	root.size = Vector2i(800, 600)
	forge.switch_mode("upgrade")
	await _frames(4)
	_check(forge.weapon_tabs.get_child_count() == 4, "four owned weapons fit the compact index")
	for id in st.owned_weapons:
		await _click_named(forge, "WeaponTab_" + id)
		_check(forge.selected_weapon_id == id, "each compact weapon can be selected " + id)
	forge.select_weapon("weapon_sword")
	forge.open_rune_assembly(0)
	for i in 15:
		st.add_inventory_rune("rune_flame")
	forge.refresh_ui()
	var last_uid := String(st.rune_inventory.back().uid)
	await _click_named(forge, "BackpackRune_" + last_uid)
	_check(forge.drawer.scroll.scroll_vertical > 0 and forge.selected_inventory_uid == last_uid, "scrolling the grid selects the exact last copy of a repeated rune")
	await _capture("09-inventory-800.png")
	var install := forge.find_child("ConfirmInstallRuneBtn", true, false) as Control
	var fixed_rect := install.get_global_rect()
	forge.side_scroll.scroll_vertical = 10000
	await _frames(3)
	_check(fixed_rect.is_equal_approx(install.get_global_rect()) and forge.page_column.get_global_rect().encloses(fixed_rect), "the rune price and confirmation stay on the page while reading")

	root.size = Vector2i(800, 540)
	var full_page := ForgeState.create_default()
	_check(full_page.install_rune("weapon_sword", 1, full_page.rune_inventory[0].uid, true) == OK, "fill both sword sockets for the compact page")
	forge.bind_state(full_page)
	forge.switch_mode("upgrade")
	forge.select_weapon("weapon_sword")
	await _frames(4)
	var pay: Control = forge.find_child("OpenBuyCoinButton", true, false)
	var pay_at := pay.get_global_rect()
	var page_top: Rect2 = forge.detail_heading.get_global_rect()
	for i in 4:
		for down in [true, false]:
			var wheel := InputEventMouseButton.new()
			wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
			wheel.pressed = down
			wheel.position = forge.side_scroll.get_global_rect().get_center()
			wheel.global_position = wheel.position
			root.push_input(wheel, true)
		await _frames(2)
	var last_recipe: Control = forge.find_child("OptRow_rune_1", true, false)
	_check(last_recipe != null and forge.side_scroll.get_global_rect().encloses(last_recipe.get_global_rect().grow(-1)) and pay_at.is_equal_approx(pay.get_global_rect()) and page_top.is_equal_approx(forge.detail_heading.get_global_rect()), "the fourth recipe is readable after scrolling without moving the heading or the payment")
	await _click_named(forge, "WeaponTab_weapon_bow")
	_check(forge.selected_weapon_id == "weapon_bow" and forge.side_scroll.scroll_vertical == 0, "choosing another weapon returns its description to the top")
	forge.select_weapon("weapon_sword")
	forge.select_upgrade_option("rune:0")
	forge.trigger_selected_upgrade()
	forge.open_rune_assembly(0)
	await _click_named(forge, "PaidRemoveRuneBtn")
	_check(forge.toast.visible and forge.header.get_global_rect().encloses(forge.toast.get_global_rect()) and not forge.wallet_card.get_global_rect().intersects(forge.toast.get_global_rect()) and not forge.context_label.get_global_rect().intersects(forge.toast.get_global_rect()), "the refund receipt wraps inside the compact header")

	var empty_state := ForgeState.create_default()
	empty_state.setup_inventory([], ["weapon_hammer"], [])
	forge.bind_state(empty_state)
	_check(forge.current_view == "upgrade" and forge.weapon_tabs.get_child_count() == 0 and forge.find_child("CraftPrimaryButton", true, false) == null, "a blueprint-only inventory opens upgrades without exposing crafting")
	_check(forge.selected_weapon_id.is_empty() and not forge.trigger_selected_upgrade(), "an empty weapon list cannot consume an upgrade coin")
	empty_state.setup_inventory([], [], [])
	forge.switch_mode("craft")
	_check(forge.find_child("CraftPrimaryButton", true, false) == null and forge.item_layer.get_child_count() == 0, "empty blueprint and weapon lists display without a purchase action")

	forge.queue_free()
	await _frames(3)

	# 10. 正式营地场景联动验证（锻造炉按钮切入子场景、数据双向同步、制作不自动装备角色、返回营地）
	root.size = Vector2i(1280, 720)
	var camp: Control = CAMP_SCENE.instantiate()
	root.add_child(camp)
	await _frames(6)
	camp.day_cycle.set_hour(7.5)
	await _capture("00-camp.png")

	var forge_entry: Control = camp.ui_stage.get_node("BlacksmithButton")
	if not _is_headless():
		root.warp_mouse(forge_entry.get_global_rect().get_center())
		await _frames(3)
	await _click_control(forge_entry)
	_check(camp.active_subscene_kind == "forge" and camp.subscene_host.visible, "clicking camp BlacksmithButton opens forge subscene")
	var camp_forge: Control = camp.active_subscene
	if camp_forge == null:
		quit(1)
		return
	var camp_grade: ShaderMaterial = camp.get_node("03c_CampLens/Grade").material
	_check(camp_grade != camp_forge.forge_bg.optics and camp_grade.shader == camp_forge.forge_bg.optics.shader, "forge uses an independent instance of the camp lens")
	_check(camp_grade.get_shader_parameter("ambient_color").is_equal_approx(camp_forge.forge_bg.optics.get_shader_parameter("ambient_color")), "morning forge uses the camp's light at entry")
	await _capture("11-camp-entry.png")
	_check(camp_forge.state == camp.forge_state, "camp and forge share the same inventory instance")
	_check(camp_forge.current_view == "upgrade" and not camp_forge.craft_tab.is_visible_in_tree(), "the camp entry opens upgrades with the crafting tab hidden")
	_check_health_row(camp_forge, "sword_hp", "生命值 3 → 5")
	await _click_named(camp_forge, "WeaponTab_weapon_bow")
	_check(camp_forge.selected_weapon_id == "weapon_bow", "camp index displays the longbow")
	_check_health_row(camp_forge, "bow_hp", "生命值 3 → 4")
	_check(camp.forge_state.compute_weapon_combat_profile("weapon_bow").hero_max_health == 3, "reading an upgrade preview leaves the bow at three health")
	await _check_health_frames(camp_forge)
	await _capture("17-bow.png")
	camp_forge.switch_mode("craft")
	await _click_named(camp_forge, "WeaponTab_weapon_hammer")
	_check(camp_forge.selected_blueprint_id == "weapon_hammer", "camp index displays the warhammer blueprint")
	await _capture("18-hammer.png")
	camp_forge.trigger_craft_or_go_upgrade()
	_check(camp.dust_balance_g == 18 and camp.owned_weapons.has("weapon_hammer"), "crafting in forge syncs camp dust and owned_weapons")
	for cid in camp.character_ids:
		_check(camp.expedition.loadout(cid).get("weapon", null) != "weapon_hammer", "crafted warhammer is not auto-equipped onto any hero")

	await _click_named(camp_forge, "CraftPrimaryButton")
	_check_health_row(camp_forge, "hammer_hp", "生命值 4 → 5")
	await _click_named(camp_forge, "WeaponTab_weapon_bow")
	var coins_before: int = camp.forge_state.coins
	await _click_named(camp_forge, "UpgradeAction_weapon_bow_hp")
	_check_health_row(camp_forge, "bow_hp", "生命值 4")
	_check(camp.forge_state.coins == coins_before - 1 and camp.forge_state.compute_weapon_combat_profile("weapon_bow").hero_max_health == 4, "paid health matches the displayed preview in camp")
	await _capture("21-bow-hp-upgraded.png")
	await _click_control(camp_forge.top_back_btn)
	_check(not camp.subscene_host.visible and camp.ui_stage.visible, "clicking < 返回营地 closes forge subscene and restores camp UI")

	camp.day_cycle.set_hour(22.5)
	var night_ambient: Color = camp_grade.get_shader_parameter("ambient_color")
	camp.open_forge()
	await _frames(3)
	var night_forge: Control = camp.active_subscene
	_check(night_ambient.is_equal_approx(night_forge.forge_bg.optics.get_shader_parameter("ambient_color")), "night camp light reaches the furnace")
	_check(night_forge.forge_bg.optics.get_shader_parameter("hearth_falloff") == night_forge.forge_bg.hearth_light.texture, "the forge projects its own hearth falloff")
	_check(night_forge.slips_frame.texture == BOOK_SKIN.PAPER_BACK and night_forge.loose_papers.modulate == Color.WHITE, "night preserves the paper and text colors")
	await _capture("12-night-forge.png")
	await _click_named(night_forge, "WeaponTab_weapon_bow")
	await _click_named(night_forge, "UpgradeAction_weapon_bow_hp")
	_check_health_row(night_forge, "bow_hp", "生命值 3 → 4")
	_check(camp.upgrade_coins == coins_before and camp.forge_state.compute_weapon_combat_profile("weapon_bow").hero_max_health == 3, "reopening the forge still allows Undo and restores the camp balance and combat attribute")
	await _click_control(night_forge.top_back_btn)

	# 11. 锻造强化与符文效果真实打通出征及战斗结算验证（采集器保护、锋锐满血增伤、逆转拉动、天空纹章空中类型、价值出售加成）
	var fstate: ForgeState = camp.forge_state
	fstate.coins = 5
	fstate.dust_g = 30
	_check(fstate.upgrade_option("weapon_staff", "weapon:staff_damage") == OK, "upgrade staff damage")
	_check(fstate.upgrade_option("weapon_staff", "weapon:staff_safe_collector") == OK, "upgrade staff collector protection")
	var tough_entry := fstate.add_inventory_rune("rune_tough")
	_check(fstate.install_rune("weapon_bow", 0, String(tough_entry.uid), true) == OK, "install rune_tough on bow")
	var val_entry := fstate.add_inventory_rune("rune_value")
	_check(fstate.install_rune("weapon_hammer", 0, String(val_entry.uid), true) == OK, "install rune_value on hammer")
	_check(fstate.weapon_resale_value_g("weapon_hammer") == ECONOMY.resale_g(ECONOMY.price_g("weapon_craft", 1)) + 1, "rune_value adds +1g to weapon resale value")

	camp._sync_from_forge_state()
	camp._refresh_all()
	var dep_err: Error = camp.attempt_depart()
	await _frames(4)
	_check(dep_err == OK and camp.active_subscene_kind == "battle", "depart into battle with forged loadouts")

	var battle: Control = camp.active_subscene
	var b_ui = battle.get_node("AttackInteraction")
	var b_roster = b_ui.roster
	var b_world = battle.view.get_child(0)
	var b_state = b_world.state

	var player_units: Array[Node2D] = []
	for u: Node2D in b_roster.records:
		if b_roster.records[u].kind == "player":
			player_units.append(u)
	_check(player_units.size() >= 1, "battle has player unit")
	if player_units.size() >= 1:
		var u0_rec: Dictionary = b_roster.records[player_units[0]]
		_check(u0_rec.weapon == "weapon_staff" and int(u0_rec.attack_power) == 2, "forged staff attack_power=2 applied in battle")
		_check(bool(u0_rec.get("forge_modifiers", {}).get("safe_collector", false)), "staff collector protection applied in battle")

		# 验证法杖「攻击不伤害水晶采集器」在真实战斗结算中保护 (5,6) 采集器不被摧毁
		b_state.set_cell(Vector2i(5, 6), {"surface": "plain", "collector": true, "terrain_health": 1, "collector_state": "working"})
		b_ui.combat.resolve("weapon_staff", Vector2i(5, 3), Vector2i(5, 6), int(u0_rec.attack_power), {}, u0_rec.get("forge_modifiers", {}))
		_check(b_state.terrain_health(Vector2i(5, 6)) == 1 and b_state.get_cell(Vector2i(5, 6)).get("collector_state", "") == "working", "safe_collector prevents staff from destroying crystal collector")

		# 验证「逆转」符文将推动改为向自身方向拉动 1 格，以及「锋锐」基础满血 +1 伤害
		var goblin: Node2D = b_ui.enemy
		if goblin != null:
			var BoardScript = load("res://battle/board/board_state.gd")
			b_state.set_cell(Vector2i(2, 3), {"surface": "plain"})
			b_state.set_cell(Vector2i(3, 3), {"surface": "plain"})
			goblin.position = BoardScript.to_world(Vector2(3, 3))
			var g_rec: Dictionary = b_roster.records[goblin]
			g_rec.max_health = 4
			g_rec.health = 4
			b_ui.combat.resolve("weapon_bow", Vector2i(1, 3), Vector2i(3, 3), 1, {}, {"pull_instead_of_push": true, "sharp_full_hp_bonus": 1})
			_check(BoardScript.from_world(goblin.position) == Vector2i(2, 3), "rune_tough pulls enemy from (3,3) toward attacker at (2,3)")
			_check(int(g_rec.health) == 2, "rune_sharp base bonus deals 1+1=2 damage to full-HP target")

	if player_units.size() >= 2:
		var u1_rec: Dictionary = b_roster.records[player_units[1]]
		_check(String(u1_rec.unit_type) == "空中", "crest_sky_1 grants airborne unit_type in battle")

	camp.close_subscene()
	camp.queue_free()
	await _frames(2)
	print("Forge scene test failures: %d" % failures)
	quit(failures)
