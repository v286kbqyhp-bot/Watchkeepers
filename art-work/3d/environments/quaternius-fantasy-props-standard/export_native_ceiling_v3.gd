extends "res://export_structure_v2.gd"
## Only isolate the existing roof cloth; restore its exact original geometry scale.
func prepare_model(model: Node3D, id: String) -> void:
 super.prepare_model(model, id)
 for instance in meshes(model):
  var previous := instance.mesh
  var restored := ArrayMesh.new()
  for surface in previous.get_surface_count():
   var arrays := previous.surface_get_arrays(surface)
   var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
   var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
   for i in vertices.size():
    vertices[i].x /= 5.6
    normals[i].x *= 5.6
    normals[i] = normals[i].normalized()
   arrays[Mesh.ARRAY_VERTEX] = vertices
   arrays[Mesh.ARRAY_NORMAL] = normals
   restored.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
   restored.surface_set_material(surface, previous.surface_get_material(surface))
  instance.mesh = restored
func run() -> void:
 output = ProjectSettings.globalize_path("res://../../../2d/environments/shop-background-v3")
 DirAccess.make_dir_recursive_absolute(output + "/sprites")
 root.size = Vector2i(320,200)
 viewport = SubViewport.new()
 viewport.transparent_bg = true
 viewport.own_world_3d = true
 viewport.msaa_3d = Viewport.MSAA_DISABLED
 viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
 root.add_child(viewport)
 world = Node3D.new()
 viewport.add_child(world)
 var environment := WorldEnvironment.new()
 var env := Environment.new()
 env.background_mode = Environment.BG_COLOR
 env.background_color = Color.TRANSPARENT
 env.ambient_light_energy = 0.0
 env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
 environment.environment = env
 world.add_child(environment)
 camera = Camera3D.new()
 world.add_child(camera)
 camera.current = true
 shader = Shader.new()
 shader.code = FileAccess.get_file_as_string("res://export_surface_v2.gdshader")
 await export_one(["Ceiling",200,80])
 FileAccess.open(output + "/native-ceiling-manifest.json", FileAccess.WRITE).store_string(JSON.stringify({"assets":inventory,"failures":errors,"source_model":"Stall_Empty","geometry_scale_changed":false,"uv_changed":false,"lighting_baked":false},"  ")+"\n")
 quit(0 if errors.is_empty() else 1)
