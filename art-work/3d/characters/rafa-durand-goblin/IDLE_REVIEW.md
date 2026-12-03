# 地精持剑待机循环 · 2026-12-01

工程：`goblin-idle-review.blend`。从作者已通过的 `goblin-sword-structure-fixed-review.blend` 独立派生。当前待机为审阅稿，未接入游戏、未提交或推送；已通过的挥剑、后仰受击和倒地原件保持不变。

## 动作与适配

- Scene：`Goblin - Sword idle review`。
- Action：`Goblin Sword Idle - breathing loop`。
- 30 fps，播放 0–49 帧，周期 50 帧（约 1.67 秒）；第 50 帧保留为循环接缝参考，不重复播放。
- 复用已有 Quaternius Universal Animation Library 1 Standard `Sword_Idle`（CC0）的 0–50 帧，保留原时长和上半身相对骨骼运动。参考首帧为同一循环持剑姿势，不使用受击动作已后仰的首帧。
- 保留通过版的骨盆、腿部站位、手指握剑关系；上半身沿原动作呼吸／微动，没有新增原创挂机表演。没有给身体或头脸缩放，没有新增布料物理。
- 源动作首尾本身循环，只消除数值精度造成的端点差。关键帧使用循环修饰器，可连续播放与编辑。

## 数值回读

身体、腰布、剑的原始坐标、权重、UV 签名与通过版相同。完整检查 0–150 帧（三个周期），头颅／下颌刚性误差 0.000000723 米，腿部相对原站姿误差 0.000003666 米，骨骼缩放误差为 0。实际网格循环端点差小于 0.000004 米。头部 XYZ 位移范围约为 10.4／11.6／8.5 毫米，不能以该数据替代目视检查。

工程 SHA-256：`7ed8bb9c61478d69a8e89c3e62cfa13241913a1215941628b3abf4c350a7e4cd`。
基线 SHA-256：`a2af68bbaeaa30ec7e1e4edb48ca930b4cfa09c12aa1fef15678f1c85390a7e6`。

## 验收与局限

本轮六方向关键帧、前后斜角近景、六方向各 50 帧连续画面，位于 `art-work/2d/characters/rafa-durand-goblin/idle-review/`，每组 receipt 对应实际工程 SHA。目视与原生 Blender 交接结果见 `idle-visual-review.json`、`idle-native-playback.json`；未写入结果前不表示已完成目视验收。

保留原通过版腰布后侧少量身体穿插；腰布为骨骼跟随，不宣称布料自碰撞或零穿模。本轮未验证 Godot、Windows 和最终像素效果。

## 文件与来源

重建 `build_idle_review.py`，回读 `check_idle_review.py`，渲染 `render_idle_review.py`，联系表 `make_idle_sheets.py`，原生 Blender 播放 `play_idle_review.py`。

模型：GOBLIN，rafa durand（@rafadurand），[原页面](https://sketchfab.com/3d-models/goblin-0dba67db8d59445a99ec4891f179cdeb)，[CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)。沿用原模型、剑、贴图和已确认的绑定修正。

动作：Quaternius Universal Animation Library 1 Standard / Sword_Idle，CC0；原包与许可在 `art-library/sources/3d/animations/quaternius-ual1-standard/`。Codex 辅助编写适配与检查脚本，未生成模型、贴图或新的动画表演。

## 本轮实际检查

已查看六方向共 54 张关键帧、18 张近景、六方向各 50 张连续帧（共 300 张），未见新的明显肩胸塌陷、头脸拉扯或护臂离体。腰布原有后侧少量穿插仍保留。已打开同 SHA 的原生 Blender，正确场景与 0–49 帧范围循环播放；24 次采样均为播放状态，中位数约 30.0 FPS，已核对实际窗口。当前供作者审阅，空格暂停／继续。
