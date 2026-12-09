<a href="https://2026gamejam.osgame.org/"><img src="https://atompie.osgame.org/api/v1/promotions/9/revisions/14/image?file_id=2963" alt="2026 开源游戏开发大赛" width="100%" /></a>

# WATCHKEEPERS · 守望者

![Dora SSR 1.10.2](https://img.shields.io/badge/Dora%20SSR-1.10.2-526D82?style=for-the-badge)
![Godot 4.7.2](https://img.shields.io/badge/Godot-4.7.2-478CBF?style=for-the-badge)
[![代码许可 AGPL-3.0-only](https://img.shields.io/badge/License-AGPL--3.0--only-527A35?style=for-the-badge)](LICENSE)
[![原创资产 CC BY 4.0](https://img.shields.io/badge/Assets-CC%20BY%204.0-647B36?style=for-the-badge)](LICENSES/CC-BY-4.0.txt)

## 游戏介绍

《守望者》是一款围绕“守望”主题制作的单人回合制战棋游戏。在 8×8 棋盘上预判敌方行动、利用地形与武器保护水晶采集器，再带着战果回营整备。当前包含首岛五关、营地、商店、锻造、配装、开场漫画与结局。制作与设计：**ZIDYI**。

![正式入口实机封面](.dora/banner.png)

## 下载与运行（Windows）

[下载 Windows x64 发行包（ZIP，约 77 MB）](https://github.com/v286kbqyhp-bot/Watchkeepers/raw/refs/heads/main/releases/windows/Watchkeepers-Windows-x64-35a2f54.zip)

解压整个文件夹，双击 `Watchkeepers.exe` 即可游玩，无需安装 Godot 或 Dora SSR。请将 `Watchkeepers.exe` 和 `Watchkeepers.pck` 保持在同一文件夹中，不要直接在压缩包内运行。

此发行包对应源码提交 `35a2f549d5879c330b0f81017098e3da2534e516`，使用 Godot 4.7.2 Standard 导出。已修复发行版点击商店崩溃、以及结算/弹窗布局问题，实机验证发行版客户端进入商店零报错，并在导出 `.pck` 中完成封面、漫画、营地、商店、锻造、战备、首岛五关至结局全流程测试（0 失败）。包内附运行说明、许可及素材署名。[文件与校验信息](releases/windows/README.md)

## 操作说明

**从源码启动（Windows 10/11）：** 安装 [Dora SSR 1.10.2 官方 Windows x64 OpenGL 版](https://github.com/IppClub/Dora-SSR/releases/tag/v1.10.2)及 Godot 4.7.2 Standard；用 Git 与 Git LFS 完整检出仓库并运行 `git lfs pull`。首次打开 `game/project.godot` 等待导入完成，再在 Dora Web IDE 打开仓库根目录，运行 `init.lua`。也可直接在 Godot 按 F5 运行正式入口。

**正常退出：** 封面点击「退出」；游戏内打开齿轮，点「退出游戏」并确认。战果在正式结算回营时入账，中途离开保留最近营地存档。

| 动作 | 操作 |
| --- | --- |
| 菜单选择、确认 | 鼠标左键；菜单也支持方向键与 Enter |
| 漫画阅读 | 点击画面推进；对白未播完时先补全本格 |
| 部署 | 点选角色与绿色部署格，再点「传送」 |
| 选人、移动、选择目标 | 鼠标左键 |
| 攻击、治疗、装备技能 | 选人后点击脚边对应圆钮，再按提示选择目标 |
| 取消瞄准 | 鼠标右键 |
| 撤回可撤销的行动 | Z，或「撤回移动」按钮 |
| 重置本关 | R，重新部署 |
| 结束当前回合 | 点击「结束回合」 |
| 设置、返回 | 营地和战场按 Esc 打开设置；其他子页按 Esc 返回 |
| 配装与符文 | 战备和锻造界面中点选或拖放 |

## 开源协议

| 范围 | 许可 | 署名 |
| --- | --- | --- |
| 项目原创代码 | [AGPL-3.0-only](LICENSE) | ZIDYI 及对应贡献者 |
| 原创非代码资产 | [CC BY 4.0](LICENSES/CC-BY-4.0.txt) | WATCHKEEPERS · ZIDYI；注明来源与修改 |

第三方内容保留原许可。[许可范围与完整文本](LICENSES/README.md)

## 第三方素材与组件

**第三方非代码素材比例：不超过 50%（作者估计）。** 第三方内容按原许可使用，来源见下表链接。项目沿用自 2026-11-24 起开发的工程与现成工具、素材，后续完成当前玩法及内容。

| 内容 | 来源与许可 |
| --- | --- |
| Dora SSR / Godot | [Dora SSR，MIT](https://github.com/IppClub/Dora-SSR)；[Godot，MIT 正文](LICENSES/Godot-MIT.txt) |
| Ark Pixel Font 10px / 12px | [TakWolf 及贡献者](https://github.com/TakWolf/ark-pixel-font)，[OFL 1.1](LICENSES/OFL-1.1-Ark-Pixel.txt) |
| Fusion Pixel Font 12px | [TakWolf 及贡献者](https://github.com/TakWolf/fusion-pixel-font)，[OFL 1.1 与依赖声明](LICENSES/README.md) |
| Open Sans SemiBold | Godot 内置默认字体，[OFL 1.1 与版权声明](LICENSES/OFL-1.1-Open-Sans-Godot.txt) |
| 草叶、插件 | [Dynamic 2D Grass](https://github.com/mlaass/dynamic-2d-grass)，[MIT / CC BY 4.0](LICENSES/Dynamic-2D-Grass.txt) |
| 美术、模型、动作 | [逐项作者、来源、许可及修改清单](docs/art/library/CREDITS.md) |
| 配乐、音效 | [主菜单曲](game/art/audio/title/SOURCE_LICENSE.md)、[战斗及胜负曲](game/art/audio/battle/SOURCE_LICENSE.md)、[已选音效](game/art/audio/promo_sfx/SOURCE_LICENSE.txt)，按各自记录保留授权 |

系统字体仅从运行设备读取，不随仓库分发字体文件。

## AIGC 声明

本项目由 ZIDYI 设计与制作，使用 AI 辅助开发和部分美术制作；生成结果由作者选择、审核与修改。

| 工具 | 用途与人工参与 |
| --- | --- |
| OpenAI Codex | 代码、测试、文档及素材处理辅助，按作者要求修改并实测 |
| OpenAI 图像生成工具 | 部分漫画、插画与美术素材，作者选择、调整与排版 |
| Google Antigravity | 开发协助与结局四格制作，作者确认后接入 |

## 开发资料

<details>
<summary>展开中英文开发说明与验证命令</summary>

**A single-player, turn-based tactical game about protecting crystal collectors and preparing for the next expedition.**

**一款以守护水晶采集器、筹备下一次出征为核心的单人回合制战棋游戏。**

[English](#english) · [简体中文](#简体中文)

## English

### About the game

Watchkeepers is an independent Game Jam project built with **Godot 4.7.2 Standard and GDScript**. Lead a small party into goblin territory, protect crystal collectors on an 8×8 battlefield, and bring resources back to camp. Positioning, terrain, weapon choices, and reading enemy intentions are central to the intended experience.

The game combines a pixel-art presentation with a 3D-to-2D character and animation workflow. Its planned expedition loop is:

**Prepare equipment → deploy the party → protect collectors → return with crystal dust → pay taxes and improve equipment → set out again.**

This is the original development repository, renamed from `16days` to **Watchkeepers**, with its development history preserved.

### Design pillars

- **Protect an objective:** decisions revolve around keeping vulnerable collectors alive, rather than only defeating enemies.
- **Make the board matter:** water, grass, sand, rocks, and pits create different tactical situations.
- **Build a flexible party:** weapons, crests, and runes shape equipment choices and combat options.
- **Balance survival and growth:** crystal dust supports upgrades, shopping, and the kingdom's recurring taxes.

These describe the game's direction; the complete loop is still under development.

### Development status

**Early prototype / active development — not a finished release.**

The current main branch contains the camp scene, shared battlefield and terrain effects, movement and weapon targeting, combat resolution, crystal collector working/damaged/destroyed visuals, basic goblin planning and attack telegraphs, party deployment, a level editor with in-window playtesting, economy calculations, shop and forge systems, equipment integration, and dedicated tests.

The camp runs five consecutive first-island missions. Eirvanna returns alone after the first mission; the two companions arrive as reinforcements during the second mission and join the camp after its settlement. In the fifth mission, every deployed hero must survive. The ground collapses in three waves at the ends of rounds two, three and four. Each map also opens independently in the level editor. [Mission review and screenshots](docs/reviews/first-island/README.md)

Target platforms are **Windows PC and macOS**. This is a development target, not a claim that a release has passed complete testing on both platforms.

### Run the game

Install Git, Git LFS, and Godot 4.7.2 Standard, then clone with the large assets:

```sh
git lfs install
git clone https://github.com/v286kbqyhp-bot/Watchkeepers.git
cd Watchkeepers
git lfs pull
```

Import `game/project.godot` in Godot, let resource importing finish, and press **F5**. On the pixel-art poster, **新游戏** follows the golden capital into the opening comic. Click or press Enter to reveal the two comic pages panel by panel; each panel stays in its original position. Dialogue types with sparse character sounds, while captions appear immediately. The prologue enters first-mission deployment directly. **继续** restores camp during the campaign. After the fifth mission is won, it replays the ending comic and returns to the title through the credits. Press **Esc** in camp or battle to open Settings. In a subpage, **Esc** returns to the previous view. To return to the title from camp, choose Main Menu in Settings. The standalone battle scene is `game/battle/battle_scene.tscn`. The repository contains large art source files; a ZIP download or an incomplete LFS checkout may not include usable asset contents.

With `game/level_editor/level_editor.tscn` active, **F5** or **F6** opens the first level in the editor. Select a wave on the right, place enemies on the board, then save or playtest in the same window. Additional standalone scenes include `game/shop/shop_scene.tscn` and `game/runes/catalog_preview.tscn`.

### Roadmap and planned Devin work

1. Stabilize the integrated camp, deployment, combat, enemy-intent, and level-editor prototype through playtesting.
2. Complete encounter progression, collector outcomes, and the return-to-camp reward/economy loop.
3. Expand automated regression coverage for combat, terrain interactions, equipment, and save/load boundaries; fix bugs found during playtesting.
4. Profile rendering and resource loading, validate Windows/macOS behavior, and prepare repeatable builds and releases.

We would like Devin to help with **gameplay implementation, bug fixing and QA, automated testing, performance analysis, and build/release workflows**, following the existing design documents and project conventions. This is a proposed use of Devin, not a claim of program approval or completed Devin work.

### Project navigation and verification

| Location | Purpose |
| --- | --- |
| [game/](game/) | Godot project and runtime resources |
| [tests/](tests/) | Automated checks and visual review scenes |
| [Design documents](docs/design/) | Game rules, design notes, and references, primarily in Chinese |
| [Project structure](项目结构.md) | Architecture and entry-point responsibilities |
| [AGENTS.md](AGENTS.md) | Development conventions and verification commands |
| [Requirements](docs/requirements.md) | Game Jam requirements and collaboration notes |
| [Asset credits](docs/art/library/CREDITS.md) | Third-party sources and attribution records |

Example checks, run from the repository root with `godot` on your PATH:

```sh
godot --headless --editor --path game --import
godot --headless --path game --script ../tests/expedition_test.gd
godot --headless --path game --script ../tests/economy_test.gd
godot --headless --path game --script ../tests/crest_maps_test.gd
```

Rendering and interaction checks require a graphical session; see `AGENTS.md` for their individual commands. Test availability is not a claim that every check was rerun for this documentation update.

### Credits and development tools

The project uses Godot, Blender, and Pixelorama. OpenAI Codex has assisted with code, tests, documentation, and asset integration under the developer's direction. Asset-specific sources, modifications, and AI-origin information are recorded in the art documentation. Third-party assets retain their own licenses; this README does not relicense them.

## 简体中文

### 游戏介绍

《WATCHKEEPERS · 守望者》是一款独立开发的 Game Jam 战棋项目，使用 **Godot 4.7.2 标准版与 GDScript**。玩家率领小队深入地精领地，在 8×8 棋盘上保护水晶采集器，并将资源带回营地。游戏围绕站位、地形、武器搭配与敌方意图预判展开。

视觉采用像素表现，角色与动画使用 3D 制作后转为 2D 的流程。规划中的核心循环为：

**准备装备 → 部署队伍 → 守护采集器 → 携带水晶粉尘回营 → 缴税与强化装备 → 再次出征。**

本仓库由原开发仓库 `16days` 更名为 **Watchkeepers**，保留原有开发历史。

### 核心特色

- **守护目标：** 战术决策围绕保护脆弱的采集器展开，而不只是消灭敌人。
- **地形参与决策：** 水、草、沙、岩石与地洞形成不同战术条件。
- **灵活的队伍构筑：** 武器、纹章与符文共同影响配装和战斗选择。
- **生存与成长取舍：** 水晶粉尘既用于购买、强化，也用于承担王国税收。

以上是游戏设计方向，完整循环仍在开发中。

### 开发状态

**早期原型，持续开发中，尚非完整发行版本。**

当前 main 包含营地场景、统一战场与地形效果、移动及武器选格、伤害结算、采集器工作／受损／摧毁三态表现、基础地精规划与攻击预告、开局部署、同窗口试玩的关卡编辑器、经济计算、商店与锻造系统、装备联动及专项测试。

营地可连续体验首岛五关。首战回营只有艾琳；精灵和德鲁伊在第二关战中支援，第二关结算后才加入营地。第五关以全员存活为通关条件，第 2 至第 4 回合会逐排塌陷并震屏。每关均可在关卡编辑器独立打开、修改与试玩。[首岛五关审查清单与实机画面](docs/reviews/first-island/README.md)

目标平台为 **Windows PC 与 macOS**。这是开发目标，不代表已经完成双平台发行验收。

### 运行游戏

安装 Git、Git LFS 和 Godot 4.7.2 标准版，按上方英文部分的克隆命令下载项目并执行 `git lfs pull`。

在 Godot 中导入 `game/project.godot`，等待资源导入完成后按 **F5**。在像素海报上选「新游戏」，镜头从金色王都进入《御前会议》。点击画面或按 Enter 逐格展开两页漫画，已出现的格子保留在原稿位置。对白和内心独白逐字显示并间隔轻响，地点和人物介绍直接显示。两页播完直接进入第一关部署。战役途中选「继续」回到营地。通关后选「继续」重播结局四格漫画，在致谢页点「返回标题」后可以再次观看。营地和战场按 **Esc** 打开设置，子页按 **Esc** 返回上一级。营地设置里的「主菜单」会保存当前营地进度并回到标题。独立战斗场景为 `game/battle/battle_scene.tscn`。仓库包含较大的美术源文件，直接下载 ZIP 或未完整拉取 LFS 可能拿不到可用的资源内容。

选中 `game/level_editor/level_editor.tscn` 按 **F5** 或 **F6**，直接编辑第一关。在右侧「出怪波次」切换开场和各轮增援，点敌人图标、点出生格，再点「保存」或「试运行」。也可打开 `game/shop/shop_scene.tscn` 或 `game/runes/catalog_preview.tscn`，按 **F6** 分别运行商店与符文预览。

### 路线图与 Devin 协作需求

1. 通过试玩稳定已经整合的营地、部署、战斗、敌方预告与关卡编辑器原型。
2. 补齐相遇进程、采集器结果与回营奖励／经济循环。
3. 扩充战斗、地形交互、配装和存取边界的自动回归测试，修复试玩问题。
4. 分析渲染及资源加载性能，验证 Windows／macOS 行为，建立可重复的构建与发布流程。

希望 Devin 在既有策划与工程约定下，协助**玩法实现、缺陷修复与 QA、自动化测试、性能分析和构建发布**。这里描述的是计划中的使用方向，不表示已经获批开发者计划或已有 Devin 完成的成果。

### 文档、验证与来源

开发前先读[项目结构](项目结构.md)、[开发约定](AGENTS.md)与[主策划](docs/design/游戏设计文档.md)。正式工程位于 [game/](game/)，测试位于 [tests/](tests/)，参赛与协作要求见 [docs/requirements.md](docs/requirements.md)。

[Dora 接入与本地检查记录](docs/reviews/submission-20261206/README.md)

上方英文部分提供从仓库根目录运行的基础验证命令。真实渲染与输入检查需要图形环境，具体入口见 `AGENTS.md`；列出命令不代表本次文档更新重新执行了全部游戏测试。

项目使用 Godot、Blender 与 Pixelorama。OpenAI Codex 按开发者要求辅助编写代码、测试、文档及接入素材；逐项来源、修改和 AI 来源信息记录于美术文档。第三方素材保留原有许可证，署名见[素材来源与致谢](docs/art/library/CREDITS.md)，本 README 不改变其授权。

</details>
