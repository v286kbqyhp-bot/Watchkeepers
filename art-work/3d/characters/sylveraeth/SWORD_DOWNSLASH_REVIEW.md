# 悬浮剑竖直下劈修正 · 2026-12-02

本轮待作者逐项审核，先看飞行版，再看地面版。

- 飞行入口：`druid-air-sword-edge-downslash-review.blend`，SHA256 `435999429e2d37ee6e4dfd22a16457805b413201fbdf9972625b87a60930600a`。
- 地面入口：`druid-ground-sword-edge-downslash-review.blend`，SHA256 `5341f04e99b0d2f620f73adf67f2ddd79bb71e19537ff4bcef9a46d009a660c5`。

作者指出原版沿用手持剑旋转，悬浮剑方向有误，要求待机剑尖朝上／剑柄朝下，前送后向下劈，结束指向前下方 45°，随后收回。首份 downslash 稿虽然轨迹改正，但剑身绕长轴方向错了，用宽面下拍，作者明确否定；`druid-air-sword-downslash-review.blend` 与 `druid-ground-sword-downslash-review.blend` 不得采用。

最新 edge-downslash 版把剑身绕长轴转正 90°：剑长轴和剑宽轴均在前后／上下构成的竖直劈砍平面内，剑厚度轴朝左右方向；双刃沿该平面切入。0–15 帧竖直 90°，31–69 帧前送并倾至 75°，82 帧开始下劈，95–105 帧落在 -45°，145 帧收回，180 帧循环接缝。人物本体、脸型、衣裙、骨架、呼吸、手势与原动作逐帧一致；剑模型、贴图、比例不改，只修改剑的物体动画。

构建脚本 `build_sword_downslash.py -- air|ground` 通过 Blender Python 执行。两份 `*-sword-edge-downslash-check.json` 记录全部 181 帧数值核对：人物实际变形网格及世界变换哈希与各自原文件逐帧一致；剑刃平面误差小于 0.000001，俯仰角误差小于 0.00002°，循环矩阵误差小于 0.000001。实际保存后渲染图与哈希收据在 `art-work/2d/characters/sylveraeth/air-sword-edge-downslash-review/` 与 `ground-sword-edge-downslash-review/`，两版各六方向关键姿势；飞行版另输出侧面及前45度的80–110帧连续出刀／收尾。视觉审核与数值检查分别记录，不以检查通过代替作者认可。

地面待机、行走、法杖已分别确认；当前剑动作未通过。白袍女也复用了原德鲁伊的悬浮剑轨迹，后续需要按本轮最终确认同步；本轮尚未改白袍女、精灵手持剑、Godot 图集、武器战斗规则，也未提交推送。战锤复用剑动作的授权继续保留，须基于最终确认方向适配。

## 本轮最新节奏（待作者确认）

作者进一步要求“出去的时候先停顿一下，然后快速劈下，然后慢慢收回来”。最新入口为 `druid-air-sword-fast-downslash-review.blend`（SHA `7fa78873f7ef127424641270722637171a41f68f612dc1f13384214253b3fe6c`）与 `druid-ground-sword-fast-downslash-review.blend`（SHA `c567e5ff42f1ad374c38bae766b569ec515238d7fc3df6ca1b3faba6b26342e0`），覆盖上述较慢 edge-downslash 稿作为当前审阅版本。31–82 帧前送停顿，82–87 帧快速下劈（0.167 秒），87–93 帧短暂停留，93–145 帧缓慢回收（1.733 秒）。剑刃轴向保持修正版；人物实际变形仍逐帧与原源文件一致。飞行版78–100帧的侧面与前45度连续图用于检查快速出刀，记录为 `air-sword-fast-downslash-review/continuous/receipt.json`。地面版已同步构建与数值核对，未在本轮单独交作者审核。

本轮最新 fast 版原生 Blender 已加载对应 SHA 并实际播放（采样帧59、95、161），窗口截图为 `druid-air-sword-fast-downslash-review-sword-window-1-3.png`。本次显示采样约1.3–1.8 fps，不能当作流畅节奏验收；进程随后退出，未改写源文件。最终动作节奏仍待作者确认。

## 轻量飞行版通过 · 2026-12-02

作者要求打开低显存版后审核，查看 `druid-air-sword-fast-low-memory-review.blend`（SHA `476d528c7bfdc441d7da086b14528ed0529adfedf4037191d426004908228859`）后回复“通过”。本版复用既有20万面轻量人物，全部181帧人物与原轻量版一致，剑的世界矩阵与最新fast高精度版最大差 4.66e-09。这次确认覆盖飞行剑的刃向与快劈慢收节奏，不扩大为地面或其他角色。见 `air-fast-sword-approval.json`。

## 地面版通过 · 2026-12-02

作者查看 `druid-ground-sword-fast-downslash-review.blend` 后回复“过了”，确认本轮地面挥剑通过，见 `ground-fast-sword-approval.json`。
