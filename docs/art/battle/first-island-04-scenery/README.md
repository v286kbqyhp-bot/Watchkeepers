# 第四关河谷

左上游在两簇树林之间转弯，从 A3 接入棋盘。沿地图既有的九格水道走到 H4，河水绕过苔岩向画面右下流出。前景用阔叶树压住左下角，斜阳穿过西岸树冠。东北侧以高低错开的苔岩呼应关内石脊，给地震预警和裸露的岩壁留出视线。[下游流水近景](river-flow.gif) · [断层出现后的全景](after-quake.png)

![第四关河谷的正式战斗画面](fourth-mission.png)

## 布景与光影

六组布景共 46 个实例，包括 14 棵树和 9 块本作苔岩。调整沿岸的树距与树冠高度后，上下游各有约三分之二的水面在标准镜头中露出。48×36 的原投影将树影、草和石头叠在实时地面上。原生棋盘约 14% 落在树影中、81% 受直射光，其余为半影。[可编辑的 Blender 工程](../../../../art-work/3d/environments/first-island-04/first-island-04.blend) · [逐实例落位](placements.csv)

树木、蕨、草和散石来自 Quaternius Stylized Nature MegaKit（CC0），苔岩来自 Stylized Station / PixelGrapher（CC BY 4.0）。沿用现有网格、叶片纹理和材质，按第四关的河岸重新摆放和打光。[自然素材原件](../../library/records/quaternius-camp-20261201.md) · [苔岩与署名](../../library/records/stylized-station-rock.md)

## 实机画面

2026-12-06 使用 Godot 4.7.2 Compatibility 在营地出征和编辑器试玩中查看布景。原地面和关内水面由游戏绘制。对比同一帧开关盘外河、推进盘外水纹，55,296 个棋盘像素均一致。树冠、草叶和岩块的实体轮廓均在棋盘外，6,102 个基部采样点均在陆地。两处河口的花根也已核对。[同一帧关闭布景](before.png) · [800×500 画面](fourth-mission-800.png) · [第四关数据](../../../../game/levels/first_island/04.tres)

在仓库根目录可重新烘焙。Python 使用 NumPy 和 Pillow。

```sh
python3 art-work/3d/environments/first-island-04/river_field.py game/battle/art/scenery/first_island_04_river.png
blender -b art-work/3d/environments/first-island-04/first-island-04.blend --python-exit-code 1 --python art-work/3d/environments/first-island-01/render_passes.py -- /tmp/watchkeepers-fourth-scenery game/battle/art/scenery/first_island_04_river.png
python3 art-work/3d/environments/first-island-01/compose.py /tmp/watchkeepers-fourth-scenery game/battle/art/scenery/first_island_04.png
```
