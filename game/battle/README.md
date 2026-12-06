# 战场模块

2026-12-06 战场左上「设置」和 Esc 打开同一书页，部署、瞄准、援军对白和结算可用。设置内的 Esc 逐层返回，右键取消瞄准。关卡编辑器另有同款入口，试玩底栏用「<」返回草稿。

2026-12-05 出征和同窗试玩共用 `presentation/battle_transfer.gd`。部署时每个可用采集格先露出矿晶。点「传送」后，光束从上方落地并展开，采集器在矿晶上方显形，队员在各自部署格显形。最后一束消失后进入首轮敌方行动。战斗结束后，完好的采集器带走矿晶并随场上的友方倒放撤离，结算牌随后落下。[实机回放](../../docs/reviews/battle-transfer/README.md)

2026-12-04 编辑／战斗边界更新：编辑器不再有战斗底栏、移动／攻击操作、敌方单步按钮或“退出编辑恢复战斗”模式。玩家通过白袍女、精灵、德鲁伊三人图标配置属性，并勾选本关出战名单；地图只摆敌人与地形。LevelData v2 的 `player_party` 无坐标，试玩时再部署。旧 v1 玩家位置迁入名单并丢弃坐标，属性保留。只有独立试玩副本可以进行回合行动，返回编辑不回写配置。此条覆盖下方历史 GM 试跑描述。[实现与验证](../../docs/art/battle/editor-party-20261204/README.md)

2026-12-04 的试玩从部署开始，接着敌人走位、公布攻击和增援，到第四回合结束。首轮动图、当前攻击顺序与撤回操作见[试玩记录](../../docs/research/itb-reinforcements-20261204/README.md)。下方按日期保留早期试样记录。

当前补充（2026-12-01）：基础地精已接入3格移动、四方向相邻单格普攻及既有行走/攻击/受击/倒地动作，普攻没有推动。怪物能穿过角色但不能停在占用格，玩家仍被怪物阻挡；未选择玩家时点击地精只查看移动范围。采集器1血，命中后显示既有损毁状态。编辑器提供“基础地精预告”→玩家干预→“结算地精攻击”的两阶段试跑；完整回合/波次/胜负尚未接入。旧多地精技能方案已撤回，当前新增图标只有精灵、基础地精、德鲁伊。新版基础评分及试跑选择策略、验证和素材来源详见 [本轮检查](../../docs/art/battle/basic-goblin/README.md)；本段覆盖下方历史记录中“AI未接入”“地精占位”等旧状态。

AI 开工先读 [项目结构](../../../项目结构.md)与根目录 AGENTS.md。

正式入口：`res://battle/battle_scene.tscn`（F5）；关卡编辑入口：`res://level_editor/level_editor.tscn`（打开后 F6）。两者共享像素显示容器与 BattleWorld。正式场景的 `level` 属性默认读取 `res://levels/default_level.tres`，只生成运行副本，不加载 GM。

关卡文件包含地形和初始单位／属性／武器；编辑器负责打开、另存和当前窗口试运行；底部“返回编辑”恢复草稿，试玩修改不回写草稿。测试位于 `tests/`，按需加载对应入口。旧 terrain_scene 是薄兼容壳；default_board 仅保留历史布局，不再作为新关卡数据源。

- `board/`：运行时格子状态；通过 `set_cell` 更新。`../levels/` 保存关卡定义，`units/` 保存共用模板与单位实例逻辑。
- `battle_world.gd`：组合各显示组件，合并刷新，不计算战斗规则。
- `presentation/` 负责整数像素缩放、鼠标坐标转换和棋盘提示。选中的单位脚下显示一格半透明蓝色，绿色表示可移动或可部署的位置。
- `terrain/base/`：底图、外围花、光幕。
- `terrain/water/`、`sand/`：地面材质、岸线数据和水沙效果。
- `terrain/grass/`、`burning/`：独立草叶组件与燃烧材质。
- `art/terrain/`：贴图、遮罩、授权。
- `units/`：独立单位显示组件，当前包含水晶采集器；`art/units/` 保存其运行图集与授权。

不要新建各地形的 world.tscn 或 preview.tscn。新增效果在同一地图内改格子状态；战斗测试加载正式入口，GM 测试加载编辑入口；不复制 world。
正式战斗和试玩在进入时播放 0.9 秒光幕升起与原上射激光，部署期间保持可见；编辑草稿默认隐藏。`landscape.gd::set_boundary_active()` 只在隐藏变显示时重置动画，完成部署和普通刷新不重播。部署与回合由现有控制器负责，地形显示组件不承载规则。

默认地图仍沿用原视觉验证布局，不代表作者确认了关卡设计。旧演示角色、自动行走、自动点火不再藏在地形组件里。


路线 C 裂纹与烟尘由 `terrain/cracks/ground_crack_effect.gd` 绘制。关卡编辑时指向普通地面按 C 可播放 3.8 秒完整试样。试玩使用同一效果显示真实增援位置，敌方走完后与攻击箭头一起出现，堵洞时扬尘，出土后淡去。详见[增援与攻击顺序](../../docs/research/itb-reinforcements-20261204/README.md)。

运行中的攻击预告从地精已锁定的意图读取目标格，显示红色呼吸方框、感叹号和来源箭头。地形独立展示仍可从格子 `threatened` 字段读取静态样稿。


直立岩石试放：`BoardState.cells` 新增 `obstacle`（空字符串 / rock），独立于 surface 地面。默认地图在 (2,0)、(6,0) 放岩石；`BattleWorld.WorldObjects` 开启 Y 排序，岩石节点位于脚底格心，精灵相对脚底偏移。人物后续也应接入这个排序父节点，目前未新增人物。`obstacles/rock_view.gd` 只做显示；耐久、碰撞及受损碎裂未实现。验证：`godot --path game --script ../tests/battle/rock_scene_test.gd`。

当前打开默认显示攻击操作样稿：先选蓝色方块，再点底部攻击，指向绿色地精占位块；右键/Esc 取消。旧部署与意图覆盖暂时隐藏，通过显示容器 `show_attack_interaction=false` 可恢复。组件为 `presentation/attack_interaction.gd`，不新增场景，不结算伤害。

攻击箭头为红色宽带，悬停地精时尾部固定连接我方，循环整体渐隐后逐渐画向目标；`attack_lock_ring.gd` 是目标脚底的透视锁定圈，挂在单位下层，不新增场景入口。


地洞视觉试样：`surface = "pit"`，默认(2,6)。`terrain/pit/pit_layer.gd` 用一张格子数据图和一个多边形绘制所有洞，位于地面之上、对象与提示之下；`parallax_pit.gdshader` 改编自 binbun 的 CC0 Parallax mapping，固定等轴视角替代3D观察向量，保留层叠、噪声及流动，适配像素与土色。未接坠落死亡/移动规则。验证命令：`godot --path game --script ../tests/battle/pit_scene_test.gd`。


2026-11-29 洞口衔接修正：移除统一棕色洞壁。PitLayer 在地面后、洞层前使用一次 BackBufferCopy，Shader 读取当前地面实际颜色与纹理；最外沿保持原色，向内压暗并保留视差层。固定屏幕采样不包含后绘制的单位及提示。地图切回普通地面的测试再次通过。


草底地洞试样：`pit_ground = "grass"` 保留洞格的草地底纹，在地面 Shader 中绘制，再由洞层读取并向内压暗；未设置时沿用原普通地面。默认(2,6)开启草底；邻格(1,6)曾放置衔接测试长草，现按作者要求移除，恢复普通地面。该字段仅对 surface=pit 生效，不在洞内生成草叶。

2026-11-29 角色操作球试样：选中蓝色角色后弹出攻击、技能、取消三个直径44屏幕像素的黑色文字圆按钮，位于角色头顶上方；仅圆形命中范围消费点击，空隙仍用于地面移动。action_ball.gd 负责外观，attack_interaction.gd 负责输入。movement_overlay.gd 用单层绘制可达格，沿用部署绿色0～18%呼吸、悬停30%。临时移动预算3，四邻接BFS，试样排除水/洞/岩石/敌人格；点击可达格落位并扣路径格数，R恢复3点，取消不重置预算。尚未接入正式回合、技能或移动动画。脚本 tests/battle/movement_balls_test.gd 验证选中、移动、攻击按钮不移动角色、取消；-- --review 可留在交互状态，仍复用唯一战场入口。


沙尘参考适配：`terrain/sand/sandstorm_layer.gd` 与 `sandstorm.gdshader` 为 REKIEX MIT 雾算法的 2D 高度切片适配。单层绘制全部已触发格，z=5，覆盖单位而保留上层操作提示。`sand_dust: bool` 仅用于沙格，1.6 秒渐入，之后本场持续；重复触发不重新渐入。关卡编辑入口内鼠标指向沙格按 S 预览，当前移动样稿落到沙地也触发。正式移动路径经过、武器命中和禁攻规则尚未接入。测试：`godot --path game --script ../tests/battle/sandstorm_test.gd`。许可见同目录 SANDSTORM_LICENSE.md。

移动规则修正（覆盖旧预算说明）：movement_power=3 表示单次最多走3个四邻接格，moves_left=1 表示只有一次移动机会，走1格同样耗尽这次机会；重新选中不恢复。Z撤回最近一次已执行的移动，恢复位置和移动次数；R重置试样至初始位置、恢复一次移动并清空撤回历史。当前只有移动会产生行动记录，攻击尚为选取目标，技能仍为占位。已搜索现有game/tests，未找到可直接复用的行动撤回实现。

沙尘透明度与分片修正：改为六层小雾片，单片约 16–26×7–12 个世界像素，稳定随机位置／大小，分层错速横移。保留 REKIEX 二次噪声扰动，叠加后不透明度上限 0.66，保证单位仍能辨认；不改变持续规则。

水格规则更正：水可通行、可停留，移动范围不再排除water；仍排除洞/岩石/敌人占位。移动进入水格与撤回已通过输入测试。作者提出的涉水视觉待水效果工作接入：站入水格时人物向下沉、脚部没入水面；人物周围增加水圈，外围白沫向外扩出一层白圈。此处仅记录交接要求，本次UI修改未实现该Shader，不代表视觉已完成。

浅水单位显示：`terrain/water/unit_water_contact.gd` 与 `unit_wading.gdshader`，通过 `BattleWorld.attach_water_contact(actor)` 接到脚底锚点单位，读取其所在 water 格；遮去下部 5px 并显示白色交界水沫与细涟漪。当前接蓝/绿占位单位，进水、跨水格、出水恢复测试通过；不改移动或潮湿规则。Bruno Simon 参考与 MIT 许可见 WADING_LICENSE.md。

状态图标试样（2026-11-29）：status_icon_row.gd 仅显示 wet/dust/burning/dying，读取顺序固定、去重，图标中心按 (index-(count-1)/2)*18 排列；原生显示16像素，随战场缩放，不接收输入。玩家/敌人各有独立状态行，位于头顶；操作球上移为状态行留空间。素材为 game/battle/art/ui/status/*.png，透明背景、无圆框，蓝水滴、白问号、橙黄火焰、白骷髅。原件 art-work/2d/ui/status-icons-v1/*.pxo，由 Pixelorama 1.2.4 原生运行时制作，底色/阴影/高光三层，保存回读逐层及合成一致。用户明确授权本轮原创图标，样式待实机审核。
状态输入：actor_statuses/enemy_statuses 可供单位状态系统注入；目前额外读取所在格 water、sand_dust、burning，玩家位于pit展示dying，不为敌人在pit显示濒死图标。尚未实现怪物死亡、人物濒死规则、状态持续回合、伤害或互斥反应；不能把地形显示适配当正式状态系统。1/2/3/4切换玩家四种试览状态，R清空试览并重置；不覆盖已有R/Z移动约定。测试 tests/battle/status_icons_test.gd 验证1～4个居中、按钮不重叠、环境状态及清除；-- --review留在同一战场预览，绝不新建战场场景。

2026-11-29 武器攻击选择UI：battle/targeting/weapon_targeting.gd 独立计算选择格，按武器设计文档：长剑/战锤四邻接1格；法杖四直线距离2～4，可越过单位与石地；长弓每个直线方向只可选首个单位/石地，岩石障碍同样阻挡。当前占位单位只有玩家与一个敌人，其他单位接入时必须供给完整occupied列表。右下角OptionButton用于切换四种武器试览。
attack_range_overlay.gd 单层绘制恒定18%黄色选择格，不闪烁、不悬停提亮；合法空格悬停框为纯红色四个角，每角沿相邻两边各延伸1/3，线宽2原生像素。进入攻击隐藏绿色移动范围，取消后按剩余移动次数恢复。合法敌人使用原准星/闪白/箭头反馈；非法目标不得确认；确认空格仅选目标，不移动人物。尚未接入伤害、推动、效果范围或行动结算。战锤效果范围在文档表格与末尾交付说明存在不同口径，本次只接入一致的相邻选择范围。
绿色占位敌人移至(4,4)，便于从初始(1,4)测试长弓与法杖，长剑/战锤可先移动靠近。测试 tests/battle/weapon_targeting_test.gd 覆盖4种规则、遮挡/抛射、输入模式切换、红角框、射程校验与切换武器。-- --review仍复用唯一战场场景。截图 docs/art/battle/weapon-ranges。

攻击选格最新修正：移除GroundLockRing圆形准星实例，空格与敌人格统一使用红色四角框。attack_overlay.z_index=-1，位于地面(-10)/洞(-5)上、单位(0)下；框后半可被人物遮挡。悬停及确认均按Board.from_world判断整格，不要求鼠标碰到敌人立绘；合法敌人格任意位置均显示红框并触发原闪白/箭头反馈。保留射程校验。已验证格内四个方向的边缘点击与单位遮挡。

2026-11-29 行动反馈更新（覆盖此前黄色和长弓仅终点说明）：攻击范围为恒定36%紫色，不闪烁；长弓沿途空格也可选，包含首个单位/石地/岩石格并在此停止。移动模式悬停合法格显示与角色同形35%不透明度虚影，位于WorldObjects同样Y排序，不产生实际移动。攻击/技能/非法格/按钮悬停时隐藏虚影。移动或攻击模式点击非法地块取消整个人物选择，收起操作球、范围、虚影与说明；技能当前未装备，无合法释放格，地面点击也取消。点击说明窗口/武器切换等UI不穿透到地面。
战场左下角默认显示单位头像。点开队员头像后，血量、攻击力、移动力和剩余移动次数下方显示纹章经验条。条上只有 `LV1` 与 `LV2` 两个刻度，对应累计 25 和 75 点，击杀、切换队员或撤回行动后同步更新。悬停头像时边框高亮，点击展开资料，再点战场收起，并继续处理当次操作。资料中的攻击演示取决于角色、武器、陆空状态和推动方向。攻击数值按基础值和生效加成显示，例如 `3（+1）`。见[实机画面与录制方法](../../docs/reviews/battle-attack-demos/README.md)。
血条与状态组合：status_icon_row.gd同时绘制24原生像素的分段红色血条与右侧状态图标；整组宽度计算后居中，状态增加时血条向左移动，无状态则血条单独居中。actor_health/actor_max_health与enemy_health/enemy_max_health提供显示值，当前默认3/3，不执行伤害。整排Node2D无鼠标热区；随战场缩放。状态测试截图展示2/3示例血量；不代表已接战斗扣血。
验证 tests/battle/action_feedback_test.gd（虚影、说明、非法点击、弓沿途），tests/battle/status_icons_test.gd（血条+1～4状态整体居中），以及移动/攻击回归均通过。演示截图见docs/art/battle/action-feedback与status-icons。


2026-11-29 石头试放更新：`obstacles/rock_view.gd` 使用 Stylized Station 苔藓岩石四朝向像素贴图，来源网格 PixelGrapher，CC BY 4.0。仍在同一 `terrain_scene.tscn` 的 WorldObjects 中与单位共享 Y 排序。四个方向按地图岩石序号循环；外观待作者验收。模型及渲染工程分别位于 `art-library/sources/3d/terrain/stylized-station-rock/` 与 `art-work/3d/terrain/stylized-station-rock/`。

岩石配色由 `battle/obstacles/rock_palette.gdshader` 独立处理，按贴图颜色区分苔藓与石面，原模型和 PNG 保留；色板与强度可在 Shader uniform 中调整。

水晶采集器三态：唯一战场默认 (5,6)，`collector: bool` 是采集器地形的兼容编码，替换原地表；`collector_state` 为 working/damaged/destroyed（默认 working），仅切换外观状态，不改变地形类型。BattleWorld 原位更新 WorldObjects 下的同一节点，与人物/石头共享 Y 排序。完好和受损各用 24 帧/12 fps 图集，摧毁用单帧残骸；场内缩放 0.68。受损管壁/玻璃裂开，collector_steam.gd/.gdshader 按投影位置从两处裂口向外冒气；摧毁停播、灭光，余气 0.4 秒散尽。现通过关卡编辑器地形页切换三态供审阅；旧底部菜单及5/6/7入口不接入正式战斗。working=false 可暂停机械与晶光。状态展示保留现有占位；生命、收益和正式回合转换尚未接入。验证：`godot --path game --script ../tests/battle/crystal_collector_test.gd`；追加 `-- --review` 直接停在受损态。制作与来源见 docs/art/battle/crystal-collector/README.md。

采集器发光：units/crystal_collector_glow.gdshader 读取同帧 crystal-mask.png，青蓝内发光按两秒周期轻微呼吸，附两原生像素范围的柔光；不提亮不透明木材和金属。遮罩由 Blender 同镜头几何生成，保留前方罐沿遮挡与玻璃透过率。glow_strength=0 关闭、1 默认，animation_time 以秒为单位随工作动画推进。上管直段缩短 0.65 模型单位，独立于整体缩放。采集器测试增加实际像素对比，验证发光、呼吸与非晶体区域原色。

2026-11-30 战斗头顶 UI 适配：单位提供 `get_ui_head_position()` 世界坐标锚点；精灵 `head_height=44` 为脚底到头顶的原生像素高度，经过 visual_root 变换跟随实际行走位置，地精占位物沿用18像素。血条在头顶上方11原生像素，原操作球布局整体随头顶上移，攻击弧线起点改为头顶下方12像素。攻击／技能开始后，三颗操作球在0.18秒内缩至隐藏，同时停止命中与说明面板；血量、状态、目标范围保留。Esc／右键取消或完成目标选择后，0.20秒恢复操作球，支持中途反向恢复。技能仍为未装备试样，不新增技能规则。验证复用 action_feedback_test.gd、movement_balls_test.gd、status_icons_test.gd，包含收起中间态、隐藏命中、恢复、四朝向与移动跟随。AI 辅助修改代码，未新增美术资产；外观待作者审阅。

本轮验证：Mac / Godot 4.7.2 Compatibility，基于 `551e813` 的未提交工作区；Action feedback、Movement balls、Status icons 均 failures=0。窗口尺寸800×600、1280×720、1600×1000；截图位于 `docs/art/battle/action-feedback/head-ui-selected.png`、`action-shrinking-0.png`、`action-hidden-0.png`（技能对应后缀1）。未提交、未发布，不代表 Windows 验收。


2026-11-30 待机状态纠正：`elf_staff_unit.gd` 的 idle 固定使用当前前后图集第0帧已有放手站姿，不再循环第6～15帧施法蓄力。攻击从第0帧完整播放抬手、蓄力、释放及收手，抛射在第16帧释放时启动，完毕回到第0帧；行走结束同样返回站姿。仅修正 Godot 播放状态与特效时点，不修改 Blender 动作、模型或图集；当前是静态站姿，不代表新增待机呼吸动画。来源核对 `art-work/3d/characters/elf-silver-armor/bake_battle_sprite.py` 的 ATTACK_PLAN 与现有前后图集。验证 `godot --path game --script ../tests/battle/elf_unit_controller_test.gd`，Mac / Godot 4.7.2 Compatibility / 基于551e813的未提交工作区，`Elf unit controller test failures=0`，覆盖持续待机、四朝向、施法释放时点及攻击/行走后恢复。截图 `docs/art/weapons/unified-battle-review/idle-*.png`、`attack-charge.png`、`after-attack-idle.png`。


2026-11-30 岸边涉水遮挡修正：人物的 `staff_pixel.gdshader` 绑定与地面相同的 water_field，按世界像素水域遮罩限制小腿裁切和白色水线，保留岸上身体像素；待机/施法和行走两套材质都绑定，独立法杖预览默认不启用地图遮罩。水波纹从身体前方调整到身体后方，身体自身 Shader 保留接触白边，避免扩散环覆盖另一条露出水面的腿。新增真实渲染验证：`godot --path game --script ../tests/battle/shore_wading_test.gd`，预期 `Shore wading failures=0`。测试冻结背景动态，比较两处岸边、四朝向的待机及行走采样帧：岸上身体像素不变、波纹不覆盖可见身体、水下仍遮挡。截图位于 `docs/art/battle/shore-wading/`。Mac / Godot 4.7.2 Compatibility / 551e813未提交工作区，岸线测试和 elf_unit_controller_test.gd 均零失败；仅修改显示逻辑，不修改地形、模型或原图集。


2026-11-30 角色悬停详情：`presentation/unit_hover_tooltip.gd` 为只读显示组件，由 `attack_interaction.gd` 提供实时角色信息与悬停计时。连续悬停 `unit_hover_delay=0.3` 秒显示（单位：秒），移出人物、移到浮框本身或窗口外立即隐藏；切换角色重新计时。默认位于人物右侧，临近边缘仅向屏幕内限位，不翻转至左侧。仅显示名称、移动力、剩余移动次数、单位类型（作者后续要求移除浮框生命值，头顶血条保留），不新增状态/装备/技能栏；状态继续用头顶图标。浮框及全部子控件 `MOUSE_FILTER_IGNORE`，不阻挡选择、攻击或移动；人物命中区域随行走的 visual_root 位置更新。名称/单位类型由 actor_display_name、actor_unit_type 与 enemy_* 展示字段供给；敌人占位物未接入移动数据，enemy_movement_power / enemy_moves_left 的 -1 显示“—”，不冒用玩家数值。

外观按作者指定采用半透明灰底（不透明度0.84）、浅色描边、居中名称和紧凑数值行。参考 [Balatro 商店截图](https://www.resetera.com/threads/balatro-ot-you-wanna-know-how-i-got-these-cards.819009/page-69) 中提示框的灰底/浅边/标题结构；仅参考布局风格，不引入第三方图片、字体或游戏资产。AI 辅助编写 Godot 控件，未采用先前概念图的固定侧栏或连接线。截图：`docs/art/battle/unit-hover/`；正式外观待作者审阅。

验证：`godot --path game --script ../tests/battle/unit_hover_tooltip_test.gd`，预期 `Unit hover tooltip failures=0`；覆盖延迟、即时隐藏、换单位重计时、实时值、点击穿透、三种窗口尺寸、屏幕边缘、窗口移出与行走命中。Mac / Godot 4.7.2 Compatibility，基于551e813未提交工作区；悬停和 movement_balls_test.gd 均零失败。


2026-11-30 状态图标与地块悬停说明：沿用 unit_hover_tooltip.gd 的半透明灰色样式和0.3秒延迟，只有一个共享浮框。命中优先级为操作界面排除 → 状态图标 → 人物 → 地块；血条不提供说明。状态框放在整排图标右侧，避免遮住相邻图标；图标缩放与重叠区域按本地坐标和最近中心判定。移出当前目标立即隐藏，切换图标/单位/格子重新计时，同格内移动不重计时；窗外和失焦沿用即时隐藏。

`presentation/hover_descriptions.gd` 提供潮湿、沙尘、燃烧、濒死的策划说明；来源为 docs/design/游戏设计文档.md 的地形、伤害与濒死章节，不虚构剩余回合数，不执行伤害/禁攻/治疗结算。地块浮框读取当前 BoardState：显示六类地形名称与 burning、sand_dust、obstacle=rock 的现有标记；没有这些标记不显示浮框。地形和状态修改后，浮框在原位刷新。角色模式仍仅有名称、移动力、剩余移动次数、单位类型，不恢复生命值。状态图标与浮框均不拦截点击。

`attack_interaction.gd` 的 `_hover_target_at` 负责实际坐标命中，`_advance_hover` 负责统一计时及刷新；生产鼠标事件和每帧更新使用同一调用链。验证：`godot --path game --script ../tests/battle/hover_context_test.gd`，预期 `Hover context failures=0`。测试向正式命中与计时链注入坐标，避免抢占用户系统光标；实际 Godot 渲染截图位于 docs/art/battle/hover-context/。覆盖四种状态、双方单位、图标移除、全部地形、复合及动态标记、跨格切换、角色布局恢复、操作球优先/攻击点击、800×600与1600×1000缩放、无玩法副作用。Mac / Godot 4.7.2 Compatibility / 基于551e813未提交工作区；本轮不宣称人工鼠标验收或Windows验收。AI辅助代码与已有策划文案整理，未新增美术素材。


2026-11-30 状态浮框范围与动画尺寸（覆盖此前“无附加状态”提示）：无状态地块不显示浮框，地块带 burning、sand_dust 或 obstacle=rock 时才显示；最后一个状态被清除后原位立即隐藏。水地、草地、石地、地洞等仅有地形类型时不弹框。人物属性浮框保持原紧凑布局。

状态图标与带状态地块的说明浮框统一固定为 **288×320屏幕像素**（不随战场倍率放大），左右内边距各16像素，动画区域 **256×128屏幕像素，2:1**，说明文本宽256像素。布局从上到下为名称、AnimationSlot、文字说明；动画槽为透明Control，仅预留占位，不含临时图形、占位文字或动画资产。后续动画按该区域接入；本轮尚未制作动画。尺寸常量位于 unit_hover_tooltip.gd 的 EXPLANATION_SIZE / ANIMATION_SIZE。hover_context_test.gd 已更新：验证各无状态地形不弹框、状态移除即隐藏、说明框及动画槽精确尺寸、复合状态文案容纳；Mac / Godot 4.7.2 Compatibility 下 failures=0。坐标注入测试隔离窗口焦点信号，主动绘制截图，避免用户操作系统光标或窗口遮挡干扰。


### 移动／推动预览（2026-11-30）

移动预览改为真实角色组件与同一图集的 35% 不透明影像，朝向取路径最后一段；推动预览复用受推单位外观并染黄（40% 不透明）。`targeting/push_prediction.gd` 只读计算有效攻击目标的推动方向与阻挡；`presentation/push_preview_overlay.gd` 绘制四方向贴地箭头与碰撞处 💥。按作者后续修订去掉前端横杠，箭头由受推单位当前格指向预计落点格，落点虚影位于前方一格。阻挡与落点虚影互斥，预览不会移动真实单位、改变地形或扣血。

长剑／长弓推命中单位，法杖推周围四格的单位（含友军）；战锤仍沿用现有单格试样，未擅自确定额外波及范围。石地／岩石沿用策划及已有攻击阻挡口径；边界显示无法推出提示，不代表已实现边界伤害。💥 使用平台系统 Emoji 字体，当前仅 Mac 实测，Windows 字形待核对。

验证：`godot --path game --script ../tests/battle/push_preview_test.gd`。检查四方向、单位／岩石／石地／边界阻挡、空目标、法杖、动态移除阻挡、确认／取消清理，以及真实 GPU 输出透明度。所有截图从唯一正式战场注入状态获得。


### 战场 GM（2026-11-30，覆盖旧单角色控制器说明）

- F1 开关 GM；「单位」页的选择／放置／删除工具进入编辑模式，右键或 Esc 返回战斗点击，F1 隐藏同样退出编辑；收起仅折叠面板并保留工具，便于编辑被面板遮住的右侧格子。默认战斗模式可以点击不同精灵切换操作。GM 内容区随窗口高度滚动，800×600 与 1280×720 已检查。
- 单位实例表为 `presentation/battle_unit_roster.gd`。放置模板包括精灵、掠夺／投石／蛮兵地精、水晶采集器；地精数值为设计稿试算，初始地精移动力使用掠夺模板 3 格／1 次。玩家与地精可改名称、当前／最大生命、移动力、剩余移动次数、陆地／空中类型、武器／攻击样稿、攻击力及额外状态；投石地精额外可改技能冷却。采集器固定最大生命 1、不可移动和推动、不显示武器。
- 在单位属性中更换武器会刷新选择范围和攻击说明。选武器时恢复该武器的基础伤害，之后可单独改攻击力。
- 全部单位参与占格、移动阻挡、长弓阻挡、头顶状态、悬浮说明和推动预览；固定采集器阻挡其他单位，但不生成自己的推动虚影。删除单位时同时清理状态行与缓存虚影；删除全部单位后仍可放回玩家继续操作。
- 地形独立 Tab 包含普通、水、沙、草、石地（岩石）、地洞，以及草地燃烧和沙地沙尘。清除恢复普通地面并移除燃烧、沙尘、岩石；保留同格单位。不允许重叠放置单位，也不允许把岩石放到现有单位下。
- 精灵复用正式图集；地精继续绿色占位，采集器已于2026-12-01接入Windows三态素材并归为可破坏地形（覆盖原方块占位方案），不恢复已退出使用的旧采集器素材。所有改变只作用于运行副本，重启还原。

验证：`godot --path game --script ../tests/battle/gm_editor_test.gd`，预期 `GM editor failures=0`。使用 Viewport 注入鼠标事件（不移动系统光标），覆盖 GUI 工具按钮、五模板、独立属性、切换玩家、移动与撤回、武器阻挡、采集器固定、删除虚影缓存、六地形及清除、空场恢复、输入隔离与窗口尺寸。

2026-11-30 入口分离后，本文件早期演进记录中的 R、1～4、C、S、F1 试览按键仅在关卡编辑入口启用。GM 面板迁到 level_editor/unit_editor_panel.gd，实例表迁到 battle/units/battle_unit_roster.gd；旧路径只保留兼容继承。关卡流水线验证见 tests/battle/level_pipeline_test.gd，结构与读写字段以根目录项目结构.md 为准。


2026-11-30 沙地纹理修复：地面 Shader 原有 11 个自定义 sampler，在本机 Compatibility 路径与引擎保留槽冲突，沙地高度／法线读到默认白图／平面法线。`BattleWorld.refresh` 将沙格、石地覆盖率、草底洞合到 12×12 RGB 图，共用 terrain_regions 采样器（最近邻、不重复）；原 blend_breakup 放到 ContinuousGround 的基础 TEXTURE 槽（最近邻、重复）；原沙地法线／高度以相同尺寸、格式和完整 mip 链组成 Texture2DArray 两层，使用一个 sampler。总计 7 个自定义 sampler + 基础纹理槽，不改原素材、UV、沙岸、颜色或光照参数。原 `sand_regions` / `stone_regions` / `pit_grass_regions` 参数改为 terrain_regions 的 RGB 通道。

真实 GPU 验证：`godot --path game --script ../tests/battle/sand_texture_test.gd`，不可加 --headless；预期 `Sand texture failures=0`，检查原贴图每层数据、sampler 数量上限、实际沙纹法线响应、三通道更新和清除。对比与来源记录见 `docs/art/battle/sand-texture-fix/README.md`。此前“无报错”及结构测试未覆盖这一视觉故障，本次不将此前截图记为沙纹通过；Windows 尚未复验。


2026-11-30 攻击箭头攻击力：有效单位／空格目标在红色箭头中段上方显示红色数字，读取 `current_attack_power()`，与攻击说明共用当前单位实例的 attack_power；不计算状态倍率后的最终伤害。作者随后要求改为像素数字：`presentation/pixel_digits.gd` 保存本次明确授权制作的 0～9 五列七行点阵，按整数像素块绘制、无抗锯齿。默认 3 倍战场缩放时每块 5px、字高 35px，保留此前放大的尺寸；最小每块 3px、字高 21px。沿用箭头红色，不增加面板或点击命中区域。数字随锁定箭头淡出／隐藏；非法格、界面、取消、确认、技能、窗口移出与编辑暂停时隐藏。`_attack_curve_points` 共用箭头与数字锚点，`_draw_attack_ribbon` 保留原绘制并追加数字。

验证：`godot --path game --script ../tests/battle/attack_power_hint_test.gd`（真实 GPU），预期 `Attack power hint failures=0`。测试注入坐标调用同一正式绘制函数并检查红色像素，不移动系统光标；覆盖单位、空格、四武器、实时数值、动画隐藏、取消／确认与三档窗口尺寸。截图及记录：`docs/art/battle/attack-power-hint/`。AI 辅助 UI 代码；像素数字为作者本轮明确授权制作的点阵字形，不使用外部字体素材；Mac Compatibility 实测，Windows 未复验。


2026-11-30 战场轻微缩小：按作者“稍微缩小”要求，`pixel_world_view.gd` 新增 `battle_zoom=0.9`，在 SubViewport 的 canvas_transform 中将世界投影缩小 10%，继续以整数倍率和最近邻放大像素视口。关卡格子、角色属性、地形数据与屏幕 UI 字号不改；世界↔屏幕坐标仍通过同一 canvas_transform 互逆换算。边界缩放测试覆盖八种尺寸及恢复尺寸，均无边界顶点裁切；攻击数字 GPU 与 GM 点击放置回归通过。本项是镜头轻微缩放，不代表任意边缘位置的所有 UI 都已有自动避让。


2026-12-01 地形编辑更新：地形页改为图标按钮持续笔刷，悬停格高亮并显示鼠标图标，单击立即替换。石头／采集器与普通地面、水、草、沙、洞互斥：笔刷替换整格，移除原地形及专属状态，反向绘制普通地形也会移除石头／采集器。旧关卡加载经过同一规范化接口。当前生命存于 `terrain_health`；石头固定2点、不显示头顶血条，采集器固定1点。旧collector单位记录加载时迁移到地形，新保存不进入单位表。清空按钮清除所有角色、可破坏地形、地表和状态，仅修改草稿。实际输入与渲染验证见 `tests/battle/terrain_brush_test.gd`，演示见 `docs/art/battle/terrain-brush/`。


2026-12-01 实际攻击更新：BattleCombat 接入命中事件、伤害／推动／碰撞／落洞，武器效果与预览同源；战锤已由作者澄清为前方横排三格同向推。AnimatedBattleUnit 复用已确认精灵剑／弓、地精、德鲁伊现有工程的像素导出，受击与倒地接入实际生命变化，GM新增德鲁伊。旧章节中“只做预览／无伤害／地精方块／战锤范围待确认”已被本项覆盖。完整回合、AI、奖励与战锤专属人物动作仍未完成；详见根项目结构及 docs/art/battle/combat-integration/README.md。


2026-12-03：精灵/德鲁伊地面与空中动作、地精待机/另一段受击补接；白袍女保留。新增飞行龙图标与原Fly/抬升咆哮，用同一敌方预告与结算，第29源帧命中相邻格且无推动。暂用3血/3移动/1伤害试算值。龙受击/死亡、地精弓箭/荆棘及战锤武器替换仍缺。来源、运行测试与限制见../../docs/art/battle/action-coverage-20261203/README.md。
