# 精灵受击动作审阅稿 · 2026-11-30

- 文件：`elf-hit-review.blend`；Blender 5.3.0。另存自 `elf-wavy-bob-review.blend`，保留原工程。
- 当前 Scene：`Elf - chest and head hit review`；Action：`Elf Hit Review - Chest then Head`。
- 30 fps，0–172 帧循环。36–46 帧为原版胸部受击（源时长 0.333 秒）；110–123 帧为原版头部受击（源时长 0.433 秒）。受击前为 6 帧姿态衔接，受击后 12 帧恢复；这些衔接属于适配，不冒充作者原动作。
- 独立可编辑 Action：`Elf Hit_Chest`、`Elf Hit_Head`、`Elf Idle_Loop`。闲置低优先级，仅保留源动作循环并作为受击审阅间隔，没有额外创作挂机表演。
- 动作来源：Quaternius Universal Animation Library 1 Standard，CC0 1.0。原包路径：`art-library/sources/3d/animations/quaternius-ual1-standard/`；原始动作不修改。角色、衣甲、头发继续使用本目录既有来源声明。
- 用户选定精灵先补受击，后做挂机闲置；本轮没有地精绑定或正式 Godot 接入，没有提交推送。

## 检查范围

- 身体及头发原始顶点、权重哈希与基线相同；逐帧骨骼缩放误差 0，最大骨长误差约 0.00000234 米；靴底最低点贴地误差 0；完整审阅循环的端点矩阵误差小于 0.000001。
- 完成正面／侧面关键帧与背面 35、155 帧渲染检查，未见此前明显拉长腿、扭断躯干或头皮穿出发片。头发和脸共同跟随 Head，未添加头发动力学。
- **仍有局限：裙摆中线相对静止网格的边拉伸较大，最大约 9.3 cm，待机姿态本身已有约 8.6 cm；本轮相对待机的最大新增单边延伸约 3.3 cm。** 背面画面未见明显撕裂或尖刺，保留原衣甲权重，未将骨长通过当作衣物变形全部通过。若用于更大幅度动作，裙摆应另行检查。
- 关键帧图及全帧数值位于 `art-work/2d/characters/elf-silver-armor/hit-review/`：`validation.json`、`cloth-comparison.json`、front/side/back PNG。
- 已打开此实际文件并播放；`hit-blender-handoff.json` 记录当前文件 SHA-256、场景、Action、帧率、范围和 10 次播放采样，包含 167 → 15 的循环回绕；`hit-blender-window-3/5/7/9.png` 为本轮原生窗口截图。
- 本轮为外观／动作待用户审阅版本，不代表定稿或正式资产验收通过。

## 重建与查看

- `build_hit_review.py` 从既有头发修正版复用原动作并重定向、保存独立 Action、执行数值检查与关键帧渲染。
- `play_hit_review.py` 用于打开本文件后设置材质相机视图、播放并记录交接证据。
- 空格暂停／继续。当前主循环按胸部受击、头部受击依次播放；独立 Action 可以在 Action Editor 切换查看。
