extends RefCounted
## 仅编辑器使用的关卡文件读写；正式 battle 只接收已选定的 LevelData。
const Level = preload("res://levels/level_data.gd")
static func read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path) and not ResourceLoader.exists(path): return {"errors":PackedStringArray(["关卡文件不存在。"])}
	var resource = ResourceLoader.load(path,"",ResourceLoader.CACHE_MODE_IGNORE)
	if resource == null or resource.get_script() != Level:
		return {"errors":PackedStringArray(["文件不是 LevelData 关卡。"])}
	var errors: PackedStringArray = resource.validation_errors()
	return {"level":resource,"errors":errors}
static func write(level: Resource, path: String) -> PackedStringArray:
	var errors: PackedStringArray = level.validation_errors()
	if not errors.is_empty(): return errors
	if path.get_extension() != "tres": return PackedStringArray(["请保存为 .tres 关卡文件。"])
	var result := ResourceSaver.save(level,path)
	if result != OK: errors.append("关卡保存失败："+error_string(result))
	return errors
