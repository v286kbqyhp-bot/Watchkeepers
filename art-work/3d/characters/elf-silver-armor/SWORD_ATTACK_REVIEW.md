# 精灵持剑攻击审阅稿 · 2026-11-30

工程 `elf-sword-attack-review.blend`，场景 `Elf - Sword attack review`。沿用目前精灵头、红色波浪短发、银甲白裙与已修复绑定。原射箭审阅版已由作者确认通过，本次另存持剑动作，不覆盖旧稿。

## 动作

30 fps，播放 0–99 帧，100 帧为与第 0 帧相同的接缝参考，循环约 3.33 秒。

- 0–14：原版持剑待机。
- 15–20：衔接挥砍准备。
- 21–67：Quaternius `Sword_Attack` 原版完整 0–46 帧；带跨步、转体与挥砍，保留原速。
- 68–79：回到持剑准备。
- 80–99：短待机与循环衔接。

原版不是箭术同一动作包；来自本仓库已下载的 Quaternius Universal Animation Library 1 Standard（CC0），原件和 License.txt 在 `art-library/sources/3d/animations/quaternius-ual1-standard/original/`。身体动作由已有重定向方式适配，保持骨长，无骨骼缩放；脚底按原靴子网格落地。没有重建身体或修改蒙皮权重。

## 剑与握持

试用本仓库已有 Fab / Quixel Megascans `Historic Medieval Weapon Sword Claymore 01` 长剑扫描模型，来源 https://www.fab.com/listings/4ba3a3be-01cb-47f7-b008-eb081bb0d193 。本地来源记录 `docs/art/weapons/assets.json` 标注用户库内已持有、Fab Standard License；并非 CC0。此次只在本地审阅，不推送原包或接入正式游戏。

使用原 GLB 网格、UV 和材质，保留约 0.91 m 长度，设置握柄锚点并跟随右手。剑不做软变形；无新增几何、贴图、剑光或命中特效。剑的外观与本次挥砍风格均供作者审阅，不预先标为正式采用。

## 验证与文件

- `build_sword_review.py`：复用源动作、重定向、握柄与循环准备／恢复。
- `verify_sword_review.py` / `sword-saved-readback.json`：保存后回读 101 帧，核对十个角色部件的几何和权重、骨长、缩放、靴底支撑、握柄随动、首尾接缝，并检查剑刃中心线与脸、头发、胸甲、裙摆、靴子的交叉。
- `render_sword_review.py` / `package_sword_review.py`：六个全身方向、手部视角；前斜全身和手部逐帧。
- `play_sword_review.py`：打开 native Blender 循环播放，保存实际播放回执。

预览目录 `art-work/2d/characters/elf-silver-armor/sword-review/`。`draft-*` 为过程检查图。中心线检测不代表全身零穿模；原衣甲局部交叠、手指与剑柄表面接触仍须结合近景观察。无正式 Godot 接入、像素图集导出或 Windows 验收。

状态：保存后数值检查、六方向关键帧与两个视角连续 100 帧目视检查已完成。native Blender 已打开并核实循环播放，待作者视觉确认。对应记录：`sword-visual-review.json` 与 `sword-blender-handoff.json`。

AI 辅助范围：Codex 编写源动作重定向、握柄适配、准备／恢复衔接及验证、渲染脚本。没有生成模型、贴图或原创攻击表演；人物署名沿用本目录 ATTRIBUTION.md。
