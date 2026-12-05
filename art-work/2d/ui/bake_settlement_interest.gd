extends SceneTree
## 给结算纸取一帧原金币堆的金属受光图。以原图尺寸渲染，透明轮廓和像素位置不变。
## godot --path game --script ../art-work/2d/ui/bake_settlement_interest.gd
const PIGMENT := preload("res://forge/art/sprites/Coin_Pile.png")
const NORMAL := preload("res://forge/art/sprites/Coin_Pile_normal.png")
const SURFACE := preload("res://shop/background_review/surface.gdshader")
const ShopMaterials := preload("res://shop/background_review/review.gd")
const OUTPUT := "res://battle/art/settlement/interest-coins.png"

func _initialize() -> void:
	bake.call_deferred()

func bake() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("金币堆取帧需要图形渲染。")
		quit(1)
		return
	var viewport := SubViewport.new()
	viewport.size = PIGMENT.get_size()
	viewport.world_2d = World2D.new()
	viewport.transparent_bg = true
	viewport.use_hdr_2d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)

	var texture := CanvasTexture.new()
	texture.diffuse_texture = PIGMENT
	texture.normal_texture = NORMAL
	texture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var material := ShaderMaterial.new()
	material.shader = SURFACE
	var shop := ShopMaterials.new()
	shop._apply_material_profile(material, "hinge", "", 0, true)
	shop.free()
	var coins := Sprite2D.new()
	coins.centered = false
	coins.texture = texture
	coins.material = material
	viewport.add_child(coins)

	# 沿用商店货格的两种灯色，让币面吃到主光，较弱的补光保留叠边阴影。
	var ambient := CanvasModulate.new()
	ambient.color = Color(0.15, 0.15, 0.15)
	viewport.add_child(ambient)
	add_light(viewport, -22.0, 0.8, Color(1.0, 0.84, 0.64), 1.45)
	add_light(viewport, 115.0, 0.4, Color(0.88, 0.78, 0.96), 0.12)
	await process_frame
	await RenderingServer.frame_post_draw
	var result := viewport.get_texture().get_image()
	var path := ProjectSettings.globalize_path(OUTPUT)
	if result == null or result.get_used_rect() != PIGMENT.get_image().get_used_rect():
		push_error("金币图的渲染尺寸或轮廓异常。")
		quit(1)
		return
	if result.get_format() in [Image.FORMAT_RGBAH, Image.FORMAT_RGBAF]:
		result.convert(Image.FORMAT_RGBA8)
		result.linear_to_srgb()
	var error := result.save_png(path)
	viewport.free()
	if error != OK: push_error(error_string(error))
	quit(0 if error == OK else 1)

func add_light(viewport: SubViewport, angle: float, height: float, tint: Color, energy: float) -> void:
	var light := DirectionalLight2D.new()
	light.rotation_degrees = angle
	light.height = height
	light.color = tint
	light.energy = energy
	viewport.add_child(light)
