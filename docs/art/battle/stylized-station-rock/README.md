# 苔藓岩石备选试放

唯一入口：game/battle/terrain_scene.tscn。使用原有两个石头位置和原版贴图配色，四朝向渲染，当前分别显示角度 0/1。原模型整体保留。

来源与署名：../../library/records/stylized-station-rock.md。截图 in-scene.png。Godot 4.7.2 Compatibility 检查通过，等待用户视觉验收。

当前启用独立调色 Shader `game/battle/obstacles/rock_palette.gdshader`，依据地图草地/土色提亮石面、压低苔藓饱和度。原配色对照为 before-palette.png，in-scene.png 为最新调色截图。

作者已认可本版石头调色。后续要求水色略蓝、减少灰感，仅微调 water_surface.gdshaderinc 的深浅水与反光颜色；最新 in-scene.png 包含此水色调整。
