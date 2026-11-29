extends SceneTree
func _initialize() -> void:
    var base := ProjectSettings.globalize_path("res://../../../../art-library/sources/3d/environments/quaternius-fantasy-props-standard")
    var inventory: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(base + "/inventory.json"))
    var report := {"godot_version": Engine.get_version_info().string, "checked_date": "2026-11-29", "scope": "Isolated raw glTF import check, no game integration or visual acceptance", "failures": [], "models": []}
    for item in inventory.models:
        var state := GLTFState.new()
        var document := GLTFDocument.new()
        var code := document.append_from_file(base + "/selected-glTF/" + item.id + ".gltf", state)
        var row := {"id": item.id, "error": code, "materials": 0, "textures": 0, "mesh_instances": 0, "normal_mapped_materials": 0}
        if code != OK:
            report.failures.append(item.id + ": append_from_file failed " + str(code))
        else:
            row.materials = state.materials.size()
            row.textures = state.textures.size()
            for mat in state.materials:
                if mat is StandardMaterial3D:
                    if mat.albedo_texture == null:
                        report.failures.append(item.id + ": missing albedo in " + mat.resource_name)
                    if mat.normal_enabled and mat.normal_texture != null:
                        row.normal_mapped_materials += 1
            var scene := document.generate_scene(state)
            if scene == null:
                report.failures.append(item.id + ": scene generation failed")
            else:
                var stack: Array[Node] = [scene]
                while not stack.is_empty():
                    var n: Node = stack.pop_back()
                    if n is MeshInstance3D:
                        row.mesh_instances += 1
                    for child in n.get_children():
                        stack.append(child)
                scene.free()
                if row.mesh_instances == 0:
                    report.failures.append(item.id + ": no meshes generated")
        report.models.append(row)
    var output := FileAccess.open(base + "/godot-import-check.json", FileAccess.WRITE)
    output.store_string(JSON.stringify(report, "  ") + "\n")
    output.close()
    print("Quaternius intake: ", report.models.size(), " models; failures=", report.failures.size())
    quit(0 if report.failures.is_empty() else 1)
