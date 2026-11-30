# 战场模块

AI 开工先读 [项目结构](../../../项目结构.md)与根目录 AGENTS.md。

唯一入口：`res://battle/terrain_scene.tscn`。F5 和 F6 使用相同场景。

- `board/`：格子状态与默认地图；运行时通过 `set_cell` 更新。
- `battle_world.gd`：组合各显示组件，合并刷新，不计算战斗规则。
- `presentation/`：整数像素缩放、鼠标坐标转换、绿色部署覆盖。
- `terrain/base/`：底图、外围花、光幕。
- `terrain/water/`、`sand/`：地面材质、岸线数据和水沙效果。
- `terrain/grass/`、`burning/`：独立草叶组件与燃烧材质。
- `art/terrain/`：贴图、遮罩、授权。
- `units/`：独立单位显示组件，当前包含水晶采集器；`art/units/` 保存其运行图集与授权。

不要新建各地形的 world.tscn 或 preview.tscn。新增效果在同一地图内改格子状态；测试也载入同一个场景。
部署状态显示绿框并隐藏光幕，战斗显示状态相反。当前只是视觉与数据接口，尚无角色落位、回合结算、光幕升起过渡；不把展示接口当成玩法完成。

默认地图仍沿用原视觉验证布局，不代表作者确认了关卡设计。旧演示角色、自动行走、自动点火不再藏在地形组件里。


路线 C 地裂试样：`game/battle/terrain/cracks/ground_crack_effect.gd` 是独立临时显示组件，含裂纹 Shader 和烟尘层。`BattleWorld.play_ground_crack(cell)` 触发；仅普通地面可试播，3.8 秒后消失，不修改 BoardState，不创建地精、不决定出怪规则。唯一战场入口里鼠标指向普通地面按 C 播放，再按 C 重播，无额外 world/preview。

攻击意图由格子 `threatened` 字段驱动，显示红色呼吸方框与感叹号；默认三格是 UI 样稿，尚未接入地精 AI，不显示敌方移动范围。


直立岩石试放：`BoardState.cells` 新增 `obstacle`（空字符串 / rock），独立于 surface 地面。默认地图在 (2,0)、(6,0) 放岩石；`BattleWorld.WorldObjects` 开启 Y 排序，岩石节点位于脚底格心，精灵相对脚底偏移。人物后续也应接入这个排序父节点，目前未新增人物。`obstacles/rock_view.gd` 只做显示；耐久、碰撞及受损碎裂未实现。验证：`godot --path game --script ../tests/battle/rock_scene_test.gd`。

当前打开默认显示攻击操作样稿：先选蓝色方块，再点底部攻击，指向绿色地精占位块；右键/Esc 取消。旧部署与意图覆盖暂时隐藏，通过显示容器 `show_attack_interaction=false` 可恢复。组件为 `presentation/attack_interaction.gd`，不新增场景，不结算伤害。

攻击箭头为红色宽带，悬停地精时尾部固定连接我方，循环整体渐隐后逐渐画向目标；`attack_lock_ring.gd` 是目标脚底的透视锁定圈，挂在单位下层，不新增场景入口。


地洞视觉试样：`surface = "pit"`，默认(2,6)。`terrain/pit/pit_layer.gd` 用一张格子数据图和一个多边形绘制所有洞，位于地面之上、对象与提示之下；`parallax_pit.gdshader` 改编自 binbun 的 CC0 Parallax mapping，固定等轴视角替代3D观察向量，保留层叠、噪声及流动，适配像素与土色。未接坠落死亡/移动规则。验证命令：`godot --path game --script ../tests/battle/pit_scene_test.gd`。


2026-11-29 洞口衔接修正：移除统一棕色洞壁。PitLayer 在地面后、洞层前使用一次 BackBufferCopy，Shader 读取当前地面实际颜色与纹理；最外沿保持原色，向内压暗并保留视差层。固定屏幕采样不包含后绘制的单位及提示。地图切回普通地面的测试再次通过。


草底地洞试样：`pit_ground = "grass"` 保留洞格的草地底纹，在地面 Shader 中绘制，再由洞层读取并向内压暗；未设置时沿用原普通地面。默认(2,6)开启草底；邻格(1,6)曾放置衔接测试长草，现按作者要求移除，恢复普通地面。该字段仅对 surface=pit 生效，不在洞内生成草叶。

2026-11-29 角色操作球试样：选中蓝色角色后弹出攻击、技能、取消三个直径44屏幕像素的黑色文字圆按钮，位于角色头顶上方；仅圆形命中范围消费点击，空隙仍用于地面移动。action_ball.gd 负责外观，attack_interaction.gd 负责输入。movement_overlay.gd 用单层绘制可达格，沿用部署绿色0～18%呼吸、悬停30%。临时移动预算3，四邻接BFS，试样排除水/洞/岩石/敌人格；点击可达格落位并扣路径格数，R恢复3点，取消不重置预算。尚未接入正式回合、技能或移动动画。脚本 tests/battle/movement_balls_test.gd 验证选中、移动、攻击按钮不移动角色、取消；-- --review 可留在交互状态，仍复用唯一战场入口。


沙尘参考适配：`terrain/sand/sandstorm_layer.gd` 与 `sandstorm.gdshader` 为 REKIEX MIT 雾算法的 2D 高度切片适配。单层绘制全部已触发格，z=5，覆盖单位而保留上层操作提示。`sand_dust: bool` 仅用于沙格，1.6 秒渐入，之后本场持续；重复触发不重新渐入。唯一战场内鼠标指向沙格按 S 预览，当前移动样稿落到沙地也触发。正式移动路径经过、武器命中和禁攻规则尚未接入。测试：`godot --path game --script ../tests/battle/sandstorm_test.gd`。许可见同目录 SANDSTORM_LICENSE.md。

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
action_info_panel.gd负责侧边说明窗，仅攻击和技能按钮悬停显示，取消按钮不显示。攻击按武器说明展示范围、试算伤害和效果；技能数据通过skill_info供给，未装备时不虚构能力。动画区域保留：attack_previews[weapon_id]和skill_preview为PackedScene，经set_preview加载；目前没有演示动画。窗口靠远离人物一侧显示。
血条与状态组合：status_icon_row.gd同时绘制24原生像素的分段红色血条与右侧状态图标；整组宽度计算后居中，状态增加时血条向左移动，无状态则血条单独居中。actor_health/actor_max_health与enemy_health/enemy_max_health提供显示值，当前默认3/3，不执行伤害。整排Node2D无鼠标热区；随战场缩放。状态测试截图展示2/3示例血量；不代表已接战斗扣血。
验证 tests/battle/action_feedback_test.gd（虚影、说明、非法点击、弓沿途），tests/battle/status_icons_test.gd（血条+1～4状态整体居中），以及移动/攻击回归均通过。演示截图见docs/art/battle/action-feedback与status-icons。


2026-11-29 石头试放更新：`obstacles/rock_view.gd` 使用 Stylized Station 苔藓岩石四朝向像素贴图，来源网格 PixelGrapher，CC BY 4.0。仍在同一 `terrain_scene.tscn` 的 WorldObjects 中与单位共享 Y 排序。四个方向按地图岩石序号循环；外观待作者验收。模型及渲染工程分别位于 `art-library/sources/3d/terrain/stylized-station-rock/` 与 `art-work/3d/terrain/stylized-station-rock/`。

岩石配色由 `battle/obstacles/rock_palette.gdshader` 独立处理，按贴图颜色区分苔藓与石面，原模型和 PNG 保留；色板与强度可在 Shader uniform 中调整。

水晶采集器三态：唯一战场默认 (5,6)，`collector: bool` 表示独立占位，`collector_state` 为 working/damaged/destroyed（默认 working），均不改变 surface。BattleWorld 原位更新 WorldObjects 下的同一节点，与人物/石头共享 Y 排序。完好和受损各用 24 帧/12 fps 图集，摧毁用单帧残骸；场内缩放 0.68。受损管壁/玻璃裂开，collector_steam.gd/.gdshader 按投影位置从两处裂口向外冒气；摧毁停播、灭光，余气 0.4 秒散尽。底部下拉菜单或 5/6/7 切换供审阅。working=false 可暂停机械与晶光。状态展示保留现有占位；生命、收益和正式回合转换尚未接入。验证：`godot --path game --script ../tests/battle/crystal_collector_test.gd`；追加 `-- --review` 直接停在受损态。制作与来源见 docs/art/battle/crystal-collector/README.md。

采集器发光：units/crystal_collector_glow.gdshader 读取同帧 crystal-mask.png，青蓝内发光按两秒周期轻微呼吸，附两原生像素范围的柔光；不提亮不透明木材和金属。遮罩由 Blender 同镜头几何生成，保留前方罐沿遮挡与玻璃透过率。glow_strength=0 关闭、1 默认，animation_time 以秒为单位随工作动画推进。上管直段缩短 0.65 模型单位，独立于整体缩放。采集器测试增加实际像素对比，验证发光、呼吸与非晶体区域原色。
