# WATCHKEEPERS · 守望者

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

The camp runs five consecutive first-island missions. The two companions join after the first expedition, and the last two missions introduce earthquake chasms. Each map also opens independently in the level editor. [Mission review and screenshots](docs/reviews/first-island/README.md)

Target platforms are **Windows PC and macOS**. This is a development target, not a claim that a release has passed complete testing on both platforms.

### Run the game

Install Git, Git LFS, and Godot 4.7.2 Standard, then clone with the large assets:

```sh
git lfs install
git clone https://github.com/v286kbqyhp-bot/Watchkeepers.git
cd Watchkeepers
git lfs pull
```

Import `game/project.godot` in Godot, let resource importing finish, and press **F5**. On the pixel-art poster, **新游戏** follows the golden capital into the opening comic. Click or press Enter to reveal the two comic pages panel by panel; each panel stays in its original position. Dialogue types with sparse character sounds, while captions appear immediately. The prologue enters first-mission deployment directly. **继续** loads the last camp checkpoint directly. Press **Esc** in the camp to return to the title. The standalone battle scene is `game/battle/battle_scene.tscn`. The repository contains large art source files; a ZIP download or an incomplete LFS checkout may not include usable asset contents.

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

营地可连续体验首岛五关。首战回营后两位同伴加入，最后两关引入地震断层。每关均可在关卡编辑器独立打开、修改与试玩。[首岛五关审查清单与实机画面](docs/reviews/first-island/README.md)

目标平台为 **Windows PC 与 macOS**。这是开发目标，不代表已经完成双平台发行验收。

### 运行游戏

安装 Git、Git LFS 和 Godot 4.7.2 标准版，按上方英文部分的克隆命令下载项目并执行 `git lfs pull`。

在 Godot 中导入 `game/project.godot`，等待资源导入完成后按 **F5**。在像素海报上选「新游戏」，镜头从金色王都进入《御前会议》。点击画面或按 Enter 逐格展开两页漫画，已出现的格子保留在原稿位置。对白和内心独白逐字显示并间隔轻响，地点和人物介绍直接显示。两页播完直接进入第一关部署。选「继续」直接读取上次的营地进度。营地主界面按 **Esc** 可回标题页。独立战斗场景为 `game/battle/battle_scene.tscn`。仓库包含较大的美术源文件，直接下载 ZIP 或未完整拉取 LFS 可能拿不到可用的资源内容。

选中 `game/level_editor/level_editor.tscn` 按 **F5** 或 **F6**，直接编辑第一关。在右侧「出怪波次」切换开场和各轮增援，点敌人图标、点出生格，再点「保存」或「试运行」。也可打开 `game/shop/shop_scene.tscn` 或 `game/runes/catalog_preview.tscn`，按 **F6** 分别运行商店与符文预览。

### 路线图与 Devin 协作需求

1. 通过试玩稳定已经整合的营地、部署、战斗、敌方预告与关卡编辑器原型。
2. 补齐相遇进程、采集器结果与回营奖励／经济循环。
3. 扩充战斗、地形交互、配装和存取边界的自动回归测试，修复试玩问题。
4. 分析渲染及资源加载性能，验证 Windows／macOS 行为，建立可重复的构建与发布流程。

希望 Devin 在既有策划与工程约定下，协助**玩法实现、缺陷修复与 QA、自动化测试、性能分析和构建发布**。这里描述的是计划中的使用方向，不表示已经获批开发者计划或已有 Devin 完成的成果。

### 文档、验证与来源

开发前先读[项目结构](项目结构.md)、[开发约定](AGENTS.md)与[主策划](docs/design/游戏设计文档.md)。正式工程位于 [game/](game/)，测试位于 [tests/](tests/)，参赛与协作要求见 [docs/requirements.md](docs/requirements.md)。

上方英文部分提供从仓库根目录运行的基础验证命令。真实渲染与输入检查需要图形环境，具体入口见 `AGENTS.md`；列出命令不代表本次文档更新重新执行了全部游戏测试。

项目使用 Godot、Blender 与 Pixelorama。OpenAI Codex 按开发者要求辅助编写代码、测试、文档及接入素材；逐项来源、修改和 AI 来源信息记录于美术文档。第三方素材保留原有许可证，署名见[素材来源与致谢](docs/art/library/CREDITS.md)，本 README 不改变其授权。
