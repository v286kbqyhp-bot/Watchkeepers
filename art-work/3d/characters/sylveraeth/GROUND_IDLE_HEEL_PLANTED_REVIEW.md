# 德鲁伊站姿脚踝后收审阅稿 — 2026-12-01

状态：已内部检查并打开原生 Blender 播放，待作者视觉审核。

作者指出上一稿一直像踮脚，明确要求脚踝后拉。此前脚底高度检查不能证明站姿自然，上一 anatomy-refit-fast 稿未通过。

本稿 `druid-ground-idle-heel-planted-review.blend`，SHA256 `66cfda42035b9270eca3cceddc86b24ea45a8924749764ef5e771f8d7e3bae31`。脚踝和脚跟后移最多 3 厘米，角色整体降低 3 厘米，并补偿前脚掌使其保留原落点；低处披风做接地补偿。使用站姿专用 Shape Key，原 Basis、拓扑、UV 保持不变，保留呼吸及头发循环。未覆盖已通过的悬浮、攻击、受击或倒地工程。

已查看六向脚部近景、六向全身、两角度各 90 帧连续画面和最终文件的原生播放截图。181 帧回读：双脚漂移为 0，循环差为 0，最低世界高度约 2 毫米，无穿地。具体数值见 `ground-idle-heel-planted-verification.json`。

原生 Blender 5.3.0 已确认加载同一 SHA 的文件，场景 Druid - Ground standing idle、动作 Druid Ground - planted standing pose，0–89 帧、30 FPS 设置。24 次采样均在播放；实际中位数 7.0 FPS，仍有掉帧，不能称流畅。

图像证据在 `art-work/2d/characters/sylveraeth/ground-idle-heel-planted-review/`，侧面前后对照为 `side-comparison.jpg`。当前校正只适用于固定站姿，未来地面移动、攻击需分别适配。尚未提交、接入或获作者通过。

## 2026-12-02 作者确认

作者在本轮逐项审核中回复“可以”，确认上述同哈希地面待机通过。此条覆盖上文待审核状态，仅限本项。下一项为地面行走试稿。
