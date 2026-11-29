# 守望题材战棋开发仓库

使用 Godot 4.7.2 标准版和 GDScript 开发的单人 Game Jam 战棋。玩家率队进入地精领地，保护水晶采集器，回营后缴税、配装并准备下次出征。游戏名待定，`16days` 是仓库名。

| 入口 | 用途 |
| --- | --- |
| [game/](game/) | 正式 Godot 工程。用编辑器导入 [game/project.godot](game/project.godot) |
| [tests/](tests/) | 无窗口运行的自动测试，独立于游戏资源目录 |
| [docs/design/](docs/design/) | 作者的策划、战斗流程图、开发日志和参考资料。从[游戏设计文档](docs/design/游戏设计文档.md)开始 |
| [AGENTS.md](AGENTS.md) | 开发约定、测试命令与设计同步方式 |
| [参赛要求与分工](docs/requirements.md) | 比赛交付及双端协作 |

当前已实现营地配装、出征校验和经济试算。主场景为空入口。调数值可打开[经济配表](game/economy/prototype.tres)，在 Godot Inspector 中查看中文备注。

柜台单独预览可打开 [counter_preview.tscn](game/shop/counter_preview.tscn) 后按 F6。当前展示补上独立背板的正面空柜，按原层组合、最近邻采样与整数倍率显示；[counter_normal_preview.tscn](game/shop/counter_normal_preview.tscn) 单独检查柜体法线的实时移动光效果。背板与法线效果待作者审阅。作者已选择 A 型带盖陈列盒并要求红绒凸起软包，单件原层、法线和 Godot 审阅入口见 [陈列盒样稿](docs/art/shop/display-box-v2/README.md)，尚未采用为正式商店资产。

柜台与盒子的已确认结构基础见 [铰链、锁扣与轻木纹预览](docs/art/shop/counter-material-review-v3/README.md)：上下各四只空盒，按作者要求补齐盒子铰链和前沿锁扣，柜体增加少量顺纹纹理。底色与法线在 Pixelorama 分层保存，由 Godot 计算四档像素照明及接缝光影。2026-11-29，作者认可本版外观，作为后续商店部件的基础。此前组合预览保留为历史对照。

商店背景最新独立组合见 [原货架结构与同源木纹 v3](docs/art/shop/background-review-v3/README.md)。打开 [background_review.tscn](game/shop/background_review.tscn) 后按 F6：保留原货架与立柱，中层避让木柱；顶部天花板在最底层，吊灯、火苗、实时光影各自独立。前柜采用同源配色与木纹，背景下移消除缝隙，右侧预留交易按钮区。空格暂停、S 比较投影、1 查看底色、N 查看法线、0 恢复；整体效果待作者视觉确认。

当前地景预览入口为 [水面与光幕场景](game/battle/water_study/preview.tscn)，在编辑器打开后按 F6 运行。W 切换水面，空格暂停水纹，1／2 切换水域布局。

符文全套预览可打开 [catalog_preview.tscn](game/runes/catalog_preview.tscn) 后按 F6，显示锋锐、价值、逆转、烈焰、牵引五枚宝石符文。各枚的配色与刻印为本轮审阅方案，独立外观场景在 [game/runes/types/](game/runes/types/)。

## 开发记录

2026-11-24，作者提供角色、武器、纹章与出征规则。OpenAI Codex 根据这些规则编写营地模块、测试与工程配置，并运行 Godot 无窗口测试。
2026-11-25，Codex 按作者确认的经济规则编写配置和测试，整理工程目录并同步策划原稿。

2026-11-29，Codex 按作者要求删除旧森林战场的运行场景、脚本、Shader、专属贴图及对应测试，更新预览入口。旧美术源稿与审阅记录标注为历史资料。

2026-11-29，Codex 按作者反馈派生 Quaternius 已选货架与棚布部件，保存 Pixelorama 独立底色／法线层，编写商店组合、实时投影与烛火适配代码。来源、许可、实际检查和 AI 辅助修改范围记录于背景 v2 审阅文档；未接入正式主场景。

2026-11-29，作者否定背景 v2 的去柱拉宽与纹理处理后，Codex 按作者截图恢复原货架比例与立柱，使用 Pixelorama 将同源木纹适配至柜体原层，整理独立天花板／吊灯／火苗／实时光影节点并核对实机。记录见背景 v3；旧认可原件保留。
