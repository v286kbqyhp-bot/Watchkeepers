# 守望题材战棋开发仓库

使用 Godot 4.7.2 标准版和 GDScript 开发的单人 Game Jam 战棋。玩家率队进入地精领地，保护水晶采集器，回营后缴税、配装并准备下次出征。游戏名待定，`16days` 是仓库名。

| 入口 | 用途 |
| --- | --- |
| [game/](game/) | 正式 Godot 工程。用编辑器导入 [game/project.godot](game/project.godot) |
| [tests/](tests/) | 自动测试与专项视觉预览，独立于游戏资源目录 |
| [docs/design/](docs/design/) | 作者的策划、战斗流程图、开发日志和参考资料。从[游戏设计文档](docs/design/游戏设计文档.md)开始 |
| [AGENTS.md](AGENTS.md) | 开发约定、测试命令与设计同步方式 |
| [参赛要求与分工](docs/requirements.md) | 比赛交付及双端协作 |

**AI 开工先读 [项目结构](项目结构.md)。** 当前主入口是统一战场视觉展示；营地配装、出征校验和经济试算模块仍保留，尚未串成完整游戏。调数值可打开[经济配表](game/economy/prototype.tres)，在 Godot Inspector 中查看中文备注。

柜台单独预览可打开 [counter_preview.tscn](game/shop/counter_preview.tscn) 后按 F6。当前展示补上独立背板的正面空柜，按原层组合、最近邻采样与整数倍率显示；[counter_normal_preview.tscn](game/shop/counter_normal_preview.tscn) 单独检查柜体法线的实时移动光效果。背板与法线效果待作者审阅。作者已选择 A 型带盖陈列盒并要求红绒凸起软包，单件原层、法线和 Godot 审阅入口见 [陈列盒样稿](docs/art/shop/display-box-v2/README.md)，尚未采用为正式商店资产。

柜台与盒子的已确认结构基础见 [铰链、锁扣与轻木纹预览](docs/art/shop/counter-material-review-v3/README.md)：上下各四只空盒，按作者要求补齐盒子铰链和前沿锁扣，柜体增加少量顺纹纹理。底色与法线在 Pixelorama 分层保存，由 Godot 计算四档像素照明及接缝光影。2026-11-29，作者认可本版外观，作为后续商店部件的基础。此前组合预览保留为历史对照。

商店背景最新独立组合见 [原货架结构与同源木纹 v3](docs/art/shop/background-review-v3/README.md)。打开 [background_review.tscn](game/shop/background_review.tscn) 后按 F6：保留原货架与立柱，中层避让木柱；顶部天花板在最底层，吊灯、火苗、实时光影各自独立。前柜采用同源配色与木纹，背景下移消除缝隙，右侧预留交易按钮区。空格暂停、S 比较投影、1 查看底色、N 查看法线、0 恢复；整体效果待作者视觉确认。

战场唯一入口为 [terrain_scene.tscn](game/battle/terrain_scene.tscn)，F5 与 F6 使用同一场景。水、沙、草、燃烧和绿色部署格由 [地图数据](game/battle/board/default_board.tres) 驱动。修改格子属性即可更换效果；不再创建专项 world/preview。当前地图仍为视觉验证布局，未接入角色部署及回合玩法。结构与扩展方式见 [项目结构](项目结构.md)，历史专项预览已转为不可运行文本归档。

符文全套预览可打开 [catalog_preview.tscn](game/runes/catalog_preview.tscn) 后按 F6，显示锋锐、价值、逆转、烈焰、牵引五枚宝石符文。各枚的配色与刻印为本轮审阅方案，独立外观场景在 [game/runes/types/](game/runes/types/)。

## 双端素材同步

大型原始素材使用 Git LFS。两端先安装 Git LFS，首次拉取执行 `git lfs install`，再执行 `git pull` 与 `git lfs pull`，避免只拿到指针文件。`.gitattributes` 与原始素材一同提交；普通 Godot 缓存不参与同步。

## 开发记录

2026-11-24，作者提供角色、武器、纹章与出征规则。OpenAI Codex 根据这些规则编写营地模块、测试与工程配置，并运行 Godot 无窗口测试。
2026-11-25，Codex 按作者确认的经济规则编写配置和测试，整理工程目录并同步策划原稿。

2026-11-29，Codex 按作者要求删除旧森林战场的运行场景、脚本、Shader、专属贴图及对应测试，更新预览入口。旧美术源稿与审阅记录标注为历史资料。

2026-11-29，Codex 按作者反馈派生 Quaternius 已选货架与棚布部件，保存 Pixelorama 独立底色／法线层，编写商店组合、实时投影与烛火适配代码。来源、许可、实际检查和 AI 辅助修改范围记录于背景 v2 审阅文档；未接入正式主场景。

2026-11-29，作者否定背景 v2 的去柱拉宽与纹理处理后，Codex 按作者截图恢复原货架比例与立柱，使用 Pixelorama 将同源木纹适配至柜体原层，整理独立天花板／吊灯／火苗／实时光影节点并核对实机。记录见背景 v3；旧认可原件保留。

2026-11-29，按作者要求先保存并推送 Mac 工作区，再将 Windows 的 `codex/forest-laser-boundary` 目录整理合入 `main`。沿用新的地形／美术／显示／测试分层，保留 Mac 素材库、商店与符文记录，以及已删除旧森林运行样片的状态。大文件改用 Git LFS 同步。

本次合并在 Mac / Godot 4.7.2 / Compatibility 下完成导入和主入口检查；出征、经济、纹章贴图、地形结构与八尺寸边界缩放检查均为零失败。综合预览的沙纹未达到 Windows 留存截图的显示效果；相关沙地 Shader 与 Windows 分支一致，差异原因待核查，未将本轮标为跨平台视觉验收通过。Windows 后续地图结构改动尚待推送后再次合入 `main`。

2026-11-29，Codex 基于 main 58645ba，按作者要求将战场整理为单入口、统一格子数据与独立显示组件，移除地形继承链及重复预览，补充 AI 必读结构约定；保留 Mac 素材与缩放修复。
