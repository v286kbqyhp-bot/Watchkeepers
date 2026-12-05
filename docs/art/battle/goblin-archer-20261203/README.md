# 射箭地精接入（2026-12-03）

后续更新：2026-12-04 已将静态待机补为持弓呼吸循环，见 [待机补接记录](../goblin-archer-idle-20261204/README.md)。下文“第0帧静止站姿”仅记录首版状态。

用户明确要求把已有射箭地精加入编辑器和战斗。本轮仅接直线射击，不接荆棘束缚。新模板为 `goblin_archer`，编辑器单位页第二行右侧为“射箭地精”；图标取同一正式持弓图集，不新增头像素材。点击图标连续放置，选中后调属性，保存关卡和同窗口试玩沿用原流程。试算默认3血、3移动、1伤，可在编辑器调节；这些不是地精设计文档中原作参考数值的定稿。

## 攻击与评分

上下左右选一个方向，最大覆盖至8×8棋盘边缘，相邻可以攻击。只命中射线上首个单位、岩石、石地或采集器；水面等普通地形不阻挡。不会贯穿、推动、放火或施加束缚。预告锁定方向；目标离开、其他单位插入或攻击者被推动后，根据当前位置重新查首阻挡。普通转身不修改锁定方向。

`GoblinRules.attack_aim` 被AI候选评分、已锁定预告、屏幕箭头与命中共同调用，命中回调再次读取当前阻挡。无阻挡时射向边缘空格。攻击采用既有射箭动作释放事件，伤害不在拉弓前提交；目前与玩家弓一样在释放事件结算，未新增跨格飞行弹体效果。攻击后本回合移动锁继续生效。

评分沿用当前满血玩家5／残血6／一血7／采集器6／可合击致死7，以及实例ID顺序。同侧远程与近战会互相挡箭，合击支持按四条攻击通路匹配，不把同侧多个射手重复计作可实现伤害。

## 美术来源及适配

- 射箭：`art-work/3d/characters/rafa-durand-goblin/archery/goblin-archery-shoulder-refit-review.blend`；原 Action `Goblin archery - fitted shoulder pivots`，30fps、0～144帧，原释放106帧。按既有导出步长3采样，释放在导出第36帧（源108）；没有改原模型、绑定、身体动作、弓形或弓弦动画。原工程的审阅稿状态保留，接入不冒称作者已完成最终外观验收。
- 持弓：`goblin-archer-carry-review.blend` 是本轮接口适配工程。复用原地精行走、胸部受击、头部受击与倒地；把上述工程已存在的弓和弓弦求值网格转为可复用部件，跟随原左手，隐藏原剑。没有新建美术造型或修改身体 Action。待机取持弓行走图集第0帧静止站姿，不持续举弓瞄准。
- 原作者与许可：rafa durand GOBLIN，CC BY 4.0；既有Quaternius动作，CC0；Kevin Iglesias Human Archer Animations FREE的男性Load/Hold/Release、弓和箭，作者商业项目许可（非CC0，原包不得独立分发）。沿用 `docs/art/library/CREDITS.md` 及 `records/kevin-human-archer-free.md` 的来源，不另采购或生成素材。
- 导出复用 `bake_combat_sprites.py` 的80px、前后图集＋镜像、原像素转化和无烘焙黑边流程。调用配置为 `goblin-archer-20261203.json` 和 `goblin-archer-carry-20261203.json`；部件适配脚本 `prepare_goblin_archer_carry.py`，六角度检查脚本 `review_goblin_archer.py`。完整源SHA-256见 results.json、archer-carry-receipt.json 和 clips.json。

## 检查记录

六角度检查：正、背、左右侧、前后斜角；射箭0/25/70/105/110/144帧，持弓行走／两种受击／倒地分别起始、中间、结束帧。联系表保留在本目录，持弓手与弓跟随、躯干和肩胯轮廓可见，未改动原身体形变。原工程记录的颈部饰品局部近景穿插仍保留，不宣称消除全部细小穿模。

已另开独立Blender实例打开本轮实际持弓工程，材质视图播放30fps 0～39帧行走；随后打开原肩部修正版，播放30fps 0～144射箭，最后保持射箭工程播放。`native-handoff.json` 记录实际路径、Action、哈希和多次变化的播放帧，截图 native-source-0/1.png；未保存覆盖原源文件，也未操作其他Blender实例。

GPU实测验证：编辑器图标与实际鼠标连续放置、新模板序列化、四方向相邻／远距离首阻挡、岩石／石地／采集器／双方单位拦截、原目标移开、插入单位、普通转身保持方向、释放前不伤害、真实射箭动作、只伤首目标、不推动、命中再次查阻挡、攻击后移动锁及返回持弓待机。

10项测试 failures=0：goblin_archer、goblin_priority、unit_palette_editor、gm_editor、goblin_planner、goblin_phase、enemy_intent_visibility、end_turn_button、level_pipeline、combat_resolution。日志与当前代码哈希见 results.json。测试平台Mac / Godot4.7.2 Compatibility；Windows未验收，未宣称人工鼠标验收。AI辅助代码、适配与测试，未新增原创角色或原始动作。本轮未提交／推送，共享工作区其他对话提交不作本轮发布声明。

入口：`godot --path game --script ../tests/battle/goblin_archer_test.gd`。

![编辑器射箭地精](editor-palette.png)
![射线插入角色后预告](intercept-preview.png)
![射箭命中](archer-release.png)
