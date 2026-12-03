# 地精挥剑审阅

当前修正版：`goblin-sword-structure-fixed-review.blend`。2026-11-30，作者回复“可以然后你去做别的角色”，当前修正版审阅通过；旧 `goblin-sword-review.blend` 已被作者否决，不可作为通过版本。

## 本次修正

原版攻击时肩胸严重拉扯、护臂离体。原因包含上半身关节位置偏低、胸廓混入手臂权重，以及迁移动作时过大的轴向扭转。此前仅验证骨长与头部刚性、观察远景，未能保证身体结构；已撤回旧视觉检查结论。

- 按原模型的肩、肘、腕、颈位置重新校准上半身骨架；重新处理上半身皮肤权重，保持胸廓的连续形状。
- 上胸局部扭转平滑限制为约 27.5°，手臂在父级骨骼坐标中计算摆动，保留挥剑方向与原动作节奏。
- 护臂和绑带匹配相邻手臂的肘腕权重；恢复刚性头颅及下颌，并单独处理颈部过渡。
- 原网格和贴图保留。原配剑沿用，腰布采用原网格的骨骼绑定。物理腰布卷缩试验已否决，不依赖外部缓存。
- 完整序列 30 fps、0–99 循环；100 为重复首帧检查。已通过的 `goblin-defeat-review.blend` 保留，未覆盖。

SHA-256：`a2af68bbaeaa30ec7e1e4edb48ca930b4cfa09c12aa1fef15678f1c85390a7e6`。

## 检查与交接

- `sword-structure-readback.json`：101 帧几何、头颅及下颌、骨长、缩放、落地与循环接缝检查。权重是本轮修改项，不能再声称权重未改。
- `sword-structure-visual-review.json`：六方向关键帧、近景连续帧的检查范围与结果。
- `goblin-sword-structure-blender-handoff.json`：原生 Blender 文件版本及实际播放记录。
- 预览目录：`art-work/2d/characters/rafa-durand-goblin/sword-structure-review/`。已完成六方向关键帧和近景连续帧的内部复查；肩肘大幅摆动时仍有皮肤压缩，细微衣物交叠不保证为零。作者已确认本版挥剑效果；未授权正式接入或发布。

构建顺序：`refit_sword_upperbody.py` → `build_sword_refit_review.py` → `bind_sword_ribcage.py` → `bind_sword_arms.py` → `fix_sword_structure.py`。中间 `.blend` 与旧失败试验不是交付文件。

## 来源

动作：Quaternius UAL1 `Sword_Idle` / `Sword_Attack`，CC0；沿用已确认精灵挥剑的准备、攻击、收势节奏，按地精比例适配。

模型：GOBLIN by rafa durand (@rafadurand)，https://sketchfab.com/3d-models/goblin-0dba67db8d59445a99ec4891f179cdeb ，CC BY 4.0 https://creativecommons.org/licenses/by/4.0/ 。修改包括绑定、动作适配和原布片拆分。模型许可不随动作或代码许可改变。

本轮未接入 Godot、未导出正式像素图集、未提交或推送。
