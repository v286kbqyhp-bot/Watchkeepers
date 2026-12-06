# 仓库目的

2026-12-06 作者要求去掉「普通纹章（德鲁伊）」中的角色括号，统一显示「普通纹章」。同伴加入时使用此名称，旧存档的名称表、遗失记录和出售／赎回记录在读取、恢复时同步迁移，不改物品 ID、装备、数量或余额。

2026-12-06 补齐营地本层的新手引导：新游戏首次回营依次说明战备、锻造、商店，再高亮「开始」并按实际下一关编号引导出征。首关胜利回营仍只有艾琳，说明对应第二关；第二关正式结算回营后显示三人，首次说明点击角色或在战备头像间切换装备。三人入营逻辑沿用原实现，中途退出第二关不提前招募。营地五页使用独立已读记录，读档和往返不重播，旧档仍关闭；复用原压灰、金框、纸面、红箭头，任意点击继续且不穿透，BGM 不停。小窗口原菜单遮住人物时，三人说明指向现有战备入口。[真实流程与 20 组布局检查](docs/reviews/camp-tutorial-20261206/README.md)。本条补正此前“全部界面已完成”中遗漏营地主界面的声明。

2026-12-06 作者明确将 `docs/art/title-screen/ink-cover/menu.png` 的三人套色剪影、底部左右横排标题与菜单截图判为废稿并要求删除。不得恢复、重新导出或将该图用于 README、Dora banner、比赛封面及当前版本验收；正式封面只从 `game/title/title_screen.tscn` 当前入口取实机画面。

2026-12-06 宝箱按作者最新确认改为回合结束自动拾取，无需角色走到或站在宝箱格。首个回合结算自动收取场上唯一宝箱，先于最终战果账单生成；结算中的战败也收取，未结束回合就中途返回不会取得。移动和撤回不再处理宝箱，重置关卡恢复开局宝箱。战后原开盖、奖励书页、进入结算及回营入账保留，新手引导同步写明无需走过去。覆盖下方旧的“停格拾取／撤回还原宝箱”规则。[本轮检查](docs/reviews/chest-auto-20261206/README.md)。

2026-12-06 结局复用作者委托 Anti-gravity 放入 `docs/art/comic/storyboard-20261206/` 的四张原图，运行副本位于 `game/title/art/ending/`，不重画、不裁剪、不新增台词。四格按原编号排成两行两列，加规整底层墨色边框，沿用点击逐格出现并保留、返回及齿轮。正式第五关胜利的撤离、宝箱和结算计数结束后，战果入账并保存，自动淡入结局；四格后显示加粗加宽的 Thanks for playing，背景复用主封面原画，隐藏原菜单、标识及角落 UI；「返回标题」使用项目 Ark/Fusion 像素字体，保留酒红选中与双竖线，点击回主菜单。返回文字按 12 px 字体的整数倍直接绘制并对齐屏幕像素，禁用字体抗锯齿和系统宋体回退；禁止恢复低分辨率字图放大或多重描边；窗口缩放时同步字号与行框居中，白雾仅位于文字下层。第五关失败仍可重试，非末关和自定义试玩不播结局。正式 F5 从 `title/title_screen.tscn` 启动。图形验证 `tests/ending_sequence_test.gd`，开场回归 `tests/comic_sequence_test.gd`，使用隔离存档；[原图核对与实机截图](docs/reviews/ending-comic-20261206/README.md)。

2026-12-06 战斗结算只发任务奖励和实际拾取的宝箱奖励。第二关「不要有角色死亡」奖一枚强化硬币，B2 宝箱内是一枚价值符文。两项分行显示，回营按同一张账单入账。商店首通解锁影响可售商品。用 `tests/battle/battle_settlement_test.gd` 和 `tests/battle/treasure_chest_test.gd` 检查两个来源与实际库存。[第二关结算对照](docs/reviews/battle-settlement/README.md)

2026-12-06 商店采用逐关扩池：新纹章／符文奖励永久解锁，首次胜利回营若奖励没有新增种类，则从未解锁池合计补抽一种；全部解锁后停止。正式战果回营均换货，包括失败和重打，新品及上一批未出现的种类优先，保留普通纹章；中途返回、重开、读档不换货或补货。四格符文和四格纹章布局保留，种类不足允许重复。商品池、货架、已售、首通和独立随机状态存档；旧档按已有及历史物品记录迁移，初始库存不清空。商店新手引导已同步，仍只在新游戏首次进入时展示。6149 项规则断言、交易回归与四次真实战果回营及缩放检查通过；临时验收脚本删除。[完整记录](docs/reviews/shop-progression-20261206/README.md)。

2026-12-06 背景音乐按作者最新要求：所有非战斗界面共用原主菜单 BGM，含漫画、营地、背包、锻造、商店、出售／赎回、设置及编辑器，界面切换和新手引导不中断、不重头播放。正式出征和编辑器试玩切战斗曲，离开战斗后从原位置续播主菜单曲；保留既有胜败短曲。共享播放器由 `game/art/audio/background_music.gd` 持有，音乐使用 Always 处理，战场在引导期间仍暂停。18 个阶段已通过播放进度和真实音频采样检查，临时脚本已删除。[检查记录](docs/reviews/background-music-20261206/README.md)。

2026-12-06 关卡编辑器的「单位 → 试玩战备」复用战备书和锻造炉。默认每人持本关武器、戴独立普通纹章，纹章经验、水晶、强化硬币均为零，武器未经强化，背包和武器槽均无符文。按「保存」将配置保存在本关；试玩、第二波援军和重开从该配置取值。正式出征从营地存档取值。图形运行 `tests/battle/playtest_equipment_test.gd` 核对拖放换装、设定经验、另存重开和清零。`tests/battle/inline_playtest_test.gd` 验证基础自疗一次恢复 1 点生命。[试玩默认战备](docs/reviews/playtest-equipment/zero-start.png)

2026-12-06 新手引导以作者最新要求为准：前六条已通过，余下条目全部做完后一次性验收，不再逐条等待「过」。只在玩家点击新游戏后为该存档开启，每个项目首次遇到时显示一次；旧档、编辑器和独立战场不补弹。逐页完成时保存已读，重置关卡、界面往返及继续该新游戏存档均不重播。统一复用已验收纸面、金框、原红色直箭头；点击任意位置继续，当前点击不穿透，缩放同步跟随。临时脚本检查完整触发与可继续游戏后删除，只保留实现及验收记录。清单 19 项（21 个首次条目）已完整接入，实际触发、点击继续、动画播放、四种窗口缩放、存档已读和编辑器隔离均检查通过；临时检查脚本已删除，玩家正式存档未覆盖。参见[完整验收](docs/reviews/tutorial-complete-20261206/README.md)与[清单](docs/reviews/tutorial-checklist-20261206.md)。

战场布景按作者完成的当前关卡逐关制作。关内已有水格通到边界时，可以沿原河口把水道接到盘外。旱地关卡的景观河全程位于棋盘外。第二关沿左上至右下布置，河道绕过棋盘上沿，树影和岸线以正式战斗投影对齐。[第二关实机](docs/art/battle/first-island-02-scenery/README.md)

第三关按当前七台采集器、三名开场射手的旱地布景。棋盘外用松林和本作苔岩收边，F3 宝箱及 H4、H5 增援格周围留出亮地。[第三关实机与工程](docs/art/battle/first-island-03-scenery/README.md)

第四关沿原有九格水道布置河谷。上游从左上接入 A3，下游从 H4 向右下流出。西侧近树投影，东北岩岸给地震预警和断层留出视线。[第四关实机与水流](docs/art/battle/first-island-04-scenery/README.md)

2026-12-06 战斗返回入口恢复原文字按钮：编辑器试玩「返回编辑」、正式出征「返回营地」，结算下方使用原黄铜长按钮。背包左上角箭头仅按该界面要求保留，不得套用到战斗返回。[本次核对](docs/reviews/battle-return-20261206/README.md)。

2026-12-06 各主界面切换使用统一基础淡入淡出。标题、漫画、营地、战备、商店、锻造、战斗、编辑器试玩及其返回入口共用 `game/art/ui/screen_fade.gd`；旧画面淡出 0.20 秒，全黑交接后新画面淡入 0.25 秒。转场层位于 Viewport 的 CanvasLayer 1100，覆盖设置且跨整场景替换存活；期间阻止重复点击和键盘输入，结束恢复。仅随实际渲染推进，卡顿不得跳过淡入。标题进入漫画改用该转场，保留原稿最终取景。图形运行 `tests/screen_fade_test.gd` 核对各导航、完整黑帧、连续亮度、输入恢复、缩放、存档及编辑草稿隔离。[实机记录](docs/reviews/screen-transitions-20261206/README.md)。

2026-12-06 战备／背包背景使用完全不透明的纯黑，覆盖营地。移除右下角「返回营地」文字按钮，左上角复用 `BookPopup.style_back` 返回箭头；箭头必须画在黑色遮罩之上，点击返回营地。用 `tests/battle_prep_layout_test.gd` 检查背景实际像素、箭头可见性与点击。

2026-12-06 作者取消漫画右下角黄色前进箭头，不再显示替代按钮或提示。沿用整页点击推进：对白播放中点击补全本格，播完再点进入下一格；最后「出发」格自动进入第一关。左上返回和右上齿轮保留。图形运行 `tests/comic_sequence_test.gd` 核对两页顺序和读完进入战场。

2026-12-06 设置分为封面和游戏内两套窗口，沿用原书页与齿轮。封面设置保留屏幕大小、音乐音量和制作者名单；漫画、营地、战备、商店、锻造、战斗及编辑器使用独立 `pause_options.tscn`，含屏幕大小、音乐音量、返回营地、返回主菜单、退出游戏，不显示制作者名单。游戏内三个离开操作均先二次确认：左确认、右取消、右上叉号；取消留在原界面。未进入战役的漫画和已在营地本层时，返回营地不可用。设置通过共用 CanvasLayer 1000 覆盖漫画、战斗与弹窗，转场遮幕另占 1100。返回主菜单与退出只保存营地状态，战果仍在返回营地时入账。运行 `tests/settings_navigation_test.gd` 检查真实返回、临时存档、退出、漫画遮挡像素和紧凑视口。

2026-12-06 新游戏覆盖确认框按作者截图后续要求：底部两个按钮横排、等宽，左侧「确认」、右侧「取消」，右上角是「×」。取消和叉号保留旧档并关闭弹窗，只有确认才覆盖并开始新游戏；保留默认聚焦取消。

2026-12-06 锻造每项强化在右侧硬币上直接支付 1 枚，付款后原位显示「撤回」。撤回返还投入并恢复该项原属性，随后可再次强化。已有强化和重新打开的营地存档可继续撤回。符文撤回后继续留在原槽，投入归零，拆卸按剩余投入退款。

2026-12-06 作者再次明确：二级弹窗的右上角关闭入口统一为「×」，包括新游戏覆盖确认、制作者名单、设置、锻造确认和营地弹窗，悬停及无障碍名称为「关闭」。只有已约定的特定场景导航才在左上角使用「<」，不得把场景返回样式套到弹窗关闭上。已有确认／取消等操作按钮保留；只有确认／取消的弹窗不额外补入口。此条覆盖下方“子页返回统一用放大的 <”对二级弹窗的错误泛化。

2026-12-06 每关可以放零只或一只宝箱。编辑器第一波的「单位」页配置位置和奖励，玩家走到箱子所在格拾取，撤回移动还原宝箱。地图与开箱沿用作者选定的金边宝箱，双灯补光烘焙成像素图。战场撤离后点击大宝箱，原箱盖开启，箱内发光，随后显示奖励书页。悬停奖励显示商店式说明，右下角「进入结算」打开正式战果，其中「宝箱奖励」按相同物品和数量列出。运行 `godot --fixed-fps 60 --path game --script ../tests/battle/treasure_chest_test.gd`。[开箱实机回放](docs/reviews/battle-chests/open-chest.gif)

2026-12-06 作者要求所有独立设置入口使用原圆形齿轮图标，仅保留在营地、战备、锻造、商店、战斗、关卡编辑器和漫画等主界面。作者明确二级确认弹窗不应有设置：覆盖存档、锻造确认、出售／赎回确认均不得新增设置入口。`BookPopup.settings_entry()` 统一创建 `FieldBadge.SETTINGS`，复用原 `field-badges.png` 和 `round_icon.gdshader`；按钮不显示「设置」文字，悬停和无障碍名称仍为「设置」。禁止再换成文字按钮。运行 `tests/settings_icon_test.gd` 核对各入口实际打开与返回。

2026-12-06 返回与设置。标题、漫画、营地、战备、商店、锻造、战场与关卡编辑器共用书页设置。营地与战场本层按 Esc 打开设置，其他页按 Esc 逐层返回。营地用「主菜单」保存并回标题。漫画返回标题，读完才开第一关。战斗以右键取消瞄准，设置关闭后返回原战场。子页返回统一用放大的「<」。

2026-12-06 营地角色进度按作者后续确认：第一关结束回营只有艾琳，战备隐藏整个单人头像栏。第二关仍由精灵与德鲁伊在第二波出土后支援，正式结算回营后两人才加入营地和战备，显示三个头像标签；中途返回不提前加入。战备整册收为 900×400，当前装备和悬停卡的攻击力、生命、移动力竖排，左页补回锻造原稿的底层叠纸。运行 `tests/camp_party_progression_test.gd` 和 `tests/battle_prep_layout_test.gd` 核对实际流程与画面。作者明确存档和初始库存留到最后调整，本轮不清空旧存档、不改变初始持有物。本条覆盖较早的“首战回营两位同伴加入”描述。

2026-12-06 第二关开场只部署艾琳。第二波地精出土后，战场和 HUD 压灰。凯尔、布兰的半身像同时在左下、右下出现。凯尔先说「躲在我身后」，布兰回答三个点。发言者恢复原色，听者压暗；姓名随发言侧换边，两句正文都从左边逐字上浮并配角色音节。对白结束后由玩家为援军选格并点「传送」。对白期间可按 Esc 打开设置。用 `tests/battle/second_wave_support_test.gd` 核对字形上浮、双人配音、两侧明暗、玩家部署及堵洞后延迟出场。[第二关有声实机回放](docs/reviews/first-island/screens/02-support-dialogue.mp4)

2026-12-06 地精倒地退场后，在最后所在格沿用行动提示的像素字、上浮和淡出。直接击杀显示 `+3 EXP`，装备 UP 纹章时显示 `+5 EXP`，堵洞导致的击杀显示 `每人 +1 EXP`。回营按出战快照给对应纹章入账，撤回攻击恢复击杀记录，编辑器试玩只记本场。图形运行 `godot --fixed-fps 60 --path game --script ../tests/battle/kill_experience_test.gd`。[实机击杀飘字](docs/reviews/battle-kill-experience/direct-kill.gif)

2026-12-06 队员头像展开后，在血量、攻击力和移动力下显示纹章经验条。作者后续要求移动项仅显示移动力（格），不显示剩余移动次数。`LV1` 位于累计 25 点，`LV2` 位于累计 75 点。收起只显示头像。切换队员、撤回或重置后同步更新。战斗与锻造的移动图标共用棕色短靴。[过第一级刻度的实机画面](docs/reviews/battle-kill-experience/experience-lv1.png)

战场左下的头像悬停高亮，点击展开属性和攻击演示，点战场收起并执行当次操作。瞄准时将生效的锋锐加成写成 `3（+1）`。长剑和长弓各打一只地精，法杖打中心并推动四邻，战锤打一横排三只。用 `tests/battle/unit_hover_tooltip_test.gd` 检查实机点击，用 `tests/battle/attack_recordings_test.gd` 检查 51 段录像的选播与原生像素大小。[实机图与录制方法](docs/reviews/battle-attack-demos/README.md)

2026-12-05 采集格在部署时先露出半埋的青蓝矿晶。点「传送」后，采集器通过原光束落在矿晶所在的格心。完好的采集器撤离时带走矿晶，毁坏格保留残骸和矿晶。采集与结算按原格子记录，返回编辑恢复原始草稿。矿晶由《御前会议》原水晶层制作，可用 `tests/battle/battle_transfer_test.gd` 从编辑器试运行并核对实际像素。[采集格实机对照](docs/reviews/battle-transfer/README.md)

2026-12-05 部署确认后，水晶采集器和出战角色用同一条光束时间线登场。细光从画面上方打到目标格，落地后逐渐变宽，光束后方的实体剪影同步长大，最后恢复原色。首轮敌方走位等待登场结束。胜败结算前倒放这条时间线，撤走完好的采集器和仍在棋盘上的全部友方，包含濒死队员。毁坏的采集器留下残骸。运行 `godot --fixed-fps 60 --path game --script ../tests/battle/battle_transfer_test.gd` 查看实机像素及时序。[回放与核对记录](docs/reviews/battle-transfer/README.md)

2026-12-05 战斗胜败使用双剑标题牌和实底结算纸。撤离结束后落框震屏，采集器、金币堆、金冠三行依次入账，奖励按物品图标和数量显示，回营按钮随结算完成出现。图形运行 `godot --fixed-fps 60 --path game --script ../tests/battle/battle_settlement_test.gd` 检查明暗背景不透底、逐行计数和奖励实际入账。[实机图与回放](docs/reviews/battle-settlement/README.md)

2026-12-05 战斗界面按作者分层稿布局。水晶条从左到右依次为黄色税款、绿色净收入、灰色未采集量。税收和未采集量带负号，净收入带正号。段内只显示容得下的数字，悬停可读完整收支。任务框靠右，框内「任务」标题居中。每行直接列出一项额外任务，要求靠左、强化硬币奖励靠右。没有额外任务时整框收起。结束回合显示感叹号时，鼠标悬停才展开未行动队员，移开即收起。攻序小字压在锻造炉原剑上，悬停显示结算顺序及敌人编号。回合使用加粗像素字。左下默认留空，点选单位后显示资料，同一地块连续悬停 0.75 秒才切换。选中角色的脚边保留圆钮。右下 R 重置本关卡并恢复开局阵容和地形，Z 撤回移动。营地战斗结算后回营。参见[实机与参考](docs/art/battle/field-hud-20261205/README.md)和[角色头像来源](docs/art/battle/unit-portraits-20261205/README.md)。

2026-12-05 战斗圆钮在原位悬停弹大一次、蒙亮，按住时灰底下沉。攻击、治疗、牵引和取消都在原按钮内松开才响应，拖出松开取消。松手反馈与瞄准等指令同时开始。见[实机回放](docs/reviews/battle-command-colors/command-press.gif)。关卡编辑器右侧常驻「总回合数」和「出怪波次」，下方为「单位」「地形」两页。编号取自打开的关卡。缩短总回合数时标出已有敌人的越界波。用 `tests/battle/editor_waves_test.gd` 核对第二关副本的增减、保存重开与试玩。

2026-12-05 岩石有两点耐久。直接命中、重击、一次推撞或一次堵洞各消耗一点，零伤害直击不扣。剩一点时保留原朝向和阻挡，在现有苔岩上显示裂纹；归零恢复普通地面。用 `tests/battle/combat_resolution_test.gd` 验证命中与碰撞，用图形版 `tests/battle/board_readability_test.gd` 核对四个朝向的实际裂纹像素。

2026-12-05 攻击与受击按原图集帧率播放。玩家武器收回且效果命中后，同一帧开放「结束回合」。白袍女的法杖在第 129 源帧收回。若目标仍在倒地，这次点击立即确认一次，等受击和移除结束才轮到敌人。图形运行 `godot --fixed-fps 60 --path game --script ../tests/battle/hit_feedback_test.gd` 检查原速、顿帧和命中。用 `tests/battle/player_attack_end_turn_test.gd` 从首关试玩实际按下、持续四帧、松开，在推开与击倒两种情况下验证收招当帧可点。

2026-12-05 战斗操作按当前人物换色。红毛精灵朱红、白袍女银灰、德鲁伊暖黄。圆钮、脚边弧线、行动说明、回合牌和底栏同步；禁用只灰掉图案。弧线只绘制角色色的一笔。圆钮直接在自己的局部矩形内画图集，保留上缘高光，下缘使用盘面色，无黑色外描边和投影。三名角色的攻击钮统一使用锻造炉的剑图标。悬停说明、瞄准与结算采用当前角色实际装备的剑、弓、杖或锤。图形运行 `tests/battle/party_command_colors_test.gd` 检查第二关三人切换与 2725×1533 嵌入视口中光标移到圆钮两侧时的实际像素。[角色实机对照](docs/reviews/battle-command-colors/README.md)

2026-12-05 指令弧线以角色当帧脚底为中轴，左右端等高，收在攻击和取消圆钮的中心。三键时治疗位于脚下正中。装备主动技能时，治疗和技能分列中轴两侧。只有圆钮接收指令点击，邻格可直接点选。用 `tests/battle/action_ui_boundary_test.gd` 核对三键、四键、行走跟随、视口边缘和弧线像素。[第一关实机近景](docs/art/battle/field-hud-20261205/command-arc.png)

2026-12-04 首岛五关已接入营地和同窗试玩。关卡只按序号称呼为第一关、第二关、第三关、第四关、第五关。营地、战斗、编辑器和审查文档均使用这一命名。正式战斗胜利才推进一关。战败回营结算，下次出发从同一关重新部署。中途退出也可重试。首趟仅白袍女与基础地精，精灵和德鲁伊在第二关增援。原地洞规则照旧。地震先预警，结束回合时先塌陷再结算敌方攻击。相邻塌格连成缺口，完整地块露出带纹理的岩土侧壁，深处为暗青灰。陆地不可走入，地面单位被推拉入格或脚下塌陷即退场，本场不可复活。空中单位可以飞越和停留。坠落的队员靠装备纹章返回，失去的纹章按已有拾荒队价格赎回。运行 `tests/battle/first_island_playtest_test.gd` 回放五场，`tests/battle/first_island_rules_test.gd` 检查陆空、退场、赎回及编辑器隔离。用图形版运行 `tests/battle/first_island_chasm_visual_test.gd` 检查左右剖面、共享边界和原地洞。[五关审查清单](docs/reviews/first-island/README.md)

2026-12-04 敌我受击共用命中时机。三名玩家陆空的剑、弓、杖、锤，以及基础地精、地精射手和飞龙都使用同一段原色后仰与闪白。弓按原动作离弦帧进行直线结算，飞龙咆哮取第 29 源帧，法杖停在弹体到达后的第一帧爆发，战锤横排同时受击。飞龙已选定原工程的后仰与倒地。非致死命中显示第 11 源帧，致死显示第 25 源帧，闪白后分别恢复飞行或侧倒，倒地动作播完才移除。[飞龙与全部攻击实机验证](docs/art/battle/hit-feedback-20261204/README.md)

2026-12-04 出剑与后仰同帧。精灵和普通地精在挥出的第 33 源帧命中，白袍女与德鲁伊的正式陆空下劈在第 84 源帧命中。剑命中当帧扣血，受伤者立即显示已有后仰／失衡姿势，保留原朝向。按 60 帧/秒，命中起 2 帧原色、同姿势 3 帧白影，随后恢复。受伤者的推动在第一个帧间隔到达顿帧位置，碰撞停在接触边。法杖仍以弹体抵达为准，纯推动沿原轨迹滑行。运行 `godot --fixed-fps 60 --path game --script ../tests/battle/hit_feedback_test.gd` 核对剑的首个挥出采样、后仰轮廓、闪白和清理。[实机原速与慢放](docs/art/battle/hit-feedback-20261204/README.md)

2026-12-04 玩家每人每回合默认可攻击一次。确认合法目标时消费本轮机会并锁定移动。选人后依次显示攻击、治疗、装备技能、取消。没装主动技能时隐藏技能位置，余下三项居中。绿色十字为基础自疗，每次恢复 1 点生命，最多回到满血，共用本回合攻击机会，保留剩余移动。满血点灰钮仅提示「生命已满」，沙尘与濒死无法自疗。治疗后只显示剩余移动范围，操作按钮保持收起。四种武器使用锻造炉原图，保留纹章圆底的轮廓与边缘明暗，配色只作用于底盘。取消保留中央黑叉，圆底采用上方 12 月 5 日的角色配色。图标无文字。当前武器装配牵引符文时才显示对应技能图标，可查看说明，施放结算待接入。进入瞄准时武器图标转灰并收起，取消瞄准可恢复。地形禁攻时可以点击灰钮查看原因。攻击或治疗后保留角色选中和左下资料，灰色头像上写「回合已行动」。同回合再点该角色，血条上方播放一次「本回合已行动」飘字。撤回对应行动或进入下一回合后恢复彩色头像。用 `godot --path game --script ../tests/battle/inline_playtest_test.gd` 检查同窗试玩、四种图标的实际像素、按住与重按、队友目标、扣血与下一回合恢复。用 `tests/battle/action_feedback_test.gd` 检查锻造装备和技能显示。三单位成列只结算最前两人的单次碰撞，第三人保持原位和血量。用 `tests/battle/combat_resolution_test.gd` 检查四个推动方向。

2026-12-04 地洞与攻击示意。陆地玩家可走过、停在地洞，亦可被推拉入坑。站在坑中存活、禁攻，移出恢复攻击资格。地面怪物寻路避开地洞，实际落入即死。空中单位可在洞上攻击。玩家长弓瞄准和地精射手预告沿棋盘行列显示直线红箭头，其余攻击用弧线。亮部伸展 0.45 秒，全周期 1.6 秒。地洞验证用 `tests/battle/player_action_preview_test.gd` 和 `combat_resolution_test.gd`。箭头验证用 `attack_power_hint_test.gd`、`goblin_archer_test.gd` 和 `enemy_intent_visibility_test.gd`。

2026-12-04 推动、拉动与碰撞图标。瞄准时，空位显示黄色落点虚影。若会撞到单位、石头或采集器，虚影停在两格的接触边，边上显示 💥。取消、移开或按下确认即收起预演。实战中，身体抵达实际接触边的当帧再次显示 💥，持续 0.05 秒。棋盘边缘只回弹。法杖瞄准时四邻箭头指向推拉方向，中心只受直接伤害。运行 `godot --fixed-fps 60 --path game --script ../tests/battle/staff_hover_recoil_test.gd` 检查按下、弹体在途、两处同时碰撞与回弹期间的连续画面。[试玩原速录像](docs/art/battle/staff-hover-recoil-20261204/collision-contact-60fps.mp4)

2026-12-04 战场正式视角为单格 48×36，关卡编辑器、试玩和正式战斗共用同一投影。普通地面只在少数内部共边上以本色画短痕，选格、部署和攻击提示继续由各自覆盖层绘制。草叶和叶尖火光在建筑下方。岩石、采集器保留一像素黑色外沿。用 `godot --path game --script ../tests/battle/board_readability_test.gd` 检查碎线位置、覆盖长度、草叶遮挡与外沿。用 `inline_playtest_test.gd`、`terrain_brush_test.gd` 复查真实入口点选与四角落笔。[当前视角与模型导出记录](docs/art/battle/high-board-20261204/README.md)。

2026-12-04 敌方攻击预告和受击朝向。每轮公布预告时，淡红色全长箭头指明落点，亮部沿用玩家瞄准时的伸展、停留和淡出循环。预告的动画独立于鼠标、选人和攻序编号。玩家与地精受击、受推、被撞及倒地都使用命中前的朝向，攻击者出手时面向目标。运行 `tests/battle/enemy_intent_visibility_test.gd` 核对逐帧透明度和箭尖位置，`tests/battle/combat_resolution_test.gd` 核对普通背击、侧击、碰撞及致死时的朝向。 [实机动图](docs/art/battle/enemy-intent-visibility/preview-and-hit.gif)

2026-12-04 关卡设计与胜负最新确认。关卡编号由文件提供，编辑器设置总回合数，战斗中显示实际进度牌。`LevelData.level_number` 和 `turn_limit` 随 .tres 保存，旧关默认第 1 关、4 回合。试玩、战场和营地绑定的关卡共用数据。剩余回合包含当前轮，末轮敌方攻击与受击动画结束后显示胜利，禁止再开下一轮。全队濒死或场上最后一台采集器被摧毁时提前结束。指针停留在「攻击顺序」入口时，向下展开纵向阶段浮框。多只敌人共用「敌方行动」的起止号，棋盘在每只待出手敌人所在格的躯干偏下处显示纯红像素序号，原生字高 14 像素，无描边。数字固定在格子上，转身、振翅或受推动画期间都保持静止。所有待出土洞口共用随后的一个顺位。移开立即清除浮框与棋盘编号。自动生成的开局敌人和新钻出的敌人首动时，原格打不到而有安全可走的位置便会移动。此处覆盖早先“出征无限回合、试玩固定四回合”的规则。新增图形验证 `godot --path game --script ../tests/battle/level_round_objective_test.gd`，预期 failures=0。 [实机记录](docs/art/battle/round-objective-20261204/README.md)

2026-12-04 货币与说明框。金币使用选定的暖金圆币正面，水晶使用《御前会议》青蓝晶体。余额与报价只显示固定图标和逐位浮动的数字。悬停图标或数字可读用途。带说明的标题从左到右逐字起落，正文保持静止。运行 `godot --path game --script ../tests/currency_display_test.gd` 做真实悬停、交易和连续画面像素检查，可用 `CURRENCY_CAPTURE_DIR` 指定截图目录。[实机动图与素材](docs/art/currency-20261204/README.md)

2026-12-04 编辑器与战斗分离（覆盖旧 GM 可退出编辑直接移动／攻击、单步预告与结算入口）：编辑器始终只编辑，隐藏或收起面板、Esc／右键结束画笔都不能开启战斗。无回合栏、移动提示、操作球、撤回移动和敌方单步按钮。白袍女、精灵、德鲁伊通过现有图标点选属性和“出战”勾选配置，不在地图放置；地图只放敌人和地形。LevelData v2 用无坐标的 `player_party` 保存三人配置，`units` 保存地图单位；v1 玩家属性迁入名单，原资源不覆盖，同模板旧副本只取第一份。试玩独立副本先部署所选角色，再敌方行动和玩家回合；返回编辑不回写。零人名单可保存，但试玩提示至少选一人。清空场景保留名单。验证 `godot --path game --script ../tests/battle/editor_party_test.gd`（真实 GUI／GPU），另回归 inline_playtest、level_pipeline、deployment_opening、end_turn_button、unit_palette_editor、gm_editor、terrain_brush、gm_font。详见 [编辑与出战名单](docs/art/battle/editor-party-20261204/README.md)。

2026-12-04 旧石地可视阻挡修复：营地白袍女在 (1,1) 无法向左下 (1,2) 移动，原因是旧 `surface="stone"` 被规则阻挡却没有石头实体，不能误报为已攻击。`BoardState.terrain_kind` 将旧石地归为 rock，复用 2 点耐久及破坏；`BattleWorld._sync_rocks` 按统一地形类型显示现有石头。旧编码保留兼容，替换或打碎后同步清除，石头仍无血条。验证 `godot --path game --script ../tests/battle/legacy_stone_visibility_test.gd`，预期 failures=0；覆盖真实营地出发、截图部署位置、阻挡显示、两次伤害、破坏后点击进入。另回归 rock_scene、gm_editor、combat_resolution、terrain_structure。[原因与实测](docs/art/battle/legacy-stone-20261204/README.md)。

2026-12-04 首轮预告与战斗操作。玩家部署时可看到原有敌人。确认部署后，敌人按顺序走位，最后一个走完时同帧显示攻击箭头、本轮增援裂纹并开放玩家操作。试玩的潜伏格复用路线 C 土褐色地裂与尘烟，每个洞独立伸展、保持、扬尘。回合末先结算攻击，空洞里的单位按自己的图集由地面逐帧钻出，堵住的洞再扬尘并保留下轮重试。右上角显示回合数。悬停「攻击顺序」在当前有效攻击者身上显示大红色像素编号，排序与结算共用。底栏「撤回移动」与 Z 共用当前角色的撤回判定。运行 `godot --path game --script ../tests/battle/goblin_emergence_visual_test.gd` 和 `godot --path game --script ../tests/battle/battle_turn_hud_test.gd`，均需图形渲染。[出土动画、操作及实测](docs/research/itb-reinforcements-20261204/README.md)

2026-12-04 部署与增援。试玩和营地出征都从左上外排往里退一排，普通空图部署 `x=1～3、y=1～6` 共 18 格。过滤后至多剩两格才按原作扩列，绿色提示与落位共用结果。编辑器「试运行」使用普通首岛四回合动态增援。保留手摆开局，无敌人时自动生成三只。三个模板为基础地精、射箭地精、飞行龙，基数 2／3／2／0，地上活敌加地下名额上限 6。先结算旧攻击、再尝试出土，然后才移动并预告。堵洞扣 1 血，保留同洞同兵种，末轮撤掉未出土者。运行 `godot --headless --path game --script ../tests/battle/goblin_reinforcement_test.gd` 和图形回归 `deployment_opening_test.gd`、`inline_playtest_test.gd`。原作地址、地形例外与实机截图见[部署与增援记录](docs/research/itb-reinforcements-20261204/README.md)。

2026-12-03 地精评分最新确认，覆盖下方旧的 5／6／7 分档、合击预测和确定性同分规则。基础地精、射箭地精、飞行龙沿用《陷阵之志》普通敌人的两阶段选招。任何活玩家 +5，正伤打活采集器 +5，正伤打普通同伴 −2，空格 0。每格先按候选占位重算旧预告，再独立比较位置分与攻击分。保留原作的历史瞄准格、任务优先格、同分随机与候补。玩家造成的挡箭结算实际友伤。运行 `godot --headless --path game --script ../tests/battle/goblin_fireline_test.gd` 验证七个阵型，预期 `Goblin fireline failures=0`。另回归 `goblin_planner_test.gd`、`goblin_priority_test.gd` 及 GPU 的 `inline_playtest_test.gd`。参见[当前评分表](docs/art/battle/deployment-sand-20261203/地精当前评分表.md)与[REA 核查及同窗口复测](docs/research/itb-friendly-fire-20261203/README.md)。

2026-12-03 射箭地精已接入：新模板 `goblin_archer`，编辑器单位页第六个图标，沿用点击图标连续放置、选中后改属性、关卡保存／试玩流程；旧投石与蛮兵只保留兼容。数值先沿用基础地精的3血／3移动／1伤试算，可调。上下左右锁定一个方向，射到棋盘边缘、只命中第一个单位或石头／石地／采集器；相邻也可射，不贯穿、不推动、不附带束缚。`GoblinRules.attack_aim()` 是评分、预告、合击与命中共同的射线入口，目标离开或插入阻挡会更新命中格，单位转身不改变锁定方向。合击按四条攻击通路匹配，同侧远近单位不能互相穿透计伤。美术复用现有地精肩部修正版射箭工程；行走／受击／倒地保持原身体动作，只以现有弓替换剑，工程 `archery/goblin-archer-carry-review.blend`。新验证 `godot --path game --script ../tests/battle/goblin_archer_test.gd`，预期 `Goblin archer failures=0`；详情 `docs/art/battle/goblin-archer-20261203/README.md`。不代表荆棘束缚已完成。

2026-12-03 黄色推动预演只在确认前瞄准有效目标格时显示。取消、离开有效格或确认攻击时立即收起虚影与箭头。碰撞图标采用上方 12 月 4 日的接触时序。`staff_effects_push_test.gd` 覆盖玩家与怪物混合目标的 24 种施法组合，并检查确认前后的箭头像素。

2026-12-03 遮挡与脚底预告修正：单位根开启嵌套 Y 排序，让实际脚底 `visual_root` 与石头／采集器共用排序；身体、附着特效与水波使用相同 Z，内部前后由子节点顺序维持。不能用已提前更新的逻辑终点排序行走或推动中的单位。红格与地面感叹号位于地面上、角色与障碍物下（Z=-1），既有红色弧形来源箭头保留。GPU验证 `godot --path game --script ../tests/battle/world_depth_test.gd`，检查五类单位前后遮挡、绕石连续行走、推动、采集器、脚底预告及路径不穿石头，预期 `World depth failures=0`。

2026-12-03 法杖／推动后续确认：三名玩家陆地和空中均复用原 `staff_fx_overlay.gd` 与奥术弹／落点爆发，动作图集的 impact 对法杖表示释放帧，伤害及推动在弹体到达时提交，不能换角色后只播身体。`staff_fx_anchors.json` 从现有图集紫晶像素提取锚点，更新法杖图集后用 `art-work/3d/combat-export/derive_staff_fx_anchors.py` 重建并核对源哈希。被推动者保持原朝向，包括受阻；边界只挡位移，不显示💥、不记碰撞、不附加伤害。瞄准落点显示四邻外推，确认后锁定原预测，持续到攻击／受击完成再清除，不因鼠标离开或操作球收起而消失。新验证 `godot --path game --script ../tests/battle/staff_effects_push_test.gd`，三角色×陆空×四方向共24种，预期failures=0。记录见 `docs/art/battle/staff-effects-push-20261203/README.md`。

2026-12-03 部署操作补充：部署阶段「传送」按钮的 disabled 每帧只能赋最终值，不能先禁用再启用，否则跨帧按下/松开会被 BaseButton 取消。部署阶段在角色图标旁提供“重新部署”，收回全部玩家，保留敌人、地形和角色属性；开战后隐藏且接口拒绝重置。将选中角色放到已部署队友格时，新角色占格、原角色回到待放置状态并成为当前选中，不自动互换两格；不允许替换敌人。所有玩家重新落位后才能完成部署。`deployment_opening_test.gd`、`inline_playtest_test.gd` 使用按下后等待5帧再松开的真实 GUI 事件；禁止再只用同帧按下/松开证明按钮正常。记录见 `docs/art/battle/deployment-controls-20261203/README.md`。

2026-12-03 回合最新确认（覆盖本日较早的手动“开始下一回合”方案）：玩家点击结束回合 → 地精结算已锁定攻击 → 本轮结束 → 自动进入下一轮 → 地精移动并预告 → 玩家行动。`round_complete` 保留为内部边界，攻击移动锁到 `start_next_round()` 才刷新；不再要求第二次点击，不在旧回合恢复移动。GM的预告／结算单步调试入口仍保留。验证复用 `tests/battle/goblin_phase_test.gd`、`end_turn_button_test.gd`、`inline_playtest_test.gd`。中文补字验证仍为 `gm_font_test.gd`。本轮记录见 `docs/art/battle/world-depth-20261203/README.md`；此前 `enemy-turn-font-20261203` 中的手动推进描述已被覆盖。

2026-12-03 地精评分后续确认：采集器6、满血玩家5、普通残血玩家6、一血玩家7、多怪可合击致死玩家7（最终分档，不相加）。保持实例ID行动顺序及原同分规则。Planner对先前有效预告和后续可攻击同目标的怪物做四邻站位匹配，避免重复使用同一站位；已足够致死的旧预告不再让额外攻击拿合击奖励，不增加额外过量伤害惩罚。新增 `godot --headless --path game --script ../tests/battle/goblin_priority_test.gd`，预期failures=0。覆盖此前评分未改的历史描述，当前表见 `docs/art/battle/deployment-sand-20261203/地精当前评分表.md`。

2026-12-03 沙尘／开局最新规则：沙地仅被攻击命中时起沙尘，走路、部署、推动落点均不触发；干净沙地允许双方攻击，沙尘格禁攻。出征及编辑器试玩先部署全部玩家，再由敌人移动并预告，最后玩家行动；部署可反复调整，不消耗移动次数。范围为画面左上半边（棋盘x=0～3），石头／石地／采集器及其他单位占位不可部署；光幕在部署期间也显示。第一关只有白袍女，精灵／德鲁伊经相遇入口 `camp_scene.recruit_character` 解锁，未制作相遇剧情；默认顺序白袍女、精灵、德鲁伊。`deployment_controller.gd` 管开局，正式战斗不依赖编辑器。新增验证 `tests/battle/deployment_opening_test.gd`（GPU）、`sand_attack_rules_test.gd`（可headless），预期failures=0。当前评分权重不变，详细盘点见 `docs/art/battle/deployment-sand-20261203/地精当前评分表.md`；覆盖旧“移动到沙地就起尘”和“首次手动结束回合才预告”的历史描述。

2026-12-03 致死推动与试玩修复：`battle_combat.resolve` 在直接伤害致死后仍兑现本次已预告的推动／碰撞，再执行已有死亡清理，后方单位／石头／采集器正常受碰撞伤害；边界不额外扣血。`level_editor.playtest` 将运行副本的 deploying 设为 false，复用原光幕，草稿状态不变。白袍女地面／空中剑已改用当日逐项通过的 lightweight downslash 工程图集，87帧/2.9秒命中；源衣袍仍只有呼吸，无独立攻击布料动作。本轮 combat_resolution、inline_playtest、eirvanna_integration、staff_push_regression、character_action_coverage 五项通过。来源与验收限制见 `docs/art/battle/lethal-push-white-sword-20261203/README.md`。覆盖旧白袍女新版剑“未接入”描述；其他新动作的审核和接入状态须分别核对。

2026-12-01 同窗口试玩更新：作者要求编辑后直接在当前窗口玩。`level_editor.gd::playtest` 不再创建固定1280×720 Window；暂停并隐藏草稿节点和离屏渲染，在原区域加载正式Battle运行副本。底部“返回编辑”恢复原节点与编辑状态，试玩伤害/位置/地形不回写草稿；重复试玩从草稿重建。试玩随宿主缩放，动画中暂禁切换。正式Battle不依赖编辑器，返回按钮由编辑入口注入。验证 `godot --path game --script ../tests/battle/inline_playtest_test.gd` 预期 `Inline playtest failures=0`；level_pipeline_test.gd已更新并零失败。截图/限制见 `docs/art/battle/inline-playtest/README.md`；覆盖旧“独立窗口”描述，保留独立运行数据原则。

## 2026-12-01 基础地精最新确认与实现边界

预告可见性后续修复：此前仅有淡红目标格且呼吸低谷全透明，未表达攻击来源。现在复用玩家红色纸带箭头，按每个锁定意图常驻显示攻击者→目标，不依赖鼠标或选中；同目标多攻击者仍逐条显示。运行态红格最低不透明度0.22，感叹号0.65。验证 `godot --path game --script ../tests/battle/enemy_intent_visibility_test.gd`，预期 `Enemy intent visibility failures=0`；记录 `docs/art/battle/enemy-intent-visibility/README.md`。此前“预告数据正确”不得作为预告画面清晰的验收证据。

后续作者要求临时“结束回合”按钮，已加在底栏右端，沿用普通控件。正式战斗/编辑器/独立试玩均可用；初次先移动并预告，之后每次结算旧预告、生成下轮预告并恢复玩家移动。行动中、玩家行走中和编辑模式禁用，连续推进防重入。GM展开时避让侧栏。只串联已有基础地精流程，不代表持续状态/波次/采集进度/胜负已完成。新增验证：`godot --path game --script ../tests/battle/end_turn_button_test.gd`，预期 `End turn button failures=0`；来源、实机截图和限制见 `docs/art/battle/end-turn-button/README.md`。

- 作者明确只先接基础地精：移动力3，上下左右相邻单格普通攻击，**没有推动**；不得恢复旧火油罐、蛮兵推动等未经确认技能。地精设计文档由另一对话重新梳理，本轮只读取，不代为改写。
- 怪物可穿过角色，玩家被怪物阻挡；移动终点不能占用已有单位格。未选玩家时点地精只显示移动范围，不给玩家控制怪物。新增单位图标当前为精灵、基础地精、德鲁伊；旧类型只保留关卡兼容。
- `battle/ai/` 为基础地精规则/评分/两阶段试跑；新版基础评分为角色5、采集器5、误伤−2、空格0。固定实例顺序、同分少走/行列顺序和无攻击时靠近目标是试跑策略，不能写成原作最终AI规则。编辑器“基础地精预告”移动并锁定方向，“结算地精攻击”提交已有动作的命中；完整回合、波次、持续伤害、胜负仍未串联。
- 采集器最大1血，受击归零切现有损毁素材，血条仅悬停/攻击预告显示；石头2血无血条。采集器上半部点击映射真实所在格，不穿透成后方地块。
- 地精行走复用现有 `goblin-walk-review.blend`，不改原始动作；源Action `Goblin Walk - fitted sword carry loop`，30fps、0～39帧，图集14帧/10.5fps。已独立打开实际Blender工程材质视图播放，属于接入审阅稿，作者视觉确认仍待完成。来源/哈希/截图/日志见 `docs/art/battle/basic-goblin/README.md`。
- 新验证：`godot --headless --path game --script ../tests/battle/goblin_planner_test.gd`、`goblin_phase_test.gd`；GPU运行 `godot --path game --script ../tests/battle/basic_goblin_review_test.gd`，预期各 failures=0。本轮另回归 combat_resolution、collector_health_visibility、staff_push_regression、unit_palette_editor、gm_editor、level_pipeline、static_move_ghost，全部0失败。Mac / Godot4.7.2 Compatibility / 基于1c822b9f未提交工作区，未Windows或人工鼠标验收。AI辅助接入/测试代码，未新增模型或原始动作。

本仓库用于开发和验证一款以守望为主题的单人 Game Jam 回合制战棋。使用 Godot 4.7.2 标准版和 GDScript。开发前必须先读 [项目结构](项目结构.md)、[README](README.md) 与[主策划](docs/design/游戏设计文档.md)，按本次任务查阅对应系统和附件。

## 文件归属

- `game/` 是 Godot 资源根。场景、运行时脚本、配表和已确认的游戏资产都放在这里。`res://` 从本目录起算。
- `tests/` 放测试脚本、测试场景和测试专用数据。测试加载正式工程资源，正式场景和脚本只依赖游戏目录内的资源。
- `game/art/` 保存跨系统复用的视觉资源与纯展示组件；`game/battle/art/` 保存战斗专用贴图、遮罩、图集及授权。二者不承载战斗规则或整场场景入口。
- `game/battle/terrain/` 保存地形渲染脚本与 Shader；`presentation/` 负责像素视口与显示。正式入口为 `game/battle/battle_scene.tscn`，当前仍未接入完整护采回合规则。
- F5 从 `game/title/title_screen.tscn` 进入标题页。「新游戏」从三人像素海报的王都进入《御前会议》，《御前会议》四格和《洛萨特宅邸》五格按原稿整页逐格出现并保留，两页读完后直接进入第一关部署。漫画里按 Esc 返回标题。「继续」直接恢复营地存档。单独运行营地、战斗或编辑关卡时分别打开 `game/camp/camp_scene.tscn`、`game/battle/battle_scene.tscn` 或 `game/level_editor/level_editor.tscn` 按 F6。选中 `game/level_editor/level_editor.tscn` 时，工具栏运行项目（F5）与运行当前场景（F6）都打开第一关编辑器。右侧按波查看、放置和删除敌人，第一波为开场，第 N 波在第 N−1 回合末尝试出土。关卡定义维护在 `game/levels/` 及其首岛子目录（地形、初始单位、任务），Battle 从 LevelData 构建独立运行副本；GM、文件读写与试览快捷键只在 level_editor。共用唯一 BattleWorld，禁止为地形／效果／测试复制 world。旧 terrain_scene.tscn 与 default_board.tres 仅保留兼容；旧专项预览在 tests/battle/archive/ 归档，正式运行不引用 tests/docs 或 level_editor。docs/art/ 保存来源与审阅记录，不是运行依赖。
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

- **角色形变必须多角度检查（作者 2026-11-30 补充）。** 每轮绑定或动作修改后，用本轮实际工程核对正面、背面、左右侧面及前后斜角，检查连续动作和起始、转折、最大弯曲、结束姿势。重点检查肩胯、肘膝、躯干体积、头颈连接及衣物拉扯，并与原模型和原始动作对照。作者允许最终像素尺度下不明显的少量穿模，不代表允许人体结构塌陷、异常扭曲或轮廓破坏；禁止只靠缩小图片、减弱动作或选有利视角宣称通过。保留带角度、帧号和工程版本的检查记录；检查失败的草稿不得作为成品接入。
- **角色与动画每轮必须在 Blender 实际打开交接（作者 2026-11-29 补充）。** 每次完成制作或修改后，打开本轮实际 `.blend`，切到正确角色、Action 和播放范围，使用能看清材质与身体的视图并播放动画，让作者直接检查和接着编辑。GIF、视频、后台渲染成功或文件链接不能代替这一步；核对当前打开的文件与本轮版本一致，并明确当前是检查稿还是已通过版本。保护其他 Blender 窗口和未保存修改，必要时另开实例。交接记录写清工程路径、动作名称、帧率、循环范围、尚未解决的问题；未完成 Blender 实机展示不得声称已经交接完成。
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
- 正式关卡按玩家存档出征。营地在战场创建前提供已入队角色、实际配装和强化后的数值，回营依据离营本金和本关战果结算。编辑器试玩使用关卡自己的角色与属性。运行 `godot --headless --fixed-fps 60 --path game --script ../tests/battle/campaign_loadout_test.gd`，核对同一关的两种队伍、重新部署、实战攻击、钱包与存档关序。
- 修改前核对当前分支与工作树。Mac 与 Windows 的协作使用提交号报告已测版本，涉及共享工程配置时同步变更。提交 AI 生成内容时更新相应开发记录，方便赛后整理声明。

## 从仓库根目录验证

标题页用 `godot --path game --fixed-fps 60 --script ../tests/title_screen_test.gd` 验证。测试用独立临时存档，核对确认稿像素、四种窗口下的居中菜单、王都塔尖转场、漫画逐格阅读、真实设置菜单、首战回营后的续读、新开覆盖与退出。可通过 `TITLE_CAPTURE_DIR` 保存当前版本画面。

战斗移动与武器说明用 `godot --path game --script ../tests/battle/player_action_preview_test.gd` 验证。选中友军或查看敌人时，脚下的蓝色地格与绿色移动格共用棋盘投影和悬停填充透明度。行走时以当帧脚底所在格为准。夹道中，玩家可穿过队友到达空格，敌人挡路。攻击说明跟随当前单位的攻击力、推拉、满血增伤和采集器保护。运行 `godot --path game --script ../tests/battle/action_ui_boundary_test.gd` 检查三种窗口下操作球和说明面板的位置。两项预期均为 `failures=0`。

以下命令假设 Godot 4.7.2 标准版在终端中的命令名为 godot。也可用本机 Godot 可执行文件的路径替换它。

```sh
godot --headless --editor --path game --import
godot --headless --path game --quit
godot --headless --path game --script ../tests/expedition_test.gd
godot --headless --path game --script ../tests/economy_test.gd
godot --headless --fixed-fps 60 --path game --script ../tests/battle/level_tax_test.gd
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
图形运行 `godot --path game --script ../tests/camp_foreground_ui_test.gd`，从营地点击商店，核对游戏窗口尺寸与标题，以及 800×600、1440×720 下柜台、按钮和留边的实际画面。[最大化窗口实拍](docs/reviews/shop-window/maximized.png)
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

2026-11-30 战斗头顶 UI 适配：单位提供 `get_ui_head_position()` 世界坐标锚点；精灵 `head_height=44` 为脚底到头顶的原生像素高度，经过 visual_root 变换跟随实际行走位置，地精占位物沿用18像素。血条在头顶上方11原生像素，原操作球布局整体随头顶上移，攻击弧线起点改为头顶下方12像素。攻击／技能开始后，三颗操作球在0.18秒内缩至隐藏，同时停止命中与说明面板；血量、状态、目标范围保留。Esc／右键取消或完成目标选择后，0.20秒恢复操作球，支持中途反向恢复。技能仍为未装备试样，不新增技能规则。验证复用 action_feedback_test.gd、movement_balls_test.gd、status_icons_test.gd，包含收起中间态、隐藏命中、恢复、四朝向与移动跟随。AI 辅助修改代码，未新增美术资产；外观待作者审阅。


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


2026-11-30 移动与推动预览：移动落点复用真实角色图集（35% 不透明）；推动落点复用受推单位并染黄（40% 不透明）。四方向黄色箭头按棋盘投影贴地，按作者后续修订去掉前端横杠，尾端在受推单位当前格，尖端指向预计落点格。后方被单位、石地／岩石或边界阻挡时，接触处显示系统 Emoji 💥，不显示未来虚影。`push_prediction.gd` 为只读预览，不执行推动、伤害或地洞死亡；战锤额外范围继续待确认。验证：`godot --path game --script ../tests/battle/push_preview_test.gd`，预期 `Push preview failures=0`。AI 辅助实现用户明确授权的箭头与预览代码，复用已有角色资源及系统 Emoji；未新建角色资产，未改 Blender 工程。


2026-11-30 战场 GM：`unit_stats_controller.gd` 改为单位／地形双 Tab，F1 开关，保留原面板样式；下方独立武器选择移到 GM。`battle_unit_roster.gd` 保存可增删的单位实例，各自属性、武器、状态和行动预算，完整占位列表供寻路、攻击和推动预览共用。模板为精灵、三种试算地精、固定 1 点生命的水晶采集器；作者本轮选择采集器暂复用现有方块，占位地精也继续沿用，不接入旧采集器 PXO 或未验收地精素材。地形编辑经 BoardState.set_cell，清除回普通地面，不删同格单位；所有修改仅当前运行，不写原地图。验证入口 `godot --path game --script ../tests/battle/gm_editor_test.gd`，预期 `GM editor failures=0`；截图 `docs/art/battle/gm-editor/`。AI 辅助代码，未新增美术素材；未实现正式伤害／AI／回合／采集结算，未增加 GM 撤销或存档功能。

2026-11-30 关卡结构更新（覆盖此前 GM 仅运行态、单一运行入口约定）：正式 `battle_scene.tscn` 接收 `level`，默认 `levels/default_level.tres`；编辑工具在 `level_editor/`，可显式读写 `.tres` 并独立试玩，测试在 `tests/` 加载对应入口。共享单位模板／实例实现位于 `battle/units/`。旧 presentation 中两个脚本只保留兼容继承，正式 battle 不加载 GM 或编辑文件逻辑。原 R、1～4、C、S 和 F1 试览快捷键仅编辑入口可用。新增验证：`godot --path game --script ../tests/battle/level_pipeline_test.gd`，预期 `Level pipeline failures=0`，覆盖关卡保存／重载、运行隔离、无效数据与空关卡。不得将旧历史段落中的 terrain_scene/default_board 再恢复为新关卡权威来源。


2026-11-30 沙地纹理修复：地面 Shader 原有 11 个自定义 sampler，在本机 Compatibility 路径与引擎保留槽冲突，沙地高度／法线读到默认白图／平面法线。`BattleWorld.refresh` 将沙格、石地覆盖率、草底洞合到 12×12 RGB 图，共用 terrain_regions 采样器（最近邻、不重复）；原 blend_breakup 放到 ContinuousGround 的基础 TEXTURE 槽（最近邻、重复）；原沙地法线／高度以相同尺寸、格式和完整 mip 链组成 Texture2DArray 两层，使用一个 sampler。总计 7 个自定义 sampler + 基础纹理槽，不改原素材、UV、沙岸、颜色或光照参数。原 `sand_regions` / `stone_regions` / `pit_grass_regions` 参数改为 terrain_regions 的 RGB 通道。

真实 GPU 验证：`godot --path game --script ../tests/battle/sand_texture_test.gd`，不可加 --headless；预期 `Sand texture failures=0`，检查原贴图每层数据、sampler 数量上限、实际沙纹法线响应、三通道更新和清除。对比与来源记录见 `docs/art/battle/sand-texture-fix/README.md`。此前“无报错”及结构测试未覆盖这一视觉故障，本次不将此前截图记为沙纹通过；Windows 尚未复验。


2026-11-30 攻击箭头攻击力：有效单位／空格目标在红色箭头中段上方显示红色数字，读取 `current_attack_power()`，与攻击说明共用当前单位实例的 attack_power；不计算状态倍率后的最终伤害。作者随后要求改为像素数字：`presentation/pixel_digits.gd` 保存本次明确授权制作的 0～9 五列七行点阵，按整数像素块绘制、无抗锯齿。默认 3 倍战场缩放时每块 5px、字高 35px，保留此前放大的尺寸；最小每块 3px、字高 21px。沿用箭头红色，不增加面板或点击命中区域。数字随锁定箭头淡出／隐藏；非法格、界面、取消、确认、技能、窗口移出与编辑暂停时隐藏。`_attack_curve_points` 共用箭头与数字锚点，`_draw_attack_ribbon` 保留原绘制并追加数字。

验证：`godot --path game --script ../tests/battle/attack_power_hint_test.gd`（真实 GPU），预期 `Attack power hint failures=0`。测试注入坐标调用同一正式绘制函数并检查红色像素，不移动系统光标；覆盖单位、空格、四武器、实时数值、动画隐藏、取消／确认与三档窗口尺寸。截图及记录：`docs/art/battle/attack-power-hint/`。AI 辅助 UI 代码；像素数字为作者本轮明确授权制作的点阵字形，不使用外部字体素材；Mac Compatibility 实测，Windows 未复验。


2026-11-30 战场轻微缩小：按作者“稍微缩小”要求，`pixel_world_view.gd` 新增 `battle_zoom=0.9`，在 SubViewport 的 canvas_transform 中将世界投影缩小 10%，继续以整数倍率和最近邻放大像素视口。关卡格子、角色属性、地形数据与屏幕 UI 字号不改；世界↔屏幕坐标仍通过同一 canvas_transform 互逆换算。边界缩放测试覆盖八种尺寸及恢复尺寸，均无边界顶点裁切；攻击数字 GPU 与 GM 点击放置回归通过。本项是镜头轻微缩放，不代表任意边缘位置的所有 UI 都已有自动避让。


2026-12-01 操作按钮屏幕边界修复：`attack_interaction.gd::_layout_action_balls()` 保留三球相对布局、尺寸和动画，将整组限制在距屏幕边缘8像素的可见范围，避开底部提示条及展开的右侧 GM 面板；使用展开尺寸计算边界，攻击收缩期间中心不跳动，圆形命中使用修正后的实际位置。保持 `battle_zoom=0.9`，没有再次缩小场景或修改美术。仅修复操作按钮，不代表所有头顶血条／状态或任意单位遮挡均完成避让。

验证：`godot --path game --script ../tests/battle/action_ui_boundary_test.gd`（真实 GPU），预期 `Action UI boundary failures=0`。复现截图2700×1519、角色(1,1)、右侧GM打开；另覆盖1280×720、800×600、四角格子、GM开关、圆形命中、收缩中心稳定、攻击隐藏和取消恢复，结果零失败。攻击像素数字 `attack_power_hint_test.gd` 回归亦零失败。Mac / Godot 4.7.2 Compatibility / 基于551e813的未提交工作区；截图 `docs/art/battle/action-ui-boundary/`，已目视核对2700×1519复现场景与800×600图。未进行Windows验收或人工鼠标验收；AI辅助代码，未新增美术资产。


2026-12-01 落点虚影静态化：按作者要求，`unit_preview_ghost.gd` 创建的移动／推动虚影禁用整个节点树的 process，固定使用已有图集站姿，不绑定战场涉水状态，不播放下沉、行走、施法或子节点动画。鼠标切换落点只更新位置与朝向；移动35%、推动40%的半透明与黄色染色不变。真实角色仍使用原行走与逐步涉水逻辑，确认移动后才播放。复用现有素材，没有修改角色图集、Shader或Blender工程。

验证：`godot --path game --script ../tests/battle/static_move_ghost_test.gd`（真实GPU），预期 `Static move ghost failures=0`。覆盖水陆反复切换、站姿／下沉偏移／时钟不变、移动与推动虚影在0.08及0.25秒后像素完全一致，以及注入正式点击后真实角色行走、逐步下沉、到达水格与行动用尽后虚影隐藏。Mac / Godot 4.7.2 Compatibility，零失败；隔离背景的虚影截图 `docs/art/battle/static-move-ghost/`。未进行Windows或人工鼠标验收，AI辅助修改代码。


2026-12-01 地编笔刷和可破坏地形（作者最新分类覆盖旧采集器单位／占位约定）：普通地面、水、沙、草、地洞改为图标按钮；选定后鼠标旁显示同源缩略图、对应格高亮，点击直接替换，可连续点击，不再先选格／改下拉／应用。地形选择不会覆盖当前笔刷。成功／失败在面板给出格子坐标与结果。右键、Esc、切页、隐藏面板结束笔刷。石头和水晶采集器都放在地形页，血量保存到 BoardState.cells 的 terrain_health。作者明确石头2点但不要显示血量：场上不给石头创建血条，编辑器可查看／修改当前值；采集器沿用1点及其血条。两者保持固定地形占位，不进入角色名单，移动、放置、弓箭与推动碰撞共用状态。仅实现编辑与展示，不新增正式伤害或采集结算。

远端main已快进至1c822b9（Windows采集器三态／晶光／裂口泄气），保留本机未提交修改并解决自动暂存恢复冲突；原素材、许可和Blender工程均已收到，无本轮美术修改。默认关卡(5,6)展示采集器，LevelData兼容旧collector单位条目并转为地形，新保存只写cells，防止重复生成。原Windows collector标记继续兼容；三态调试位于地形页，正式battle无GM或状态快捷键。

一键清空场景：清除全部角色、石头、采集器、地形与状态，恢复普通地面，不自动覆盖关卡文件。可继续放置、保存和试运行空关卡。新增GPU测试 `godot --path game --script ../tests/battle/terrain_brush_test.gd`，预期 `Terrain brush failures=0`；缩略图重建 `godot --path game --script ../tests/battle/render_editor_brush_icons.gd`，仅复用BattleWorld现有渲染，不能另画替代地形资产。同期回归gm_editor_test、level_pipeline_test、crystal_collector_test。记录与演示在 docs/art/battle/terrain-brush/，基于1c822b9未提交工作区，Mac / Godot 4.7.2 Compatibility，Windows未复验。AI辅助交互、数据适配与测试代码，复用现有资源。

地编交互审阅：`godot --path game --script ../tests/battle/editor_brush_review.gd`，打开正式编辑器并停在地形页，不改默认关卡文件。本轮地编、GM、关卡管线、采集器GPU测试均零失败；结果对应1c822b9未提交工作区，详见docs/art/battle/terrain-brush/README.md。


2026-12-01 攻击后移动限制（作者本轮明确规则，覆盖旧主策划中允许攻击后继续移动的含糊表述）：默认确认有效攻击目标即锁定该角色本轮移动，剩余移动次数归零，移动范围／虚影立即隐藏；清除此前移动撤回历史，Z、切换／重选角色、改武器不能绕过锁定。进入瞄准后取消、右键／Esc或无效目标不消耗移动。先移动后攻击允许，攻击前的移动仍可撤回。其他角色行动独立。运行态 `movement_locked_after_attack` 存在单位实例记录中，不作为关卡字段保存；现有GM“重置所选角色行动”解除锁定。完整回合推进尚未接入；游击纹章等攻击后移动例外尚未接入，本轮不虚构装备效果，也未新增伤害结算或攻击次数结算。

新增验证：`godot --headless --path game --script ../tests/battle/attack_movement_lock_test.gd`，预期 `Attack movement lock failures=0`。通过正式输入入口覆盖四武器有效攻击、有效空格、取消／无效目标、移动后攻击、撤回阻断、角色切换与重选、调试预算不可绕过、重置恢复及运行态不序列化。Mac / Godot 4.7.2 / 基于1c822b9未提交工作区，零失败；AI辅助逻辑修改，无美术修改。


2026-12-01 采集器生命按需显示（覆盖此前常驻血条）：默认隐藏，仅在鼠标命中采集器当前图集帧的不透明像素，或当前有效攻击瞄准格为该采集器，或可见敌方攻击意图标记其格子时显示。单纯处于武器范围内不显示；隐藏的历史threatened标记不触发。移开、取消瞄准、移到界面、窗口移出／失焦会清除悬停／瞄准显示；仍有有效敌方预告时保留。石头继续不创建血条。三态使用各自精灵轮廓命中，图集透明角不命中，生命值实时读取terrain_health。实现位于attack_interaction.gd的_refresh_collector_health_rows，生产每帧和测试使用同一坐标／窗口状态入口；不修改美术、伤害或地形规则。

新增GPU验证：`godot --path game --script ../tests/battle/collector_health_visibility_test.gd`，预期 `Collector health visibility failures=0`。覆盖默认隐藏、模型上半部悬停、移出、透明像素、范围与实际瞄准区别、取消、编辑暂停、窗口状态、敌方预告、三态、实时血量和删除清理，并实际检查血条红色像素；本机零失败，截图docs/art/battle/collector-health-visibility/。Mac / Godot 4.7.2 Compatibility / 1c822b9未提交工作区；未进行Windows或人工鼠标验收。AI辅助显示条件与测试代码。


2026-12-01 地形互斥更正（以作者最新要求覆盖此前叠放实现）：普通地面、水、草、沙、洞、石头和水晶采集器均为整格地形，同格只保留一种。石头／采集器笔刷直接替换旧地表，普通地形笔刷也会移除旧石头／采集器及其生命／外观状态。BoardState.set_cell 集中规范化；保留旧 obstacle/collector 编码以兼容现有渲染，其 surface=plain 仅是绘制底面，不表示可编辑的第二层。LevelData.create_board 经同一接口迁移旧叠层数据，不修改源资源。仅修改生命或预告字段不替换类型、不重置伤势；同类型重复笔刷也保留当前生命。石头最大2点且不显示血条；采集器最大1点，仅悬停／攻击预告显示血条。新增逻辑验证：`godot --headless --path game --script ../tests/battle/terrain_replacement_test.gd`，预期 `Terrain replacement failures=0`；覆盖64种有向替换、状态清除、原子拒绝、旧关卡迁移及保存重载。实际GUI／渲染替换继续使用 terrain_brush_test.gd。AI辅助代码，未新增美术资产。

2026-12-01 作者要求接入实际攻击和已有受击动作：新增 BattleCombat，由实际命中事件统一提交伤害、推动、碰撞、地洞归零和可破坏地形生命变化；推移播放受击而非行走，输入锁定到本次动作结束。精灵剑／弓不再统一播放法杖。复用已有精灵、地精、德鲁伊工程导出图集，原模型／绑定／动作不改；不得用未通过的地面德鲁伊稿替换已确认悬浮版。`druid` 为新增可放置玩家模板，悬浮外观不代表空中类型。三地精模板共用已选地精外观，未虚构投石／战锤专属动作。战锤当前无已确认人物动作，只执行规则，不能拿法杖冒充。

作者本轮澄清战锤：攻击方向是上下左右选一，效果范围是前方横排三格，三格沿攻击方向推一格；替代旧“范围待确认”说明。预览与结算必须共用 weapon_targeting.damage_cells / push_directions。默认碰撞单位双方各1点、石头2点碎后普通地形；采集器1点归零使用已有残骸态；边界仅阻挡，不自创边界伤害。回合、AI、持续状态伤害、装备例外和奖励仍单独待接，不宣称完整战斗完成。

验证：`godot --headless --path game --script ../tests/battle/combat_resolution_test.gd`，预期 `Combat resolution failures=0`；`godot --path game --script ../tests/battle/combat_visual_test.gd`，预期 `Combat visual failures=0`（实际GPU）。图集和动作来源记录见 `game/battle/art/units/combat/SOURCE_LICENSE.md`、`clips.json`，实机记录见 `docs/art/battle/combat-integration/`。AI辅助代码与已确认资源导出，保留第三方AI来源标记；未制作新角色模型／骨骼动作。

角色专项验证：`godot --path game --script ../tests/battle/combat_characters_test.gd`，预期 `Combat characters failures=0`，覆盖三角色四朝向受击／倒地、德鲁伊三武器及当前武器静止虚影。


2026-12-01 法杖命中与击退显示修复：攻击先命中可见角色、再判断射程，禁止跳过非法单位转而攻击其背后地块；受击切换不能把推动中的 visual_root 提前吸到终点。规则仍为中心受伤、四邻向外推。新增回归：`godot --path game --script ../tests/battle/staff_push_regression_test.gd`，预期 Staff push regression failures=0，覆盖四向德鲁伊施法、友军中心不移位、预告与实际落格、命中首帧及连续位移、近身非法目标不穿透。Mac Compatibility 已通过，另四项战斗回归通过；记录见 docs/art/battle/staff-push-fix/README.md，未宣称完整复现作者当时未提供的布局或 Windows 验收。


2026-12-01 单位编辑流程：作者要求点角色图标连续放置、放置时不能调属性、选中已放角色后在右侧调属性。图标复用正式图集首帧（AtlasTexture 裁透明边），三种地精仍用已确认同一模型并用名称区分；不新造头像。新放单位使用模板默认值，与被编辑实例隔离。新增GPU验证：`godot --path game --script ../tests/battle/unit_palette_editor_test.gd`，预期 Unit palette editor failures=0；覆盖真实GUI图标点击、连续放置、预览阻挡、属性隔离、右键/Esc转选择、棋盘外头部选择、800×600与1280×720、切Tab及F1、关卡快照。记录见 docs/art/battle/unit-palette/README.md。


2026-12-02 白袍女与黑边修复：作者要求接入已有白袍女，新增 `eirvanna` 玩家模板和同源单位图标。使用 volume-fixed 与 hit-review 两个既有工程，13段地面/空中动作；单位类型选择动作，空中移动复用悬浮，预览虚影保持静止；武器使用同一伤害/推动链。导出器停止额外补轮廓，并清理现有角色图集RGB(26,20,36)专用描边，保留模型暗部。运行 `godot --path game --script ../tests/battle/eirvanna_integration_test.gd`，预期 `Eirvanna integration failures=0`。本轮此测试及单位图标/GM/静止虚影/战斗结算回归均0失败，60张图集描边检查0失败。来源、截图及原生Blender记录见 `docs/art/battle/eirvanna-integration/README.md`；未修改源模型、绑定或Action，未Windows验收、未提交推送，最终游戏外观待作者审阅。


2026-12-02 营地前景/UI：作者明确授权在 Pixelorama 依据附件绘制暗色土坡、花草与背影，后续更正为炭黑袍、深灰细节而非绿色，人物必须完整站在坡顶，不能被山坡遮成站在坡后。背影有12帧呼吸，默认离开60秒/渐入2秒/停留120秒/渐出2秒，渐入渐出不移动脚底；未制作行走。镜头 Shader 复用商店 vignette，仅营地后景 z14；前景父z15独立高斯模糊、UI z30。底部装备/商店/锻造炉/图鉴/出发；角色纹章配装移入装备背包，赎回只在有营地库存宿主的商店内。原件 `art-work/2d/environments/camp-foreground/*.pxo`，AI辅助原生Pixelorama脚本绘制，逐层逐帧回读。当前审阅稿待作者视觉确认，未提交发布；此授权不扩展至其他原创资产。GPU验证 `godot --path game --script ../tests/camp_foreground_ui_test.gd`，预期 `Camp foreground UI failures=0`；`-- --review` 打开立即显示人影的审阅入口，正常营地仍等待60秒。记录见 `docs/art/camp/foreground-ui/README.md`。


2026-12-02 营地前景后续纠正（覆盖前段“完整露脚站坡顶”）：作者明确否定侧视小山包与缩小全身；要有纵深透视的前景地表，人物从右下角向上走，停留时只露半身。当前审阅实现按画面下边缘裁切（具体裁切关系待视觉确认），不再以坡面遮身体或露鞋脚验收。60秒等待/4秒步行入场/120秒停留/4秒步行离场；独立步行与呼吸图集，非原地淡入。保留炭黑袍、前景模糊和后景镜头分层。验证 `godot --path game --script ../tests/camp_foreground_perspective_test.gd`，预期 failures=0；追加 `-- --review` 打开审阅，R重播入场。图与限制见 `docs/art/camp/foreground-perspective/README.md`。技术通过不等于作者认可透视与氛围。


2026-12-02 前景动画横缝：Pixelorama脚本的逐源像素前推与位移取整曾漏掉完整目标行，12帧呼吸中7帧漏背景。改为逐目标像素反向最近邻取样，步行/呼吸共用sample_deformation；不能用PXO与PNG一致或少量截图证明动画实体连续。新增 `godot --path game --script ../tests/camp_foreground_seam_test.gd`，全24帧实体内区透明漏点应为0，实际高斯渲染内区alpha应为1，预期 `Camp foreground seam failures=0`。记录 docs/art/camp/animation-seam/README.md。


2026-12-02 营地前景最新参数：作者要求“前景再暗一点”“然后离开就20s”，前景组modulate=Color(0.8,0.8,0.8,1)，人物到位后停留20秒再离开，覆盖之前120秒。仍等待60秒、4秒入场、4秒离场；alpha不降低，防止重新透背景。


2026-12-02 前景颜色最新要求：作者否定仅压暗20%的效果，后续说“要不就纯黑得了”。现按本轮要求将土坡、花草、人物整组设置RGB=0、alpha=1，作为纯黑前景剪影审阅；覆盖此前0.8乘色及保留可见内部明暗的显示约定。源PXO色稿保留。高斯边缘与20秒停留不变，实际渲染核对见 docs/art/camp/foreground-black/README.md。


2026-12-02 作者纠正营地前景时间与离场（覆盖此前20秒停留及背影倒退）：`foreground_observer.gd` 缺席20秒、入场4秒、停留120秒、原地右转1.5秒、面朝右下6秒步行离场；`turn_texture` 与 `exit_walk_texture` 分别接新Pixelorama12帧图集，离场独立offset=(210,144)，不再倒放背影。保留半身、纯黑前景及原高斯模糊分层。实际GPU透视/时间测试、48帧接缝测试、UI回归均0失败，记录 `docs/art/camp/right-turn-exit/README.md`。审阅入口 `godot --path game --script ../tests/camp_foreground_perspective_test.gd -- --review --exit-review`，D重播离场/R重播入场，仅测试快捷键；新版已修改与测试，作者外观确认仍待完成，未提交发布。

2026-12-02 营地镜头与打光按正式 GPU 画面核对。营地 z14 复用原 HD-2D 光学镜头，右上林光与火盆局部点光照在营地内，前景高斯和 UI 后绘。运行 `godot --path game --script ../tests/camp_lighting_test.gd` 验证景深、泛光、两处光源与分层，预期 `Camp lighting failures=0`。同帧对照见 `docs/art/camp/lighting/`。

2026-12-02 营地加入连续昼夜、远树间的薄雾和随风草簇。运行 `godot --path game --script ../tests/camp_atmosphere_test.gd` 检查晨昏与夜间火光、雾的遮挡、草根固定和时钟回绕，预期 `Camp atmosphere failures=0`。末尾附加 `-- --review` 可打开实时预览。实拍与地面对照见 `docs/art/camp/day-cycle/`。

营地日照采用镜头面朝北的约定。右侧日出、正午高照、左侧日落。上述昼夜测试同时比较同一太阳高度的晨昏画面，检查远天亮区、角色肩部受光、脚边投影换向和正午光束斜率。

2026-12-02 营地前景以作者最后指定的普通圆顶封闭帽兜为准。人物四段动画全程纯黑，帽顶与肩领表现转向。保留 120 秒停留、右下离场、20 秒场外间隔。现有 camp_foreground_perspective_test.gd 检查圆顶帽形、两肩先收再展、45 帧转身衔接 60 帧步态和离场边缘，camp_atmosphere_test.gd 加验精灵各帧都压在相邻树干之前。[当前营地实录与同帧遮挡](docs/art/camp/round-hood/README.md)。

营地树影验证使用实际 GPU 运行 `godot --path game --script ../tests/camp_tree_shadows_test.gd`，预期 `failures=0`。覆盖五层树林的全部平铺实例、三棵独立树、队员当前姿势、篝火和视差。日影须从物体轮廓沿可见光束落到受光草地，清晨在根部左前方，午后在右前方。正常机位中左边缘两棵近树的根位于底栏后，逐棵关闭投影时，底栏上方应没有反向长影。另在树根可见的机位核对实际落点。来源与实拍见[营地树影](docs/art/camp/tree-shadows/README.md)。


2026-12-03 角色动作补接：按作者“已有动作可以接入”和“龙作为飞行近战敌人”的要求，补接25段图集。精灵relaxed悬浮包；德鲁伊ground/air变体、fast下劈、backward受击、legs-fixed倒地；地精待机/头部受击；白袍女回归保留静止悬浮移动。龙为dragon模板，3血/3移动/1伤害临时调试值，空中相邻单格咆哮，第29源帧(24fps)命中、不推动，共用敌方AI/预告/回合；没有受击/死亡素材，不冒用人形动画。胸/头受击轮换仅显示，不加伤害规则。图标复用对应待机图集，编辑页现5个单位图标。新增 `godot --path game --script ../tests/battle/character_action_coverage_test.gd`，预期 `Character action coverage failures=0`；本轮13项回归0失败，50张图集无空帧/人工描边且龙翅膀无裁切。来源、SHA、实机画面和原生Blender交接见 `docs/art/battle/action-coverage-20261203/README.md`。原模型/绑定/Action不改；地精弓箭、荆棘施法与素材、战锤替换适配、白袍女同步新剑轨迹、龙受击/死亡仍缺。战锤模型与复用剑动作已经明确，不再误报“未选定”；相关决定在review-tools/hammer-motion-decision.json与enemy-action-decisions-20261202.json。未Windows验收、未提交推送。

2026-12-03 锻造炉展示后续确认。作者要求撤下商店柜，同时去掉卡牌，只保留《小丑牌》式动效。武器、图纸和符文直接显示项目已有像素图，名称固定。悬停抬起并随鼠标轻转，按下压缩，松手选中。空槽和库存符文按原方式点选，确认才付款。左侧石炉和铁砧的首锤触发余额反馈。正式营地通过 `bind_state` 传入同一 ForgeState。界面、物件和工坊分别位于 `game/forge/forge_scene.gd`、`forge_item.gd` 和 `forge_background.gd`。运行 `godot --path game --script ../tests/forge_scene_test.gd` 生成十三张截图并验证五种分辨率、物件与标签的独立运动、键鼠选择和营地到战斗的结算，预期 `Forge scene test failures: 0`。加 `--headless` 可验流程，加 `-- --review` 可交互审阅。作者随后选定《夜勤人》铁匠铺的浅色纸面并同意接入营地，要求美术和颜色沿用本作。暖米纸面、林地绿和土金优先读取共用的 `game/camp/camp_palette.gd`。入炉时通过 `bind_camp_lighting` 复制营地昼夜镜头，只给炉房调色。回放、同机位对照和参考见 `docs/art/forge/README.md`。

作者随后指定在 Pixelorama 制作摊开的锻造手册，并要求逐项设计控件。当前书本和控件的可编辑原稿在 `art-work/2d/forge/folio/`，运行时从 `game/forge/art/folio/` 取图。左页陈列物件，右页显示配方。强化与制作用黄铜扣，返回与次操作用缝线皮扣，模式切换用布书签，永久清除的最终确认用封蜡。此绘制授权限于锻造手册。

2026-12-04，作者用手稿更新为右侧单封皮配方页、左侧散纸。武器签和侧签夹在两层纸之间，签面单色，选中只换底色。符文读取原石的正面刻印。斜剑整枚沿剑脊镜像，长弓与锤柄使用胡桃棕，锤头使用中性铁灰。生命值强化单行显示实际变化，长弓为「生命值 2 → 3」。用 `godot --headless --path game --script ../tests/forge_pixel_art_test.gd` 检查 15 个武器和功能图标区域的外轮廓、溢出、对称与材质色阶，预期 `Forge pixel art failures=0`。营地实机、窄窗与支付仍由 `forge_scene_test.gd` 验证。[当前原稿与实机](docs/art/forge/README.md)。

2026-12-04，作者更新锻造书页交互。左侧页签为「升级」「制作」，顶部在当前页签内选择武器。点击武器槽，在中页下缘滑出方格背包。拖放按实例 UID 识别，成功扣费后在目标槽播放金色落印。点选空槽和库存实例仍可在右页确认。点已装备的符文直接显示完整拆卸与永久清除，沿用既有退款与低储备确认。运行 `godot --path game --script ../tests/forge_scene_test.gd -- --drawer` 单独检查真实鼠标拖放、重复实例、费用、取消、落印、空背包和窗口适配，预期 `Forge rune backpack failures: 0`。

2026-12-04，作者选用商店晶石外观，要求带刻印的一面正对观众。手册中的装备槽、背包、拖动影像、强化行、详情与装备闪光均使用同一商店符石的正交正面取帧。空槽保留已有槽框。武器与槽位之间留出纸面，装备时只有晶石自身回弹并闪金。运行 `godot --path game --script ../tests/forge_scene_test.gd -- --stones` 从真实商店与锻造炉取图，并检查五枚符石在拖动中的刻印方向，预期 `Forge shop stone faces failures: 0`。用 `godot --path game --script ../art-work/2d/forge/bake_rune_icons.gd -- --check` 核对正面 PNG 与当前商店原模型。

2026-12-04 锻造控件后续确认。返回键、武器效果、钱包与强化选框统一切角，框体按原尺寸切片，四边各保留八像素。只用一层外轮廓，选框水平和垂直均镜像。粉尘和硬币在 Pixelorama 重绘，钱包与价格读取同一 16 × 16 原格。源图与实机分别由上述两项测试核对。[控件实机对照](docs/art/forge/22-controls.png)。


2026-12-04 头顶UI与射箭地精待机：血条18×4，状态图标12×12、中心间距10；悬停命中与说明锚点共用尺寸。射箭地精idle由静态持弓帧补为现有地精呼吸动作，独立适配工程archery/goblin-archer-idle-review.blend，30fps 0～49帧，正式18帧/10.8fps循环。移动／射箭／受击后恢复，预演虚影仍静止。验证 `godot --path game --script ../tests/battle/goblin_archer_idle_test.gd`、status_icons_test.gd、hover_context_test.gd，均failures=0；来源、Blender实机播放和六角度记录见docs/art/battle/goblin-archer-idle-20261204/README.md。


2026-12-04 光幕启动：运行正式战斗及每次编辑器试玩，原光幕从地面升起0.9秒并出现上射束头／拖尾，随后保持原随机上射周期；部署到战斗不重播，编辑草稿仍隐藏。复用现有laser_boundary.gdshader，不新建视觉资产。运行 `godot --path game --script ../tests/battle/boundary_startup_test.gd` 验证实际GPU升起帧、向上移动像素与两次试玩，另回归boundary_viewport_test.gd、inline_playtest_test.gd。来源与结果见docs/art/battle/boundary-startup-20261204/README.md。

2026-12-04 营地开局移动专项核查：`godot --path game --script ../tests/battle/camp_opening_movement_test.gd` 真实GUI连续两次营地出发、部署与左下移动。隔离敌人随机占位后failures=0；当前未复现“刚部署就已攻击”，不能声称已修复该现场。截图的GM编辑入口与本机旧嵌入进程是待复核运行版本线索，记录见docs/art/battle/camp-opening-movement-20261204/README.md。
