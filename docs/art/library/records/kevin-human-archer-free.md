# Human Archer Animations FREE — Kevin Iglesias

- 素材 ID：`kevin-human-archer-free`；3D / animations。
- 来源：https://keviniglesias.gumroad.com/l/human-archer-animations-free
- 作者其他官方入口：https://kevdev.itch.io/human-archer-animations-free
- 下载及许可核对日期：2026-11-29。
- 授权：作者专有 royalty-free 许可，免费包可用于商业项目、任意引擎；署名可选；允许 AI 辅助编辑／重定向，禁止模型训练。不是 CC0／开源。不得独立转售、共享为可复用素材库或公开再分发原包。
- 许可原文：https://www.keviniglesias.com/#license
- 许可证据：源目录 `LICENSE-source-20261129.html` 保存完整作者主页，`LICENSE-evidence.html` 保存相关英文许可段落；包内另保留作者 PDF。
- 原包：`art-library/sources/3d/animations/kevin-human-archer-free/Human-Archer-Animations-FREE.zip`。
- 大小：17,054,887 字节（页面标注 16.3 MB）。
- SHA-256：`87565026f3a3b0aa8aeaadbcc155533ee58d927f5c443a6b2a11f396a461c904`。
- ZIP 检查：178 条目 CRC 全部通过；原始文件在同目录 `original/`，详细收据见 `DOWNLOAD.json`。
- 实际内容：136 个动画 FBX，男女各一套；6 个角色／道具 FBX（男女模型、弓、箭、帽、箭袋），一张调色板 PNG、一份 PDF。该 Gumroad ZIP 没有 `.blend`，不能把其他平台宣传的 Blender 格式当成已经下载的文件。
- 已核对女性动作：`HumanF@BowShot01 - Load`、`Hold`、`Release`，以及 BowIdle01/02。
- 技术检查：Blender 5.3 后台成功导入女性模型、弓、箭及上述三段动画。动画骨骼命名为 `B-hips`、`B-thigh.L`、`B-shin.L` 等，和现有精灵骨骼不同，必须重定向，不能直接套 Action。导入 rig scale 为 0.01，适配时须核对单位及实际帧率。
- 外观／动作状态：作者选定试用该包；尚未连续目视审阅、未套到精灵、未定稿。导入成功不等于变形和动作质量通过。
- 中间工程：尚未创建；原始骨骼检查数据保存在源目录 `rig-inspection.json`（工具检查输出，不是修改后的素材）。
- AI：素材来源未核实 AI 标记；本轮仅下载、校验、记录并执行导入检查，没有生成动作。
- ready / 正式 game 引用：无。
- Git / Windows：本轮未提交推送、未验证 Windows 拉取；原包公开再分发不获许可，提交前按实际协作权限核对。
- 署名草稿：Human Archer Animations FREE by Kevin Iglesias，来源及许可见上文；当前原件未修改，尚未正式采用。

## 2026-11-29 精灵动作适配

已创建 `art-work/3d/characters/elf-silver-armor/elf-kevin-archery-review.blend`，女性 Load/Hold/Release 重定向到精灵，另有作者女性原模型对照场景。包含 16 帧端点收势混合及原包弓模型；详见同目录 `KEVIN_ARCHERY.md`。当前为审阅稿，未正式接入、未提交推送。
