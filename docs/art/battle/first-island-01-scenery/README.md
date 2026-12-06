# 第一关外围布景

2026-12-06。西侧是较密的树林，近处两组树冠切入画框，东侧和下方的苔岩承接关内两处外沿石群。日光从左上方落向右下方，D5 采集器和 G5 增援裂纹位于亮地。正式地图为全陆地，水格完全由关卡控制。

![第一关首回合](first-mission.png)

同回合关闭布景可对照泥地和草纹。关卡与编辑器共用原有 48×36 等轴投影。截图取自 Godot 战斗视口与真实 HUD。[布景前](before.png) · [部署](deployment.png) · [800×500](first-mission-800.png) · [编辑器](editor.png)

## 场景和素材

Blender 工程包含六组布景、46 个实例，其中有 18 棵树。树木、蕨、草、散石沿用上次审阅的 Quaternius Stylized Nature MegaKit。外围另有四块本作原有苔岩，从 Stylized Station 与 PixelGrapher 的原模型取形，按战场 `rock_palette.gdshader` 的色阶处理。助手负责摆放、灯光、烘焙和程序接入，模型和纹理来自上述作者。[Blender 工程](../../../../art-work/3d/environments/first-island-01/first-island-01.blend) · [自然素材原件和许可记录](../../library/records/quaternius-camp-20261201.md) · [苔岩原件和许可记录](../../library/records/stylized-station-rock.md) · [正式署名](../../library/CREDITS.md)

运行时使用一张透明布景图，位于原地面之上、光幕和战术标记之下。地面仍实时绘制，继续使用原有的七个材质纹理槽。布景由第一关的 `LevelData.backdrop` 引用，重置与编辑器试玩从同一关卡定义加载。[第一关](../../../../game/levels/first_island/01.tres) · [透明布景图](../../../../game/battle/art/scenery/first_island_01.png)

## 验证与重烘焙

在 macOS、Godot 4.7.2 Compatibility 下，分别以 1280×720 和 800×500 检查格心、战斗画面与点选。实机复查覆盖角色选择、攻击瞄准、取消、重置和编辑器切关。在编辑器临时副本内绘入一格水后，试玩仍按原水面材质绘制，返回编辑可读到同一水格。另从标题开始点过两页九格漫画，待转场结束后实拍第一关部署。[从序章进入第一关](from-prologue.png)

Blender 按最终世界变换检查每个实例的基部顶点。将烘焙后的树冠、岩石和草叶透明度与整个 8×8 棋盘对照，55,296 个原生像素均通过轮廓检查。棋盘约 15% 的面积处于密树影中，约 77% 受直射光，其余为半影。逐实例坐标与基部采样见[摆放记录](placements.csv)。

布景专项和原地面纹理回归均为零失败。附带运行的两项既有回归仍有独立异常。漫画二次播放时，点击补全文字与音节数的两项断言在启用、移除布景的两次运行均失败，首次进入战斗通过。棋盘可读性测试单独创建裸战场，采集器描边的九次取样包含了下层矿晶，临时隔离矿晶后九次均通过。正式游戏保留矿晶。

从仓库根运行。第二行需要 NumPy 和 Pillow，前两行仅在调整 Blender 布景后使用。

```sh
blender -b art-work/3d/environments/first-island-01/first-island-01.blend --python-exit-code 1 --python art-work/3d/environments/first-island-01/render_passes.py -- /tmp/watchkeepers-first-scenery
python3 art-work/3d/environments/first-island-01/compose.py /tmp/watchkeepers-first-scenery
godot --path game --fixed-fps 60 --script ../tests/battle/first_island_scenery_test.gd
```
