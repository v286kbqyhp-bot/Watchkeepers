<a href="https://2026gamejam.osgame.org/"><img src="https://atompie.osgame.org/api/v1/promotions/9/revisions/14/image?file_id=2963" alt="2026 开源游戏开发大赛" width="100%" /></a>

# WATCHKEEPERS · 守望者

**[下载 Windows x64 发行版](https://atomgit.com/ZIDYID/Watchkeepers/releases)** · [备用下载（GitHub ZIP）](https://github.com/v286kbqyhp-bot/Watchkeepers/raw/7b1e3ce902e7ac1b655c82ae5656398d46c9f496/releases/windows/Watchkeepers-Windows-x64-35a2f54.zip) · [文件校验与更新记录](releases/windows/README.md)

《守望者》是 ZIDYI 制作的单人回合制战棋游戏。你要在 8×8 棋盘上保护水晶采集器，带着战果回营，为下一次出征挑选武器、纹章和符文。

## 下载与运行

1. 打开仓库的 [发行版](https://atomgit.com/ZIDYID/Watchkeepers/releases)，在附件中选择 **`Watchkeepers-Windows-x64-35a2f54.zip`**（约 77 MiB）。标有「源代码」的压缩包用于开发。
2. 在 Windows 10 或 11（64 位）上解压整个 ZIP，让 `Watchkeepers.exe` 和 `Watchkeepers.pck` 保持在同一文件夹中。
3. 双击 **`Watchkeepers.exe`**，选择「新游戏」。无需安装 Godot 或 Dora SSR。

本版修复了进入商店时的崩溃，以及结算、存档确认和封面界面的布局问题。战役途中选择「继续」会回到营地，通关后选择「继续」可重看结局。

![《守望者》游戏标题画面](.dora/banner.png)

## 游戏介绍

**第一关，试试用地精堵住地精。** 红箭头指向采集器，地上的裂纹预告敌人即将钻出。用艾琳的法杖瞄准地精另一侧的空格，让冲击把地精推到裂纹上。只要它还压着洞口，这一波增援就钻不出来。

首岛共有五关。艾琳独自出发，精灵与德鲁伊会在第二关赶来支援。回到营地后，你可以在商店挑选符文和纹章，到锻造炉强化武器，再为队员换装。到了最后一关，金色地面会在回合结束时塌陷，你得给每位队员留好退路。

[查看首岛五关的地图、实机画面与任务目标](docs/reviews/first-island/README.md)

## 操作说明

| 场景 | 操作 |
| --- | --- |
| 菜单与漫画 | 鼠标左键点击，或用方向键选择菜单、Enter 确认。点击漫画补全当前对白，再点一次推进 |
| 部署 | 选择角色，点击绿色部署格。全员就位后点击「传送」 |
| 移动与行动 | 左键选人、移动。点击角色脚边的攻击、治疗或技能按钮，再选择目标 |
| 取消与撤回 | 右键取消瞄准。按 Z 或点击「撤回移动」撤销可撤回的行动 |
| 回合与重试 | 点击「结束回合」结算敌方行动。按 R 重置本关，重新部署 |
| 战备与锻造 | 点选或拖放装备、符文 |
| 设置与返回 | 在营地或战场按 Esc 打开设置，在子页面按 Esc 返回上一级 |

### 存档与退出

战果在结算回营时入账。中途离开会保留最近的营地存档。游戏内可点击齿轮，选择「退出游戏」并确认，也可以在标题画面选择「退出」。

## 从源码运行

![Dora SSR 1.10.2](https://img.shields.io/badge/Dora%20SSR-1.10.2-526D82?style=for-the-badge)
![Godot 4.7.2](https://img.shields.io/badge/Godot-4.7.2-478CBF?style=for-the-badge)
[![代码许可 AGPL-3.0-only](https://img.shields.io/badge/License-AGPL--3.0--only-527A35?style=for-the-badge)](LICENSE)
[![原创资产 CC BY 4.0](https://img.shields.io/badge/Assets-CC%20BY%204.0-647B36?style=for-the-badge)](LICENSES/CC-BY-4.0.txt)

本作使用 Godot 4.7.2 Standard 和 GDScript 开发，通过根目录的 [init.lua](init.lua) 接入 Dora SSR。角色与动画由 3D 制作后转为 2D 像素画面。

安装 Git、Git LFS 和 Godot 4.7.2 Standard，拉取工程与大文件资源。

```sh
git lfs install
git clone https://github.com/v286kbqyhp-bot/Watchkeepers.git
cd Watchkeepers
git lfs pull
```

先在 Godot 中导入 [game/project.godot](game/project.godot)，等待资源导入完成。

- **Dora SSR**　使用 [Dora SSR 1.10.2 Windows x64 OpenGL 版](https://github.com/IppClub/Dora-SSR/releases/tag/v1.10.2)，在 Dora Web IDE 打开仓库根目录，运行 `init.lua`。
- **Godot**　在项目中按 F5，从标题画面开始游戏。
- **关卡编辑器**　打开 [level_editor.tscn](game/level_editor/level_editor.tscn)，按 F6 运行。选择「打开关卡」切换地图，调整出怪波次后点「试运行」。

<details>
<summary>开发文档与测试命令</summary>

[项目结构](项目结构.md) · [游戏设计文档](docs/design/游戏设计文档.md) · [开发约定](AGENTS.md) · [参赛要求](docs/requirements.md) · [Dora 接入与检查记录](docs/reviews/submission-20261206/README.md)

将 `godot` 加入 PATH 后，在仓库根目录运行以下命令。渲染与输入测试需要图形环境，具体步骤见开发约定。

```sh
godot --headless --editor --path game --import
godot --headless --path game --script ../tests/expedition_test.gd
godot --headless --path game --script ../tests/economy_test.gd
godot --headless --path game --script ../tests/crest_maps_test.gd
```

</details>

## 开源协议

| 范围 | 许可 | 署名 |
| --- | --- | --- |
| 项目原创代码 | [AGPL-3.0-only](LICENSE) | ZIDYI 及对应贡献者 |
| 原创非代码资产 | [CC BY 4.0](LICENSES/CC-BY-4.0.txt) | WATCHKEEPERS · ZIDYI，注明来源与修改 |

第三方内容保留原许可。[许可范围与完整文本](LICENSES/README.md)

## 第三方素材与组件

**作者估计，第三方非代码素材占比不超过 50%。** 第三方内容按原许可使用，来源见下表链接。项目沿用自 2026-11-24 起开发的工程与现成工具、素材，后续完成当前玩法及内容。

| 内容 | 来源与许可 |
| --- | --- |
| Dora SSR / Godot | [Dora SSR，MIT](https://github.com/IppClub/Dora-SSR)，[Godot，MIT 正文](LICENSES/Godot-MIT.txt) |
| Ark Pixel Font 10px / 12px | [TakWolf 及贡献者](https://github.com/TakWolf/ark-pixel-font)，[OFL 1.1](LICENSES/OFL-1.1-Ark-Pixel.txt) |
| Fusion Pixel Font 12px | [TakWolf 及贡献者](https://github.com/TakWolf/fusion-pixel-font)，[OFL 1.1 与依赖声明](LICENSES/README.md) |
| Open Sans SemiBold | Godot 内置默认字体，[OFL 1.1 与版权声明](LICENSES/OFL-1.1-Open-Sans-Godot.txt) |
| 草叶、插件 | [Dynamic 2D Grass](https://github.com/mlaass/dynamic-2d-grass)，[MIT / CC BY 4.0](LICENSES/Dynamic-2D-Grass.txt) |
| 美术、模型、动作 | [逐项作者、来源、许可及修改清单](docs/art/library/CREDITS.md) |
| 配乐、音效 | [主菜单曲](game/art/audio/title/SOURCE_LICENSE.md)、[战斗及胜负曲](game/art/audio/battle/SOURCE_LICENSE.md)、[已选音效](game/art/audio/promo_sfx/SOURCE_LICENSE.txt)，按各自记录保留授权 |

系统字体仅从运行设备读取，不随仓库分发字体文件。

## AIGC 声明

ZIDYI 负责游戏设计与制作，并对 AI 辅助生成的内容进行筛选、审核与修改。

| 工具 | 用途与人工参与 |
| --- | --- |
| OpenAI Codex | 代码、测试、文档及素材处理辅助，按作者要求修改并实测 |
| OpenAI 图像生成工具 | 部分漫画、插画与美术素材，作者选择、调整与排版 |
| Google Antigravity | 开发协助与结局四格制作，作者确认后接入 |

## English

**Watchkeepers** is a single-player, turn-based tactics game by ZIDYI. Defend crystal collectors on an 8×8 board across five missions. Read the attack arrows, push goblins onto cracks to block reinforcements, and equip your party back at camp.

[Windows x64 release](https://atomgit.com/ZIDYID/Watchkeepers/releases) · Download `Watchkeepers-Windows-x64-35a2f54.zip` from the release assets. Extract the entire archive and run `Watchkeepers.exe` with `Watchkeepers.pck` in the same folder. No engine installation is required. Select **新游戏** to start or **继续** to resume.

For development, clone the repository with Git LFS using the commands above. Import `game/project.godot` in Godot 4.7.2 Standard and press F5, or run `init.lua` from the repository root in Dora SSR 1.10.2. See the [mission guide](docs/reviews/first-island/README.md), [asset credits](docs/art/library/CREDITS.md) and [licenses](LICENSES/README.md).
