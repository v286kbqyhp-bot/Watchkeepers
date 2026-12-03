# 德鲁伊失去悬浮、落地倒下审阅

2026-12-01。作者回复“不错，失去倒地”：受击审阅通过；濒死采用失去悬浮后倒地。本轮文件独立保存；作者随后回复“通关”，本版倒地动作视觉审核通过。

- 当前 Blender 审阅工程：`druid-fall-review.blend`。
- 播放方式试验：`druid-fall-playback.blend`，因实测没有改善性能，未采用为当前预览。
- 可编辑骨骼适配稿：`druid-fall-body-trial.blend`。它未包含最终披风／后侧发束接地修形，不能当作最终预览。
- 原动作：已选用的 Quaternius Universal Animation Library 1 Standard / `Death01`，CC0，原始 0–72 帧；本轮从第 15 帧开始播放。
- 原人物：SYLVERAETH // The Autumn Soulkeeper，6（Atahan3D），CC BY 4.0；沿用素材入库记录中的 AI 来源标注。人物、贴图与许可未替换。

## 动作与文件

从原悬浮姿态失去支撑，身体落地、向后倒下，随后保持躺下。落地位置由身体支撑区域确定，披风不能作为垫高身体的支点。按该模型实际腿部位置适配骨骼，另做头颈和手臂接地调整。可见模型的脸部保持刚性；未改脸型。

披风和后侧发束使用原网格接地修形，最终按帧烘焙为 Shape Keys，保留 UV、拓扑和原雕塑 Basis。这是可回放的修形动画，不是经过验证的布料模拟。披风与枝叶、头发原本一体，落地后仍有雕塑式折褶和局部压叠，不宣称完整布料自碰撞或零自穿插。

此前的 `druid-fall-cloth-trial.blend` / `druid-fall-settled-trial.blend` 物理模拟试验产生尖刺拉扯，已否决；对应 trial 缓存和图片不作为交付或验收依据。`draft/` 也属于修正前过程图。正式检查证据只使用下述同一 SHA 对应的 `angles/`、`close/`、`continuous/`。

## 检查范围

- 六角度 × 六个关键姿势；三个角度的落地近景。
- 前侧、左侧完整 0–120 连续帧。
- 回读最终文件 0–150 帧：所有坐标有限，最低点约 0.004 米，无顶点穿越地面；前脸 1,844 个顶点的最大刚性拟合残差约 0.00000022 米；骨骼缩放误差 0。
- 原始静态坐标、拓扑、UV 哈希与已确认受击文件一致；120 帧之后的静止保持误差 0。
- 原版攻击、减面预览和已确认受击工程的文件哈希均未改变。

检查数据：`fall-verification.json`、`fall-corrective-report.json`。渲染证据：`../../../../art-work/2d/characters/sylveraeth/druid-fall-review/`。Blender 实际播放记录：`fall-native-playback.json`（需以实际产出及 SHA 为准）。

最终文件 SHA-256：`ef673ecc0c221f792378ae400771450d715dec016f8da24c6f4cf49ae83a871d`。

实际预览使用 `play_fall_review.py`：时间轴临时延长到 179 帧，额外停留供检查；回到悬浮是审阅播放器循环重播，动作本身不会自动起身。本轮尚未接入 Godot，未提交或推送。

## 实际播放与限制

当前 Blender 打开的是 `druid-fall-review.blend`，保留 0–179 帧循环预览。首次实播中位数约 19 FPS，仍有掉帧；不宣称稳定 30 FPS，动作时长按 30 FPS 时间轴同步。原始实播记录为 `fall-native-playback-initial.json`，重新打开后的记录为 `fall-native-playback.json`，以记录内的文件路径和 SHA 为准。

绝对 Shape Key 试验 `druid-fall-playback.blend` 与原稿 121 帧的最大逐点差异约 0.00000045 米，但实播只有约 13–16 FPS，未采用。对比数据：`fall-playback-equivalence.json`、`fall-native-playback-absolute-trial.json`。此试验不替代当前审阅工程。

最终重新打开原稿后，24 次实播采样的中位数为 14.2 FPS（范围 11.5–16.6），所有采样均处于播放状态。已核对当前窗口实际显示本轮倒地人物；作者已确认动作通过；预览掉帧尚未解决。

## 作者审核结果

2026-12-01，作者回复“通关”，确认本版失去悬浮、倒地并保持躺下的动作通过。对应工程为 `druid-fall-review.blend`，SHA-256：`ef673ecc0c221f792378ae400771450d715dec016f8da24c6f4cf49ae83a871d`。本次仅记录视觉审核结果，既有性能测量及局部压叠说明保留。
