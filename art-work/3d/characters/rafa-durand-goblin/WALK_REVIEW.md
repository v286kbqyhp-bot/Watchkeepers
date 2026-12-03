# 地精持剑走路循环 · 2026-12-01

当前审阅工程：`goblin-walk-review.blend`。作者要求补上地精移动；本轮制作独立走路稿，等待作者视觉确认。

- Scene：`Goblin - Sword walk review`。
- Action：`Goblin Walk - fitted sword carry loop`。
- 30 FPS，播放 0–39 帧，周期 40 帧（约 1.33 秒）。第 40 帧为重复首帧，仅作接缝检查；循环不重复播放末帧。
- 复用已有 Quaternius Universal Animation Library 1 Standard 的 `Walk_Loop`，保留原时长、交替步态和身体节奏；保留地精原持剑手型，属于原地走路循环，场景位移由后续游戏接入处理。
- 基础工程为已通过的 `goblin-sword-structure-fixed-review.blend`（SHA256 `a2af68bbaeaa30ec7e1e4edb48ca930b4cfa09c12aa1fef15678f1c85390a7e6`）。原挥剑、受击、倒地和待机文件未修改。

## 适配与修正

下肢按原动作和地精自身骨长重定向；上肢在原持剑姿态周围沿源动作摆动。保留骨骼长度、模型坐标、UV、原剑及衣物。校正上肢旋转的父坐标基准，移除多余轴向扭转。

初稿左肩背出现明显硬折，不能采用。最终仅在这份走路稿中平滑肩部皮肤的权重过渡，实际改变 1591 个顶点权重；没有改模型外形、头脸或腿部权重，护臂、衣物与剑的原权重保持不变。不能声称本轮所有权重均未修改。

最低脚底接触点保留约 3 毫米离地容差。腰布继续使用原骨骼跟随，不是新布料模拟，保留原绑定局部衣物交叠的局限。

## 检查证据

最终工程 SHA256：`3369ce200ec1c0c7ddb6d6f14a98ddfca50f054f3485d70861875c99affd07ff`。

回读检查 0–120 帧（三个完整周期）：骨骼缩放误差为 0；头颅和下颌刚性误差小于 0.000001 米；循环网格端点差小于 0.000001 米。肩部修正后最大新增网格边延伸约 2.41 厘米。数值不是视觉通过依据。

已查看六方向共 54 张关键帧、六方向各 40 帧连续画面（240 帧），以及 Eevee 三方向共 12 张材质关键帧。未见初稿明显肩背折痕、膝盖反折、躯干塌陷、头脸拉伸或护臂离体。对应图片及 receipt 位于 `art-work/2d/characters/rafa-durand-goblin/walk-review/`，全部 receipt 与上述最终哈希一致。

原生 Blender 交接由 `play_walk_review.py` 打开当前文件后播放；实际采样见 `walk-native-playback.json`，窗口截图为 `walk-window-*.png`。后台检查与原生播放不替代作者确认。

## 来源、重建与范围

模型及原剑：GOBLIN by rafa durand (@rafadurand)，[原页面](https://sketchfab.com/3d-models/goblin-0dba67db8d59445a99ec4891f179cdeb)，[CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)。修改为既有绑定的走路适配与局部肩部权重修正，保留原贴图。

动作：Quaternius Universal Animation Library 1 Standard / Walk_Loop，CC0；原包、许可与来源记录沿用 `art-library/sources/3d/animations/quaternius-ual1-standard/` 及 `docs/art/library/records/quaternius-animation-originals-20261129.md`。

Codex 辅助编写适配、检查及预览脚本，未生成模型或贴图。重建 `build_walk_review.py`，检查 `check_walk_review.py`，渲染 `render_walk_review.py`，联系表 `make_walk_sheets.py`。本轮未接入 Godot、未导出正式像素图集、未提交推送，也未验证 Windows。

## 原生播放结果

同 SHA 工程已在 Blender 5.3.0 实播检查，24 次采样均为播放状态，实际中位数约 24.4 FPS，设置为 30 FPS，仍有掉帧。已查看实际窗口截图 `walk-window-13.png`。预览进程随后退出，记录不表示窗口持续打开；文件可重新打开，空格播放／暂停。作者尚未确认。

## 作者确认 · 2026-12-01

作者在走路审阅交接后回复“可以”，当前地精持剑走路循环通过。工程 `goblin-walk-review.blend`，SHA256 `3369ce200ec1c0c7ddb6d6f14a98ddfca50f054f3485d70861875c99affd07ff`。本条覆盖此前待作者确认的状态；本次未提交、推送或接入游戏。
