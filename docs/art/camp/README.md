# 营地主场景 2.5D 平视纵深森林与环境光影融合审阅记录

本轮镜头与灯光使用的源文件、实测与同帧对照见[营地镜头与火光](lighting/README.md)。

## 1. 本轮改动要点（2026-12-02）

1. **相机平行 + 纵向拉伸林地底图（`00_BattleGroundBase`）**
   - 离线脚本 `art-work/2d/environments/camp-parallel-ground/bake_parallel_ground.py` 从正式战斗地面原图 `game/battle/art/terrain/ground/grass.png`、`dirt.png`、`blend_breakup.png` 烘焙生成：
     - `game/camp/art/ground/camp_parallel_ground.png` 沿用战场草地与泥土原图，960×240 原画按纵深采样，顶端 16 像素逐渐透明。露土集中在火盆底下。
     - `game/camp/art/ground/camp_canopy_shadows.png` 保留一层低对比的树冠投影，入夜后随天光减弱。
   - 营火两侧的独立苔石已移除，两处露出原有林地。[当前空地实拍](clearing.png)
   - 地平线、远林、中景、近景和舞台树木都从原图的树根向地面投影。[树影实拍与逐棵核对](tree-shadows/README.md)
2. **最远端天光林雾保留 + 树层纵深拉开 + 透视近景巨树框景**
   - `00_FarHorizonBackdrop`：保留 `Layer_0011_0` / `Layer_0010_1` / `Layer_0009_2` 远景林雾与天光。
   - `01_FarForestLayers` 与 `02_MidForestLayers`：将 `Layer_0008_3`（树根 `y=154`）、`Layer_0006_4`（树根 `y=182`）、`Layer_0005_5`（树根 `y=212`）逐层拉开，留出林间空地。
   - `03b_NearForestAndLight` 连接近树、顶冠和照到队伍的林隙主光。薄雾位于更远的 `01_FarForestLayers/DistantMist`。三层光束随营地时钟改变颜色、亮度和位置。[昼夜、风草与地面实拍](day-cycle/README.md)
3. **角色平视正前相机重烘与环境光色/树影/火光深度融合（审阅稿，待作者视觉确认）**
   - 非破坏性烘焙脚本：`art-work/3d/characters/camp-eyelevel-bake/bake_camp_eyelevel.py`（源 `.blend` 零修改，已做 SHA-256 前后一致性校验）：
     - `camp_eirvanna_eyelevel.png`：源自 `art-work/3d/characters/eirvanna/eirvanna-actions-volume-fixed-review.blend`（场景 `01 White robe - Ground breathing`，30fps，`0..89` 帧采样 10 帧呼吸循环，平视俯仰 `2.0°`、偏航 `-16°`）。
     - `camp_elf_idle_eyelevel.png`：源自 `art-work/3d/characters/elf-silver-armor/elf-idle-review.blend`（场景 `Elf - Idle review`，30fps，`0..74` 帧采样 10 帧呼吸循环，平视俯仰 `2.0°`、偏航 `+6°`）。
     - `camp_druid_idle_eyelevel.png`：源自 `art-work/3d/characters/sylveraeth/druid-ground-idle-heel-planted-review.blend`（场景 `Druid - Ground standing idle`，30fps，`0..89` 帧采样 10 帧呼吸循环，平视俯仰 `2.0°`、偏航 `+18°`）。
     - `camp_elf_sword_eyelevel.png`：源自 `art-work/3d/characters/elf-silver-armor/elf-sword-lower-armor-review.blend`（`0..14` 帧采样 8 帧持剑待机备选）。
   - Blender 实机交接工程：`art-work/3d/characters/camp-eyelevel-bake/camp-eyelevel-characters-review.blend`（相机 `CampEyeLevelCam`，30fps，`0..74` 循环，已在独立 Blender 实例材质视图实际打开并循环播放，记录见 `blender-eyelevel-handoff.json` 与 `blender-eyelevel-handoff.png`）。
   - `game/camp/camp_unit_forest_integrate.gdshader` 收敛角色图集的高光与碎色，按当前帧的轮廓法线接收林光和篝火暖光。主光对应天空太阳的位置，上午照到朝右的一侧，傍晚照到朝左的一侧。队伍、树干和灌木在 `03_CampStage` 内按 Y 坐标遮挡。
4. **最前景黑袍观察者（`04_ForegroundCliffBlur`）**
   - `CliffSprite` 绘制坡面，`MysteryShadowSlot` 播放圆顶帽兜黑影的入场、呼吸、转身和离场。两者位于营地镜头之后，各自使用近景高斯模糊。[动作实录与精灵遮挡对照](round-hood/README.md)

## 2. 验证命令

```sh
godot --headless --editor --path game --import
godot --path game --script ../tests/camp_scene_test.gd
godot --path game --script ../tests/boundary_viewport_test.gd
godot --headless --path game --script ../tests/expedition_test.gd
godot --headless --path game --script ../tests/economy_test.gd
godot --headless --path game --script ../tests/shop_scene_test.gd
```
