# 仓库目的

本仓库用于开发和验证一款以守望为主题的单人 Game Jam 回合制战棋。使用 Godot 4.7.2 标准版和 GDScript。开发前必须先读 [项目结构](项目结构.md)、[README](README.md) 与[主策划](docs/design/游戏设计文档.md)，按本次任务查阅对应系统和附件。

## 文件归属

- `game/` 是 Godot 资源根。场景、运行时脚本、配表和已确认的游戏资产都放在这里。`res://` 从本目录起算。
- `tests/` 放测试脚本、测试场景和测试专用数据。测试加载正式工程资源，正式场景和脚本只依赖游戏目录内的资源。
- `game/art/` 保存跨系统复用的视觉资源与纯展示组件；`game/battle/art/` 保存战斗专用贴图、遮罩、图集及授权。二者不承载战斗规则或整场场景入口。
- `game/battle/terrain/` 保存地形渲染脚本、Shader 与世界场景；`game/battle/presentation/` 负责像素视口与显示。综合地形展示入口是 `game/battle/terrain_scene.tscn`，目前是视觉集成，尚未接入护采回合规则。
- 战场唯一入口为 `game/battle/terrain_scene.tscn`，F5/F6 使用同一场景。格子分布只放 `board/default_board.tres`，运行时通过 `BoardState.set_cell` 更新。禁止每新增地形/效果就复制 world 或 preview；测试注入状态复用唯一入口。旧专项预览已归档为 `tests/battle/archive/` 下不可运行的文本，不由游戏资源引用。`docs/art/` 保存可编辑原件、来源、审阅图和制作记录，不作为运行依赖。
- `D:/16days-art-review` 是 Git 工作区名，不是 art 资源目录。不得因工作区名判断模块归属。当前渲染层由 BattleWorld 组合地面、草/燃烧与部署覆盖组件，禁止恢复 base→water→sand→grass→burning 继承链；不得在地形渲染层新增伤害、回合、熄灭或蔓延规则。
- `docs/design/` 保存作者 Obsidian 原稿的仓库快照。同步时保留文件名、空白设计稿和附件引用，核对内容。先确认最新版本，避免异端旧副本覆盖作者的新改动。参考手册用于研究《陷阵之志》；本作规则以作者策划为准。
- `docs/requirements.md` 记录参赛要求和双端分工。Godot 缓存及本机导出成品留在版本库外。

## 实现与协作

### Fab 角色参考素材

- 我的 Fab 素材库里有很多素材，可以作为角色制作参考。
- 下载到本仓库且允许共享的 Fab 素材与其他现成素材统一放在 `art-library/sources/` 的对应分类，保留原始来源和许可文件，参与 Git 同步。
- 角色按作者讨论稿与后续确认共同推进；当前方向为 3D 制作流程转 2D，露出脑袋，优先寻找现成角色及独立部件。
- 2026-11-29，作者后续要求先取消素材及工程的忽略，供 Windows 同步；本文件也恢复 Git 跟踪。先前本地忽略约定已被此要求替代。

### 免费现成素材与美术资源库（作者 2026-11-29 明确要求）

- **不得自行制作素材。** 默认从现成的 3D、2D 素材网站及作者已有资源中查找、复用，不自行建模、绘画、程序拼装或 AI 生成替代素材。后续只有作者明确授权某项原创制作时才能例外。既有纹章制作记录不构成对新素材自行制作的授权。
- **默认只找免费且允许商用的素材。** 不限网站、2D/3D 或完整程度，免署名和需要署名均可。优先 CC0、CC BY 等授权明确的资源；其他免费商用许可也可列为候选，逐项记录修改、署名、再分发及相同方式共享等要求。收费/订阅素材不作为默认候选。免费展示、免费下载、royalty-free 不能直接当作免费商用，NC、仅个人使用、来源不明者不进入可用库。
- **质量和局部复用优先。** 找精美且适合项目的现成素材，可以分别选择身体、头、头发、斗篷、鞋、武器、贴图及动作，不要求整套人物完全符合。向作者展示预览、作者与来源、许可证、可取部件、主要差异和待检查项，不自行决定最终组合。作者认可的外观方向持续沿用。
- **候选可以先下载入库。** 查明免费商用授权后，可自主从原作者/官方页面下载候选供检查，无需反复询问下载许可。下载、外观认可、技术验收、正式接入、提交发布分别记录，下载不代表定稿或允许正式接入。仅检查及适配已确认素材所需的导入、格式转换、材质接线、绑定修复、动作重定向和 3D 转 2D 导出可按任务授权进行；改变造型、配色或新增美术仍需作者确认。
- **素材与工程分开，当前均同步到 Git。** 作者明确更正为开发阶段需要让 Windows 拉到素材和工程，不再整体忽略素材库。原包/原始文件放 `art-library/sources/`，外观已确认且技术已验收的成品放 `art-library/ready/`；`.blend`、`.pxo`、绑定、动画、渲染工程、导出参数及修改记录单独放 `art-work/`。各目录按 `2d/`、`3d/`、`shared/` 与资源类别分类，用同一素材 ID 关联，原件不覆盖。上述目录参与提交与推送。成品适用用途须明确，静态渲染可用不等于骨骼动画可用。正式运行资源经确认后放到 `game/art/` 对应目录。
- **当前不忽略素材、工程或归档。** 收尾归档需要另按作者届时要求处理，不提前移入忽略目录。需要归类保存时可使用 `art-library/archive/`，仍参与 Git 同步。若将来明确要求停止共享，先确认双端已有可恢复副本及赛事交付依赖，再执行；`.gitignore` 不会自动停止跟踪已提交文件，迁移也不清除 Git 历史，不得擅自改写历史。Godot 的 `.godot/` 缓存和系统 `.DS_Store` 继续忽略。
- **来源与分发权限。** 来源清单、候选状态和署名记录放在 `docs/art/library/`。免费商用不等于允许公开分发原始素材，提交原包前核对该项；第三方素材保留原许可证，不统一改成项目代码的 MIT/AGPL 或原创资产许可。`AGENTS.md` 与 `docs/art/library/README.md` 均同步到 Git，保证 Mac 与 Windows 使用相同约定。
- **每项都可追溯。** 使用 `docs/art/library/ASSET_TEMPLATE.md` 记录素材名、作者、原始页面、许可证名称/版本/链接、核对日期、下载文件及 SHA-256、使用部件、修改、工程与成品位置、AI 标记、外观和技术状态。下载时保存包内 LICENSE/README/署名文件，缺少时保存授权页面证据并注明来源。不能只写作者姓名替代全部许可义务。
- **统一署名与参赛声明。** 候选登记在 `docs/art/library/CANDIDATES.md`，实际采用时更新 `docs/art/library/CREDITS.md`，按许可证列出作者、素材名、来源、许可及修改说明，并同步最终作品致谢/随包声明。CC0 也保留内部来源记录。AI 生成来源如实记录并按赛事要求申报，用户选中的第三方 AI 素材不等于允许助手自行生成素材。
- **精灵参考与角色动作。** 作者认可 `FENWILLOW // The Meadowlight Wanderer` 的外观，随后表示不适合直接拿来制作；当前保留为外观参考，优先另找已绑定角色、独立部件与可复用骨骼动作。该精灵来自 Sketchfab 作者 `6 (@Atahan3D)`，2026-11-29 页面标注 CC BY 4.0（不是 CC0）、Generated with AI、约 2M 三角面；骨骼、拆件、材质和动作均待实查。详情见 `docs/art/library/records/fenwillow.md`，新候选见 `docs/art/library/records/character-animation-search-20261129.md`。人体动作重定向不等于披风/头发自动获得摆动，也不等于本作悬浮武器动作已完成，须分别核对。

### 纹章逐枚人工审核（作者 2026-11-27 明确要求）

- **图层归属必须逐层检查（作者 2026-11-27 补充）**：不能以合成图颜色正确代替分层正确。圆盘底色、背景纹样、圆盘高光阴影、主体与主体明暗分别归层；底端补齐像素的暗色属于圆盘阴影层，不能混入放射纹、云、风或人物层。不同纹章的层序不相同，脚本必须按图层名称或明确语义定位，禁止用固定层号猜测。保存后回读 PXO 的全部图层，检查轮廓外杂点、背景纹样与边框交叠、底边暗色归属，以及合成结果与 PNG 一致；同时目视检查全图层联系表。缺一项不得声称图层检查完成。

- 已通过的是 Pixelorama 制作、法线／扫光及悬停交互流程，不代表后续纹章的造型、配色或视觉效果自动通过。
- 每枚纹章先提供可编辑样稿，由作者人工审核具体外观与效果；根据作者明确给出的造型、颜色和修改意见逐项调整，再交回审阅。不能以一键生成、技术测试通过或上一枚通过代替本枚视觉确认。
- 复用已确认圆盘时应区分结构与配色：结构可以沿用，不能据此把普通纹章的配色当作其他纹章已确认的配色。配色由作者指定／确认后修改。
- 未经本枚纹章的明确视觉确认，不自行定稿、替换正式资源、接入正式界面或发版。视觉确认与提交／发布授权分别核对，不从流程通过推导发布授权。
- 天空纹章的高饱和蔚蓝天空与洁白云朵背景已获作者认可（sky-v2），后续保留这四个背景层。作者否定 sky-v3 的飞翔天使造型，要求参考中世纪宗教绘画的圣天使，并授权尝试安杰利科方向的金色圆光、白色长袍与浅色展开羽翼；看过 `docs/art/crests/sky-v4/` 后评价“还凑合吧下一个纹章”，本版暂留，继续下一枚守望者纹章。此评价不等于提交、正式接入或发布授权；下一枚的具体造型与配色仍由作者指定／确认。

- 按已确认规则实现，用中文解释可调字段的用途、单位和倍率。策划中的试算值保留试算标识。新增玩法、文案或美术方案先与作者讨论。
- 营地持有角色和装备实例；出征成功后向战斗提供队伍快照。场景负责输入与展示，数值计算使用 `game/economy/` 中的规则和配表，测试直接调用同一实现。
- 修改前核对当前分支与工作树。Mac 与 Windows 的协作使用提交号报告已测版本，涉及共享工程配置时同步变更。提交 AI 生成内容时更新相应开发记录，方便赛后整理声明。

## 从仓库根目录验证

以下命令假设 Godot 4.7.2 标准版在终端中的命令名为 godot。也可用本机 Godot 可执行文件的路径替换它。

```sh
godot --headless --editor --path game --import
godot --headless --path game --quit
godot --headless --path game --script ../tests/expedition_test.gd
godot --headless --path game --script ../tests/economy_test.gd
godot --headless --path game --script ../tests/crest_maps_test.gd
godot --path game --script ../tests/crest_render_preview.gd
godot --path game --script ../tests/crest_hover_test.gd
```

出征与经济测试分别输出失败数，预期均为 0，进程退出码为 0。新增用例放进 tests/，并在此补上运行入口。导出运行与跨平台验收另记平台、Godot 版本和提交号。

纹章贴图测试预期 `failures=0`。`crest_render_preview.gd` 需真实图形渲染，不能加 `--headless`；可通过 `CREST_CAPTURE_DIR` 指定帧输出目录。交互审阅运行 `godot --path game res://../tests/crest_glint_live.tscn`，空格暂停／继续，R 重播。


战场结构验证：`godot --path game --script ../tests/battle/terrain_structure_test.gd`，验证单入口、格子状态变化、燃烧恢复、状态隔离并输出截图，预期 `Terrain structure failures=0`。

缩放验证：`godot --path game --script ../tests/boundary_viewport_test.gd`，保留 Mac 的边界可见范围与整数倍率修复，预期 `Boundary viewport failures=0`。

新增入口、职责或数据接口时，必须同步根目录 `项目结构.md`。正式运行资源不得引用 tests/docs。

路线 C 裂纹是作者在本会话明确授权的程序化 Shader 试验（2026-11-29），含烟尘可视化，外观待审阅。运行 `godot --path game --script ../tests/battle/ground_crack_test.gd` 验证完整播放、无效格拒绝和地形状态不变。


商店场景回归：`godot --headless --path game --script ../tests/shop_scene_test.gd`，检查正式 `game/shop/shop_scene.tscn` 货品加载、经济表报价、锁定、刷新、购买信号及余额不足保护。预期 `Shop scene test failures: 0`。
攻击交互样稿也复用唯一入口，由 `show_attack_interaction` 开关控制，不能复制新预览。真实输入验证：`godot --path game --script ../tests/battle/attack_interaction_test.gd`，预期 `Attack interaction failures=0`。


地洞视觉试样：`surface = "pit"`，默认(2,6)。`terrain/pit/pit_layer.gd` 用一张格子数据图和一个多边形绘制所有洞，位于地面之上、对象与提示之下；`parallax_pit.gdshader` 改编自 binbun 的 CC0 Parallax mapping，固定等轴视角替代3D观察向量，保留层叠、噪声及流动，适配像素与土色。未接坠落死亡/移动规则。验证命令：`godot --path game --script ../tests/battle/pit_scene_test.gd`。

三操作球与移动范围试样验证：godot --path game --script ../tests/battle/movement_balls_test.gd，预期 Movement balls failures=0。临时三点移动预算，不代表正式回合接入。

状态图标试样验证：godot --path game --script ../tests/battle/status_icons_test.gd，预期 Status icons failures=0。

武器选择范围UI验证：godot --path game --script ../tests/battle/weapon_targeting_test.gd，预期 Weapon targeting failures=0。

行动反馈验证：godot --path game --script ../tests/battle/action_feedback_test.gd，预期 Action feedback failures=0。

### 确认后执行（作者 2026-11-29 明确要求）
作者确认方向或说“继续”“去”后，直接执行当前已授权工作，给出实际结果；不得连续只复述计划或用“下一步会做”结束。若存在真实阻碍，说明已完成部分、具体阻碍及仍缺的内容，不把搜索到参考说成已完成素材或场景。

水晶采集器是本会话明确授权的例外：作者认可选定收集器结构，并要求找贴图或自行制作，先完成工作态；允许在此模型上补贴图、晶体和工作动画并接入原战场审阅。场内先缩至初版 80%，随后再按意见缩至 68%，并缩短上管直段、为罐内晶体增加独立遮罩发光 Shader。该授权不扩展到其他原创素材。工作态验证：`godot --path game --script ../tests/battle/crystal_collector_test.gd`，预期 `Crystal collector failures=0`；真实输入回归需可见窗口，隐藏窗口的鼠标 warp 不可靠。

作者随后明确要求补齐受损/摧毁，并更正受损方向为“管子和玻璃裂开，往外冒气”。允许在同模型上派生裂纹、气流和残骸。三态已由 collector_state 驱动，同一入口底部菜单或 5/6/7 审阅；不据此改 GDD 血量或增加复活规则。原采集器测试已扩展为三态、实际泄气像素和效果清理检查；-- --review 直接打开受损态。
