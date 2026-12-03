# 精灵挥剑：腰部胸甲返修 · 2026-11-30

本轮入口：`elf-sword-lower-armor-review.blend`，场景 `Elf - Sword lower armor corrected`。原动作 `elf-sword-attack-review.blend` 保留，但作者指出胸甲穿模，不能沿用先前的内部“通过”结论。作者明确位置为“腰部／胸甲下沿”。

## 保留与修正

- 恢复原挥剑版的脸、颈部、眼睛、眉睫、头发与肩甲；腿、手、剑和全身动作未改。保存后逐帧比较 101 帧，Face 实际变形后的顶点差异为 0，身体骨骼矩阵差异为 0。不是只比较原始顶点或权重。
- 原胸甲下半截、腰带及腰包均随上胸 `spine_03`，转体时与腰部错开。下部改为跟随 `spine_01`，1.075–1.19 m 高度范围平滑衔接上胸。上胸造型仍沿用原件。
- 胸甲覆盖的布衣腰部同步匹配衣甲，过渡到原裙摆和侧面权重。处理外层上衣腰部及内层裤腰，避免裤腰穿出布衣；手套、靴子和膝部动作保留。腰部增加局部 Corrective Smooth 缓和绑定过渡的折痕，原几何、UV、材质与原动作保留。
- 没有通过删除模型、隐藏部件或改动脸型来解决穿模，也没有制作新美术。

## 撤回的失败尝试

`elf-sword-armor-fixed-review.blend` 是失败的试验：按高度调整 Face 的颈部权重牵连下颌，同时肩甲间隙过大、裙摆变形。作者指出脸部变形后已撤回；不得作为当前入口或后续动作基线。

`elf-sword-waist-fixed-review.blend` 是失败的腰部形态修正尝试，存在折痕，未采用。当前入口从原挥剑稿重新派生，没有继承这两版的头颈、肩甲或形态键改动。

## 核对

- `sword-lower-armor-report.json`：具体权重修改数量与工程 SHA-256。
- `sword-lower-armor-readback.json`：全部原网格不变；脸／眼／眉睫／头发／肩甲／靴子权重不变；101 帧脸部实际顶点及骨骼动作对比。腰部三角面交叉统计仅为诊断，包含内部贴层及接缝，不等于可见穿模数量或全身零穿模保证。
- `sword-lower-armor/` 是返修近景过程图；最终完整预览为 `art-work/2d/characters/elf-silver-armor/sword-lower-armor-final/`，仅使用 receipt.json 哈希与本次工程一致的画面。
- `fix_sword_lower_armor.py`、`verify_sword_lower_armor.py`、`render_sword_lower_armor.py`、`package_sword_lower_armor.py`、`play_sword_lower_armor.py` 保存复现流程。

状态：数值回读、六方向关键帧、全身／腰部各 100 帧连续画面已完成内部检查，native Blender 已打开并确认循环播放；作者于 2026-11-30 确认“OK了我们吧这套骨骼做到地精上”，本版通过。记录见 `sword-lower-armor-visual-review.json` 与 `sword-lower-armor-blender-handoff.json`。未提交、推送或接入 Godot。

AI 辅助：本轮由 Codex 做现有服装绑定修复与验证，没有生成角色、衣甲、贴图或新动作。
