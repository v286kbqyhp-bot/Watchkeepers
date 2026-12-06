# 第三关外围布景

当前正式第三关是旱地。七台水晶采集器集中在西侧和中央，F3 有宝箱，开场三名地精射手。松林在西北侧最密，近处两簇树冠切入画面；东侧用本作的苔岩接续棋盘边缘。日光从左上方入射，F3 宝箱和 H4、H5 增援裂纹周围留在亮处。战斗地面仍由关卡实时绘制。[同一帧关闭布景](before.png) · [800×500 实机](third-mission-800.png)

![第三关首个玩家回合](third-mission.png)

## 模型与投影

布景共 45 个实例，含 13 棵松树、5 棵阔叶树、6 块本作苔岩。松树、阔叶树、蕨、草和散石复用 Quaternius 的原网格、UV、材质与贴图；苔岩沿用游戏内已经调色的 Stylized Station / PixelGrapher 模型。助手负责摆放、打光和烘焙。可在 Blender 工程中分别调整六组布景，在游戏中以一张透明图叠到实际地面上。[可编辑 Blender 工程](../../../../art-work/3d/environments/first-island-03/first-island-03.blend) · [自然素材与许可](../../library/records/quaternius-camp-20261201.md) · [苔岩来源与许可](../../library/records/stylized-station-rock.md) · [游戏署名](../../library/CREDITS.md)

烘焙沿用 48×36 的正式投影。按最终变换核对了 6,065 个基部顶点、18 棵树的树冠、树根与岩块的交叠，以及原场景的 18 处花根。棋盘的 55,296 个原生像素均在树冠、草叶和岩石轮廓之外。按树影烘焙图统计，约 21% 的棋盘位于树影中，71% 受直射光，其余为半影。[逐实例落位记录](placements.csv) · [运行时透明布景](../../../../game/battle/art/scenery/first_island_03.png)

## 实机核对

2026-12-06 使用 macOS、Godot 4.7.2 Compatibility，从营地进入第三关并实际部署艾琳、凯尔和布兰。首轮三条射击预告、七台采集器和宝箱均可见。800×500 下核对全部格心，并点选艾琳、进入瞄准、右键取消。重置、编辑器试玩及另存重开均加载第三关布景，切回第二关可见该关原有的河岸。第三关资源只增加布景纹理的声明和引用。[当前第三关](../../../../game/levels/first_island/03.tres) · [编辑器同窗试玩](editor-playtest.png)

调整 Blender 布景后，在仓库根目录用以下两行重烘焙。第二行使用 NumPy 和 Pillow。

```sh
blender -b art-work/3d/environments/first-island-03/first-island-03.blend --python-exit-code 1 --python art-work/3d/environments/first-island-01/render_passes.py -- /tmp/watchkeepers-third-scenery
python3 art-work/3d/environments/first-island-01/compose.py /tmp/watchkeepers-third-scenery game/battle/art/scenery/first_island_03.png
```
