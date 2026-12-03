# KayKit Character Animations Free 1.1：原包核对

> **已淘汰并移出仓库（2026-11-29）**：作者明确要求删除此动作库。原包、格式导出和 inventory 已移至本机废纸篓 `16days-kaykit-retired-20261129`，不再作为候选或后续适配来源。以下为历史核对记录，原路径已失效；当前精灵使用 Quaternius，未受本次移除影响。旧失败样片仅供追溯，不作为可用动作。

核对日期：2026-11-29。作者 Kay Lousberg。来源：https://kaylousberg.itch.io/kaykit-character-animations 。

- 原 ZIP 已落盘，CRC 检查通过；SHA-256 与逐文件清单见 `art-library/sources/3d/animations/kaykit-character-animations-1.1/PROVENANCE.json`。
- 保留原包 `License.txt`，明确 CC0、个人及商用可用、署名非强制。本库保留作者资料。
- 免费包包含 FBX、glTF 和测试人偶；无付费 Blender 源工程。人偶仅作骨骼技术参考，不作为游戏角色。
- 按 glTF 动画名称去重并排除 T-Pose：Rig_Medium 131 个，Rig_Large 28 个。两个不同骨架不能混作一套数量；清单和时长见 `art-work/3d/animations/kaykit-character-animations-1.1/inventory.json`。
- 第一名已选角色的 Blender 样片复用 `Idle_A` 和 `Ranged_Magic_Shoot`，重新配合悬浮法杖时序；候选动作整体尚未逐项人工审核。
- 原件未修改，未正式接入 Godot。头发和裙摆不因人体动作库而自动具备独立物理动画。
