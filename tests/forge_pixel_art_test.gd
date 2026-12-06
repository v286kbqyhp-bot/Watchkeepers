extends SceneTree
## 直接检查正式 PNG 的原生像素；不依赖 Pixelorama 绘制脚本的中间结果。
const BOOK := preload("res://forge/forge_book_skin.gd")
const WEAPONS := [&"weapon_sword", &"weapon_bow", &"weapon_staff", &"weapon_hammer"]
const EDGE := Color("#30382f")
const CARDINAL := [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
var failures := 0
var records: Array[Dictionary] = []

func _init() -> void:
	call_deferred("run")

func expect(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)

func run() -> void:
	var art := Image.load_from_file(ProjectSettings.globalize_path(BOOK.INK_ART.resource_path))
	var used := {}
	for id in WEAPONS:
		check_sprite(art, Rect2i(BOOK.weapon_plate(id).region), "plate_"+String(id), "vertical" if id in [&"weapon_sword",&"weapon_staff"] else "", used)
	for i in BOOK.GLYPHS.size():
		var id: StringName = BOOK.GLYPHS[i]
		var axis := ""
		if id in [&"weapon_sword",&"attack",&"weapon_staff"]: axis = "diagonal"
		elif id in [&"life",&"coin",&"rim",&"rune"]: axis = "vertical"
		check_sprite(art,Rect2i(i*18+1,134,16,16),"glyph_"+String(id),axis,used)
	var controls := Image.load_from_file(ProjectSettings.globalize_path(BOOK.CONTROLS.resource_path))
	var frame_report := check_control_art(controls)
	var coin_icon := BOOK.glyph(&"coin")
	var coin := Image.load_from_file(ProjectSettings.globalize_path(coin_icon.atlas.resource_path)).get_region(Rect2i(coin_icon.region))
	var source_sheet := Image.load_from_file(ProjectSettings.globalize_path("res://../art-library/sources/2d/ui/greatdocbrown-coins/coins-chests-etc-2-0.png"))
	var gold_face := source_sheet.get_region(Rect2i(16, 16, 16, 16))
	coin.convert(Image.FORMAT_RGBA8)
	gold_face.convert(Image.FORMAT_RGBA8)
	expect(coin.get_data() == gold_face.get_data(), "the runtime coin matches the selected solid gold front")
	var sword := art.get_region(Rect2i(BOOK.glyph(&"weapon_sword").region))
	var attack := art.get_region(Rect2i(91,134,16,16))
	expect(sword.get_data()==attack.get_data(),"both editable small sword glyphs must be pixel-identical")
	expect(BOOK.glyph(&"attack").region==BOOK.glyph(&"weapon_sword").region,"every runtime small sword samples one UV")
	var staff := art.get_region(Rect2i(BOOK.glyph(&"weapon_staff").region))
	expect(Rect2i(1,1,14,14).encloses(staff.get_used_rect()), "the diagonal staff clears all four sides of its tab")
	expect(staff.get_pixel(11,4) == Color("#88709b") and staff.get_pixel(4,11) == Color("#765738"), "the staff has its crystal at the upper right and its grip at the lower left")
	var book := Image.load_from_file(ProjectSettings.globalize_path(BOOK.WORKBOOK.resource_path))
	for side in [false,true]:
		var neutral := book.get_region(Rect2i(BOOK.index_tab(false,side).region))
		var selected := book.get_region(Rect2i(BOOK.index_tab(true,side).region))
		var tones := [{},{}]
		var shape_diff := 0
		for y in neutral.get_height():
			for x in neutral.get_width():
				var left := neutral.get_pixel(x,y)
				var right := selected.get_pixel(x,y)
				if left.a!=right.a: shape_diff+=1
				if left.a>0: tones[0][left.to_rgba32()]=true
				if right.a>0: tones[1][right.to_rgba32()]=true
		expect(shape_diff==0 and tones[0].size()==1 and tones[1].size()==1 and tones[0]!=tones[1],"paper tab must change only its single fill color")
	var outside := 0
	for y in art.get_height():
		for x in art.get_width():
			if art.get_pixel(x,y).a > 0 and not used.has(Vector2i(x,y)): outside += 1
	expect(outside == 0, "Ink in atlas gutters: %d" % outside)
	var target := OS.get_environment("FORGE_PIXEL_REPORT")
	if not target.is_empty():
		var file := FileAccess.open(target,FileAccess.WRITE)
		file.store_string(JSON.stringify({"png_sha256":FileAccess.get_sha256(ProjectSettings.globalize_path(BOOK.INK_ART.resource_path)),"sprites":records,"controls_sha256":FileAccess.get_sha256(ProjectSettings.globalize_path(BOOK.CONTROLS.resource_path)),"frames":frame_report,"outside_cells":outside,"failures":failures},"  ")+"\n")
	print("Forge pixel art failures=",failures," | sprites=",records.size()," | gutter pixels=",outside)
	quit(1 if failures else 0)

func check_sprite(art: Image, rect: Rect2i, id: String, axis: String, used: Dictionary) -> void:
	var mask := {}
	var partial := 0
	for y in rect.size.y:
		for x in rect.size.x:
			var pos := Vector2i(x,y)
			var color := art.get_pixelv(rect.position+pos)
			if color.a > 0.0:
				mask[pos] = true
				used[rect.position+pos] = true
				if color.a < 1.0: partial += 1
	expect(not mask.is_empty(),id+" is empty")
	var missed := 0
	var thick := 0
	var border := EDGE
	if id.ends_with("weapon_bow"): border = Color("#433328")
	elif id.ends_with("weapon_hammer"): border = Color("#373737")
	elif id == "glyph_coin": border = Color("#674c2d")
	elif id == "glyph_dust": border = Color("#354d4b")
	elif id == "glyph_move": border = Color("#3b302b")
	var green_cast := 0
	var tinted_iron := 0
	var mirror_diff := 0
	var color_diff := 0
	var mirror_colors := id in ["glyph_weapon_sword", "glyph_attack"]
	for pos: Vector2i in mask:
		var boundary := false
		for offset: Vector2i in CARDINAL:
			if not mask.has(pos+offset):
				boundary = true
				break
		var color := art.get_pixelv(rect.position+pos)
		var dark := color.to_rgba32()==border.to_rgba32()
		if id.ends_with("weapon_bow") or id.ends_with("weapon_hammer"):
			if color.g8>color.r8 or color.b8>color.g8: green_cast+=1
		var iron_face := (id=="plate_weapon_hammer" and pos.y<=35) or (id=="glyph_weapon_hammer" and pos.x-pos.y>=2)
		if iron_face and (color.r8!=color.g8 or color.b8!=color.g8): tinted_iron+=1
		if boundary and not dark: missed += 1
		if dark and not boundary: thick += 1
		if axis != "":
			var paired := Vector2i(rect.size.x-1-pos.x,pos.y)
			if axis == "diagonal": paired = Vector2i(rect.size.x-1-pos.y,rect.size.y-1-pos.x)
			if not mask.has(paired): mirror_diff += 1
			if mirror_colors and art.get_pixelv(rect.position+pos) != art.get_pixelv(rect.position+paired): color_diff += 1
	var pending := mask.duplicate()
	var components := 0
	while not pending.is_empty():
		components += 1
		var start: Vector2i = pending.keys()[0]
		var stack: Array[Vector2i] = [start]
		pending.erase(start)
		while not stack.is_empty():
			var at: Vector2i = stack.pop_back()
			for y in range(-1,2):
				for x in range(-1,2):
					var next := at+Vector2i(x,y)
					if pending.erase(next): stack.append(next)
	expect(green_cast==0 and tinted_iron==0,"%s material color violations: wood %d, iron %d" % [id,green_cast,tinted_iron])
	if id == "glyph_move":
		var boot := BOOK.glyph(&"move")
		var source := Image.load_from_file(ProjectSettings.globalize_path(BOOK.MOVEMENT_BOOT.resource_path))
		source.convert(Image.FORMAT_RGBA8)
		expect(boot.atlas == BOOK.MOVEMENT_BOOT and art.get_region(rect).get_data() == source.get_data(), "The forge and battle use the same selected boot, including its original edging")
	else:
		expect(thick==0 and missed==0,"%s outline: %d interior ink, %d missing edge" % [id,thick,missed])
	expect(components==1 and partial==0,"%s: %d components, %d partially transparent pixels" % [id,components,partial])
	expect(mirror_diff==0 and color_diff==0,"%s %s mirror: %d unmatched shape, %d unmatched RGBA" % [id,axis,mirror_diff,color_diff])
	records.append({"id":id,"ink_pixels":mask.size(),"missing_edge":missed,"extra_edge":thick,"components":components,"wood_color_errors":green_cast,"tinted_iron_pixels":tinted_iron,"partial_alpha":partial,"axis":axis,"mirror_unpaired":mirror_diff if axis!="" else -1,"mirror_rgba_unpaired":color_diff if mirror_colors else -1})

func check_control_art(art: Image) -> Dictionary:
	var mismatches := 0
	var wrong_rim := 0
	var frames := 0
	for family in [&"brass", &"leather", &"clasp", &"wax", &"annotation", &"entry", &"banner", &"receipt", &"focus"]:
		for state in BOOK.COLUMNS:
			var frame := art.get_region(BOOK.region(family,state))
			var rim := frame.get_pixel(0,frame.get_height()/2)
			for y in frame.get_height():
				for x in frame.get_width():
					var c := frame.get_pixel(x,y)
					if c != frame.get_pixel(frame.get_width()-1-x,y) or c != frame.get_pixel(x,frame.get_height()-1-y):
						mismatches += 1
					if family == &"focus" or rim.a == 0 or c.a == 0:
						continue
					var on_edge := false
					for step: Vector2i in CARDINAL:
						var adj := Vector2i(x,y) + step
						if not Rect2i(Vector2i.ZERO,frame.get_size()).has_point(adj) or frame.get_pixelv(adj).a == 0:
							on_edge = true
							break
					if (c == rim) != on_edge:
						wrong_rim += 1
			frames += 1
	var back := art.get_region(Rect2i(BOOK.navigation_arrow(false).region))
	var forward := art.get_region(Rect2i(BOOK.navigation_arrow(true).region))
	back.flip_x()
	expect(back.get_data()==forward.get_data(),"the actual back and forward arrows mirror in color and shape")
	expect(mismatches==0 and wrong_rim==0, "control frame mirror and single-pixel edge errors: %d / %d" % [mismatches,wrong_rim])
	return {"states":frames,"rgba_mirror_errors":mismatches,"rim_errors":wrong_rim}
