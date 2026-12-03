# 德鲁伊原姿势悬浮待机与移动 · 2026-11-30

作者明确要求保留德鲁伊原模型的悬浮姿势，待机与移动使用同一浮动，不另做走路或腿部动作。当前独立工程为 `druid-hover-review.blend`，待作者在 Blender 中确认。

## 查看

- `01 Druid - Hover idle`：原地悬浮，30 fps，0–89 帧，3 秒循环。
- `02 Druid - Hover idle and move`：默认交接场景，30 fps，0–359 帧，12 秒演示。0–3 秒停留，3–6 秒平移，6–9 秒停留，9–12 秒返回；最后一段只是方便循环审阅的返回路径。
- 两个场景使用同一个 `Druid Hover - shared idle and movement` Action；移动开始与停止不重置悬浮相位。
- 上下幅度各 0.025 米，周期 3 秒，沿用此前悬浮试样参数。预览离地基准为 0.18 米，浮动最低点约 0.155 米；这是可调展示高度，不是游戏规则。
- 移动演示往返距离为 1.3 米，位置控制独立于悬浮；缓入缓出只演示停走衔接，不定义棋盘速度。人物保持同一朝向和原姿势。

## 原姿势与技术边界

从 `binding-intake.blend` 的原素材归一化副本派生，保留 1,094,871 个原顶点、UV、材质、头发及披风形状。层级为位置控制 → 悬浮偏移 → 原模型；只使用整体平移，不启用之前失败的骨骼形变。待机和移动实例共享原网格。

`build_hover_review.py` 保存工程，`verify_hover_saved.py` 回读文件。逐帧验证两个场景的旋转／缩放始终不变，悬浮相位符合共用循环；另对循环端点及浮动极值读取全部实际顶点，与原模型完全一致。证据为 `hover-validation.json`、`hover-saved-readback.json`。

灰色平面只用于检查离地高度。披风、头发、枝叶保留雕塑原状，不声称有布料、风动或骨骼动画。本轮不修复战败、不改其他角色、不替换游戏资源，不涉及提交推送。

## 来源与预览

SYLVERAETH // The Autumn Soulkeeper，作者 6 (@Atahan3D)，CC BY 4.0；原素材标注 AI 来源。来源页面及许可记录见 `docs/art/library/records/sylveraeth.md`，原包保留在 `art-library/sources/3d/characters/sylveraeth/`。本轮仅按作者授权制作整体悬浮及平移，没有生成或重建模型、贴图或姿势。

`render_hover_review.py` 从保存文件渲染六个角度，覆盖浮动极值、停走切换、移动中点与循环端点；前斜角另保存完整 10 fps 连续预览。每个角度的收据记录实际工程哈希和帧号。图像位于 `art-work/2d/characters/sylveraeth/hover-review/`。

原生 Blender 播放使用 `play_hover_review.py`，交接收据为 `druid-hover-blender-handoff.json`，空格暂停／继续。后台渲染和数值通过不替代作者视觉确认。

## 本轮检查

工程 SHA-256：`9a36496a41cff6a8ce6b08badf96b789793b52e1af18b96ec38dea7e90ca2894`。六方向极值与停走关键帧已检查；前斜角保存 130 张实际渲染帧，覆盖完整移动周期，其他五角度各 18 帧。联系表、大图与完整位移序列检查未发现新增形变、穿地或停走突跳。当前待作者在 Blender 中确认，详见 `hover-visual-review.json`。
