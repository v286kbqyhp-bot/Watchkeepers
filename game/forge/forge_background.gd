class_name ForgeBackground
extends Node2D
## 锻造台使用与商店相同的 2D 像素光照。炉火、受力面和可点击的盒子都定位在同一套原生像素坐标中。

const NATIVE := Vector2i(420, 300)
const SHOP := "res://shop/background_review"
const SPRITES := "res://forge/art/sprites"
const SURFACE := preload("res://shop/background_review/surface.gdshader")
const FLAME := preload("res://camp/camp_organic_fire.gdshader")
const CHALK := preload("res://forge/blueprint_chalk.gdshader")
const COUNTER_LAYOUT := preload("res://shop/background_review/counter/manifest.json")
const BOX_LAYOUT := preload("res://shop/background_review/box/manifest.json")
const STONE_FLOOR := preload("res://battle/art/terrain/ground/stone.png")
const PIT := preload("res://camp/art/props/camp_stone_firepit_eyelevel.png")
const PIT_RIM := preload("res://camp/art/props/camp_stone_firepit_front_rim.png")

const BENCH_X := 130
const BOX_X := [34, 155]
const BOX_Y := [49, 116]
const BILLET := Vector2(95, 205)
const WEAPON_ANGLES := {"weapon_sword": 9.0, "weapon_bow": 9.0, "weapon_staff": 18.0, "weapon_hammer": 16.0}

var stage := SubViewport.new()
var world := Node2D.new()
var display := Sprite2D.new()
var bench := Node2D.new()
var stand: Sprite2D
var weapon := Sprite2D.new()
var blueprint := Node2D.new()
var boxes: Array[Node2D] = []
var hammer := Node2D.new()
var billet := Sprite2D.new()
var sparks := Node2D.new()
var hearth_light: PointLight2D
var metal: ShaderMaterial
var chalk := ShaderMaterial.new()
var materials := {}
var textures := {}
var current_weapon_id := ""
var is_blueprint_mode := false
var strike_time := 1.0
var strikes_landed := 0
var _sparks: Array[Dictionary] = []
var _pop_tween: Tween
var _time := 0.0

func _ready() -> void:
	stage.name = "Workshop2D"
	stage.disable_3d = true
	stage.transparent_bg = false
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	stage.size = NATIVE
	add_child(stage)
	world.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	stage.add_child(world)
	var ambient := CanvasModulate.new()
	ambient.color = Color("#918998")
	world.add_child(ambient)

	_build_room()
	_build_hearth()
	_build_anvil()
	_build_bench()
	hearth_light = _light(Vector2(85, 150), 352, Color("#ffc28c"), 1.45, 1 | 2)
	_light(Vector2(226, 140), 680, Color("#ffe2c2"), 0.88, 4)
	_light(Vector2(265, 42), 520, Color("#f1e9df"), 1.03, 8)
	display.centered = false
	display.texture = stage.get_texture()
	display.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(display)

## 扩展墙面和地面以占满可用区域。窄窗裁掉两侧外围布景，保留两格符文盒。
func fit_to_area(area: Vector2) -> void:
	if not is_node_ready() or area.x < 1.0 or area.y < 1.0:
		return
	var zoom := clampf(area.y / 350.0, area.x / float(NATIVE.x), area.x / 348.0)
	stage.size = Vector2i((area / zoom).ceil())
	world.position = ((Vector2(stage.size - NATIVE)) * Vector2(0.84, 0.46)).round()
	display.scale = Vector2.ONE * zoom

func _surface(key: String, exposure: float, tint: Color, metalness := 0.0) -> ShaderMaterial:
	if materials.has(key):
		return materials[key]
	var mat := ShaderMaterial.new()
	mat.shader = SURFACE
	mat.set_shader_parameter("exposure", exposure)
	mat.set_shader_parameter("albedo_tint", Vector3(tint.r, tint.g, tint.b))
	mat.set_shader_parameter("normal_strength", 0.90)
	mat.set_shader_parameter("material_kind", 2 if metalness > 0.05 else 0)
	mat.set_shader_parameter("band_blend", 0.74)
	mat.set_shader_parameter("wrap_amount", 0.18)
	mat.set_shader_parameter("specular_strength", metalness)
	mat.set_shader_parameter("specular_threshold", 0.90)
	mat.set_shader_parameter("outline_strength", 0.42)
	mat.set_shader_parameter("crease_strength", 0.24)
	materials[key] = mat
	return mat

func _texture(base: String, id: String) -> CanvasTexture:
	var path := base.path_join(id)
	if not textures.has(path):
		var tex := CanvasTexture.new()
		tex.diffuse_texture = load(path + ".png")
		tex.normal_texture = load(path + "_normal.png")
		tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		textures[path] = tex
	return textures[path]

func _prop(parent: Node2D, id: String, at: Vector2, mat: Material, mask: int, base := SPRITES) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.name = id
	sprite.centered = false
	sprite.position = at
	sprite.texture = _texture(base, id)
	sprite.material = mat
	sprite.light_mask = mask
	parent.add_child(sprite)
	return sprite

func _build_room() -> void:
	var wall_mat := _surface("rear masonry", 0.59, Color("#948d9e"))
	for x in range(-116, 540, 116):
		for y in [-155, -10, 135]:
			var stone := _prop(world, "Wall_Brick", Vector2(x, y), wall_mat, 1)
			stone.region_enabled = true
			stone.region_rect = Rect2(4, 26, 116, 145)

	var floor_sprite := Sprite2D.new()
	floor_sprite.name = "Paving"
	floor_sprite.centered = false
	floor_sprite.texture = STONE_FLOOR
	floor_sprite.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	floor_sprite.region_enabled = true
	floor_sprite.region_rect = Rect2(0, 0, 1536, 1280)
	floor_sprite.position = Vector2(-160, 187)
	floor_sprite.scale = Vector2(0.64, 0.26)
	floor_sprite.modulate = Color("#6f6671")
	floor_sprite.light_mask = 1
	world.add_child(floor_sprite)

	var timber := _surface("rear timber", 0.64, Color("#a29aaa"))
	_prop(world, "WideShelf", Vector2(152, -12), timber, 1, SHOP + "/sprites")
	var tool_wood := _surface("rack", 0.79, Color("#d2b9ae"))
	var tool_iron := _surface("tools", 0.85, Color("#ccc6c7"), 0.06)
	_prop(world, "Peg_Rack", Vector2(161, 28), tool_wood, 1)
	_prop(world, "Axe_Bronze", Vector2(171, 35), tool_iron, 1)
	_prop(world, "Bucket_Metal", Vector2(32, 243), tool_iron, 2)

func _build_hearth() -> void:
	# 炉口和前沿用原拱石及同一石墙的截面。火焰位于石圈的后沿和前沿之间。
	var inner := _prop(world, "Wall_Brick", Vector2(19, 33), _surface("firebox", 0.37, Color("#986d61")), 1)
	inner.region_enabled = true
	inner.region_rect = Rect2(4, 25, 114, 148)
	inner.scale = Vector2(1.18, 0.92)
	var arch_mat := _surface("hearth masonry", 0.85, Color("#c2abb0"))
	var arch := _prop(world, "Wall_HearthArch", Vector2(7, 12), arch_mat, 1)
	arch.scale = Vector2(1.19, 0.84)
	var sill := _prop(world, "Wall_Brick", Vector2(9, 157), arch_mat, 1)
	sill.region_enabled = true
	sill.region_rect = Rect2(3, 107, 118, 67)
	sill.scale = Vector2(1.30, 0.50)

	var fire := Node2D.new()
	fire.name = "HearthFire"
	fire.position = Vector2(85, 159)
	fire.scale = Vector2(2.50, 2.50)
	world.add_child(fire)
	var fuel := Sprite2D.new()
	fuel.texture = PIT
	fuel.scale = Vector2.ONE * 0.56
	fuel.offset = Vector2(0, -9)
	var baked := CanvasItemMaterial.new()
	baked.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	fuel.material = baked
	fire.add_child(fuel)
	var noise := FastNoiseLite.new()
	noise.seed = 42
	noise.frequency = 0.055
	var field := NoiseTexture2D.new()
	field.width = 64
	field.height = 64
	field.seamless = true
	field.noise = noise
	for spec in [Vector3(24, 27, 0), Vector3(18, 20, 2.4)]:
		var flame := ColorRect.new()
		flame.size = Vector2(spec.x, spec.y)
		flame.position = Vector2(-spec.x / 2.0, -spec.y - 4)
		flame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var mat := ShaderMaterial.new()
		mat.shader = FLAME
		mat.set_shader_parameter("noise_texture", field)
		mat.set_shader_parameter("pixel_grid", flame.size)
		mat.set_shader_parameter("phase", spec.z)
		flame.material = mat
		fire.add_child(flame)
	var rim := fuel.duplicate() as Sprite2D
	rim.texture = PIT_RIM
	fire.add_child(rim)

func _build_anvil() -> void:
	metal = _surface("steel", 0.99, Color("#e1dce6"), 0.19)
	var wheel := _prop(world, "Whetstone", Vector2(7, 175), _surface("grindstone", 0.87, Color("#d1c6c0"), 0.04), 2)
	wheel.scale = Vector2.ONE * 0.70
	var shadow := Polygon2D.new()
	var points := PackedVector2Array()
	for i in 20:
		var a := TAU * i / 20.0
		points.append(Vector2(cos(a) * 30.0, sin(a) * 6.0))
	shadow.polygon = points
	shadow.position = Vector2(95, 278)
	shadow.color = Color("#2f272581")
	world.add_child(shadow)
	_prop(world, "Anvil_Log", Vector2(65, 200), metal, 2)
	billet.texture = preload("res://forge/art/sprites/Hot_Blade.png")
	billet.position = BILLET
	billet.scale = Vector2(2.4, 1.0)
	billet.self_modulate = Color("#ff9859")
	var unlit := CanvasItemMaterial.new()
	unlit.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	billet.material = unlit
	world.add_child(billet)
	hammer.position = BILLET + Vector2(22, -4)
	world.add_child(hammer)
	var head := _prop(hammer, "Forge_Hammer", Vector2(-28, -9), metal, 2)
	head.scale = Vector2.ONE * 1.6
	sparks.material = unlit
	sparks.draw.connect(_draw_sparks)
	world.add_child(sparks)

func _build_bench() -> void:
	bench.position = Vector2(BENCH_X, 151)
	world.add_child(bench)
	for layer: Dictionary in COUNTER_LAYOUT.data.layers:
		if float(layer.visible_layer_index) >= 0:
			var back: bool = layer.key in ["lower_floor", "back_panel"]
			var material := _surface("cabinet interior", 0.75, Color("#cdb7b6")) if back else _surface("walnut", 1.03, Color("#f1d8c1"), 0.04)
			_add_shop_part(bench, "counter", layer, material)
	stand = _prop(bench, "WeaponStand", Vector2(81, -40), _surface("weapon rack", 0.91, Color("#e3ccc0")), 4)
	stand.scale = Vector2(1.96, 1.18)
	var coins := _prop(bench, "Coin_Pile", Vector2(26, 15), metal, 4)
	coins.scale = Vector2.ONE * 0.86
	# 货币堆底在台面 y=29..38 内。架脚和图纸下缘同样以此台面为基准。
	blueprint.name = "Blueprint"
	blueprint.position = Vector2(162, -22)
	blueprint.draw.connect(_draw_blueprint)
	blueprint.material = CanvasItemMaterial.new()
	blueprint.material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	bench.add_child(blueprint)
	chalk.shader = CHALK
	weapon.name = "Weapon"
	weapon.position = Vector2(160, -21)
	weapon.light_mask = 8
	bench.add_child(weapon)
	for row in 2:
		for col in 2:
			var box := Node2D.new()
			box.position = Vector2(BOX_X[col], BOX_Y[row])
			bench.add_child(box)
			for layer: Dictionary in BOX_LAYOUT.data.layers:
				if float(layer.visible_layer_index) < 0:
					continue
				var velvet := String(layer.key).ends_with("_pad")
				var material := _surface("velvet", 0.96, Color("#e6c1c7")) if velvet else _surface("case", 0.98, Color("#dfc6b5"), 0.04)
				_add_shop_part(box, "box", layer, material)
			boxes.append(box)

func _add_shop_part(parent: Node2D, kind: String, layer: Dictionary, mat: ShaderMaterial) -> void:
	var folder := SHOP.path_join(kind)
	var key := folder.path_join(layer.layer)
	if not textures.has(key):
		var tex := CanvasTexture.new()
		tex.diffuse_texture = load(key)
		tex.normal_texture = load(folder.path_join(layer.normal))
		tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		textures[key] = tex
	var sprite := Sprite2D.new()
	sprite.name = layer.key
	sprite.centered = false
	sprite.light_mask = 4
	sprite.texture = textures[key]
	sprite.material = mat
	parent.add_child(sprite)

func get_box_center(row: int, col: int) -> Vector2:
	var box := boxes[row * 2 + col]
	return (world.position + bench.position + box.position + Vector2(64, 43)) * display.scale

func set_workbench_box_layout(mode: String, top_count: int, inventory_count: int) -> void:
	bench.position.y = 99 if mode == "rune" else 151
	for row in 2:
		for col in 2:
			boxes[row * 2 + col].visible = col < (top_count if row == 0 else inventory_count)

func _draw_blueprint() -> void:
	var rect := Rect2(-100, -53, 200, 106)
	blueprint.draw_rect(rect, Color("#34515b"))
	for x in range(-96, 100, 12):
		blueprint.draw_line(Vector2(x, -50), Vector2(x, 50), Color("#7d9da22c"))
	for y in range(-48, 53, 12):
		blueprint.draw_line(Vector2(-97, y), Vector2(97, y), Color("#7d9da22c"))

func set_hero_weapon(id: String, is_plan: bool, animate: bool = false) -> void:
	weapon.visible = WEAPON_ANGLES.has(id)
	blueprint.visible = weapon.visible and is_plan
	stand.visible = not blueprint.visible
	if not weapon.visible or (current_weapon_id == id and is_blueprint_mode == is_plan):
		return
	current_weapon_id = id
	is_blueprint_mode = is_plan
	var sprite_id := "Weapon_" + id.trim_prefix("weapon_")
	var tex := _texture(SPRITES, sprite_id)
	weapon.position = Vector2(161, -22)
	if is_plan:
		chalk.set_shader_parameter("normal_tex", tex.normal_texture)
		weapon.texture = tex.diffuse_texture
		weapon.material = chalk
		weapon.rotation = 0.0
	else:
		weapon.texture = tex
		weapon.material = _surface("blade", 1.06, Color("#d3e2f3"), 0.24) if id == "weapon_sword" else metal
		weapon.rotation_degrees = float(WEAPON_ANGLES[id])
	if animate:
		trigger_weapon_pop(0.12)

func trigger_weapon_pop(strength := 0.15) -> void:
	if _pop_tween:
		_pop_tween.kill()
	weapon.scale = Vector2.ONE * (1.0 + strength * 0.20)
	_pop_tween = create_tween()
	_pop_tween.tween_property(weapon, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _light(at: Vector2, diameter: int, tint: Color, power: float, mask: int) -> PointLight2D:
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0, 0.40, 1])
	grad.colors = PackedColorArray([Color.WHITE, Color("#b3b3b3"), Color.BLACK])
	var field := GradientTexture2D.new()
	field.fill = GradientTexture2D.FILL_RADIAL
	field.fill_from = Vector2(0.5, 0.5)
	field.fill_to = Vector2(0.5, 1)
	field.width = diameter
	field.height = diameter
	field.gradient = grad
	var light := PointLight2D.new()
	light.position = at
	light.texture = field
	light.height = diameter * 0.42
	light.energy = power
	light.color = tint
	light.range_item_cull_mask = mask
	world.add_child(light)
	return light

func play_forge_strike() -> void:
	strike_time = 0.0
	strikes_landed = 0

func _process(delta: float) -> void:
	_time += delta
	var flash := 0.0
	if strike_time < 0.9:
		strike_time += delta
		var swings := minf(strike_time / 0.3, 3.0)
		var phase := fmod(swings, 1.0)
		hammer.rotation = sin(PI * clampf(phase / 0.78, 0, 1)) * 0.94
		var impacts := mini(3, maxi(0, floori(swings - 0.78) + 1))
		while strikes_landed < impacts:
			strikes_landed += 1
			for i in 14:
				var velocity := Vector2.from_angle(randf_range(-2.85, -0.30)) * randf_range(28, 78)
				_sparks.append({"position": BILLET, "velocity": velocity, "life": randf_range(0.18, 0.40)})
		if impacts > 0:
			flash = maxf(0, 1.0 - fmod(swings - 0.78, 1.0) * 5.0)
	billet.self_modulate = Color("#ff9859").lerp(Color("#fff3ba"), flash)
	hearth_light.energy = 1.45 + 0.07 * sin(_time * 3.1) + flash * 0.22
	for i in range(_sparks.size() - 1, -1, -1):
		var particle := _sparks[i]
		particle.life -= delta
		if particle.life <= 0:
			_sparks.remove_at(i)
		else:
			particle.velocity.y += delta * 170.0
			particle.position += particle.velocity * delta
	sparks.queue_redraw()

func _draw_sparks() -> void:
	for p in _sparks:
		sparks.draw_rect(Rect2((p.position as Vector2).round(), Vector2(2, 1)), Color("#ffbe71"))
