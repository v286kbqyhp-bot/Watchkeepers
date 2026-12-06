# 第二关河岸

浅河从画面左上入景，绕过棋盘北端，再沿东北岸向右下流出。沿岸摆放了作者认可的阔叶树、松树、蕨和矮石。左上日光穿过树林，中央地面纹理、裂纹和红色攻击预告仍清晰可读。第二关为五回合旱地，河水和湿岸都位于粉色边界外。[三秒实机水流](river-flow.gif) · [800×500 实机](second-mission-800.png)

![第二关第一个玩家回合](second-mission.png)

## 场景与水流

六组河岸布景共有 39 个实例，其中 17 棵树。树冠沿用 Quaternius 原网格、叶片纹理和材质，现场调整树根、石块和蕨的位置。树冠和斜射树影用 48×36 战斗投影烘焙，棋盘内约 24% 为树影、65% 为直射光，其余为半影。Blender 按最终世界坐标检查了 5,049 个基部顶点，树根和岸石均有陆地承托。[Blender 工程](../../../../art-work/3d/environments/first-island-02/first-island-02.blend) · [逐实例落位](placements.csv) · [素材原件和许可](../../library/records/quaternius-camp-20261201.md)

盘外河单独绘制，调用游戏已有的水色、湿岸和水底纹理。写入本关的河道数据给出岸距和横跨水道的位置，纵向流纹随战斗时钟推进，树影投在水面上。关内水格、涉水和地形仍从作者的关卡数据读取。以后有水格延伸至棋盘边缘时，可从该处向盘外接河。[关卡定义](../../../../game/levels/first_island/02.tres) · [盘外河着色器](../../../../game/battle/terrain/water/exterior_river.gdshader)

## 实机核对

2026-12-06 在 macOS 的 Godot 4.7.2 Compatibility 下，从营地进入第二关并部署艾琳。1280×720 同一模拟帧开关盘外河、单独推进它的时钟，覆盖棋盘的 55,296 个原生像素逐个一致。3 秒连续实拍中，上游、弯道和下游三段流纹均顺流向右推进。800×500 的 64 个格心均可正确映射。重置和编辑器试玩均加载本关河岸。在编辑器临时画入水格，试玩中可见原水色，返回时水格保存在草稿。[布景测试](../../../../tests/battle/second_island_scenery_test.gd)

第二波实测覆盖地精出土、凯尔和布兰对白、玩家分别选格与传送，以及堵洞后延迟增援。第一关布景切换与原有水面动画回归也已通过。助手完成河形、摆放、灯光和程序接入。[两位援军入场后的战场](round-two.png) · [援军测试](../../../../tests/battle/second_wave_support_test.gd)

河形由下方的 Python 脚本保存，Blender 工程保留场景模型和灯光。在仓库根目录运行以下命令可以重烘焙。Python 需要 NumPy 和 Pillow。

```sh
python3 art-work/3d/environments/first-island-02/river_field.py game/battle/art/scenery/first_island_02_river.png
blender -b art-work/3d/environments/first-island-02/first-island-02.blend --python-exit-code 1 --python art-work/3d/environments/first-island-01/render_passes.py -- /tmp/watchkeepers-second-scenery game/battle/art/scenery/first_island_02_river.png
python3 art-work/3d/environments/first-island-01/compose.py /tmp/watchkeepers-second-scenery game/battle/art/scenery/first_island_02.png
godot --headless --path game --import
godot --path game --fixed-fps 60 --script ../tests/battle/second_island_scenery_test.gd
```
