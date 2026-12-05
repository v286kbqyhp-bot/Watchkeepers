> 2026-12-04 更新。按下攻击即收起黄色虚影、箭头与碰撞预演图标。实际碰到阻挡时，💥 在接触边短暂显示。下文保留 12 月 3 日的试验记录。[当前实机时序](../staff-hover-recoil-20261204/README.md)

# 法杖特效、推动预告与位移

作者报告换角色后法杖特效丢失、推动时转身但位移不清楚、边界误报撞击、确认后预告消失；确认法杖以目标格为中心向四周推动，被推动者不应转向。

已修复的原因与行为：

- 新动作控制器此前只为地面精灵接旧施法特效。白袍女、德鲁伊及空中精灵仅在图集释放帧直接结算，缺少弹体和落点显示。现在三名玩家陆空都复用原 `staff_fx_overlay.gd` 的蓄力曲线，以及 `elf_staff_unit.gd` 的奥术弹、四向落点爆发；保留各自动作和释放帧，弹体到达才提交伤害和推动。
- 特效必须附着真实宝石，不能照搬另一人的像素坐标。`derive_staff_fx_anchors.py` 只读取原图集，提取紫晶像素的逐帧中心，输出 `staff_fx_anchors.json`，含10张原图哈希。已核对每张原图哈希、每个动作帧数；翻转和涉水的显示变换也作用于发射点。更新法杖图集后需用带 Pillow 的 Python 重跑该脚本，缺少紫晶像素会报错，不静默兜底。未修改图集、Blender 模型、骨骼或动作。
- 之前 `cancel_attack()` 会在确认攻击时立刻清空预告。现在 `BattleCombat.pending.prediction` 保留该次攻击快照，箭头、落点虚影和真实碰撞预告持续至本次攻击及受击完成。Overlay 不共享、清空调用方数组。未瞄准、无有效落点且没有执行中的攻击时不显示；开局没有幽灵碰撞。
- 之前所有受击者都强制转向命中来源。推动目标现在保留朝向，已有受击动作在原方向播放，逻辑位移与身体滑动按同一预测落点执行；有阻碍时保留原格。边界只阻挡：没有💥、碰撞记录或额外伤害；单位／石头／采集器阻挡仍使用既有碰撞规则。
- 法杖规则未改为单向：中心格受到伤害且不受推动，四邻单位各向外一格。被动推动不受“攻击后不能主动移动”的行动锁影响。

## 验证

Mac / Godot 4.7.2 Compatibility，基于 `6f605c99` 共享工作区；本对话未提交或推送。AI 辅助代码及锚点提取，无新美术素材。GPU 测试顺序执行；未 Windows 或人工鼠标验收。

八项 failures=0：staff_effects_push、combat_resolution、goblin_phase、staff_push_regression、push_preview、eirvanna_integration、combat_characters、character_action_coverage。命令为 `godot --path game --script ../tests/battle/<名称>_test.gd`；combat_resolution、goblin_phase、staff_push_regression 可 headless，其余需GPU。逐项日志和结果保存在本目录。

新测试覆盖三角色×陆空×四个施法方向，共24种真实攻击；验证初始无碰撞、四邻预告与实际落格一致、法术飞行期间不提前扣血、中心伤害且不移动、连续身体位移中点和终点、朝向保持、边界不误报、反复刷新不破坏已锁定预告、攻击完成后清理。每名角色陆空的弹体与落点截图均为本轮实际Godot渲染；已目视核对白袍女弹体、德鲁伊落点，其他完整截图保留供作者审阅。没有把数据测试称为所有角色逐帧人工验收。

## 精灵腿部单独核对

作者后续表示“好像没问题”，因此没有修改腿部、模型、绑定或原动作。只读核对了精灵剑／弓／空中动作的源文件哈希，均与当前导出登记一致；地面法杖使用 `elf-wavy-bob-review.blend` 的 `02 Staff attack`。独立后台打开该源第158帧，以及剑源 `elf-sword-lower-armor-review.blend` 第36帧，按原导出镜头渲染检查；未发现可见模型 Modifier 的 viewport/render 开关不一致。两张源图和 `elf-source-check.json` 只证明这些指定帧的检查，不代表完整动作、多角度或原工程交接验收。本轮没有覆盖或保存源 Blender 文件。

## 黄色虚影确认后隐藏验证

扩展 `staff_effects_push_test.gd`，三名施法者 × 陆空 × 四方向共24组合使用玩家／怪物混合受推目标：确认前四个黄色虚影可见；`combat.start()` 同步隐藏；关闭瞄准、鼠标移开、蓄力、弹体及命中刷新不重新显示。原推动位置、朝向与伤害检查继续执行。Mac / Godot 4.7.2 Compatibility，failures=0；push_preview_test.gd 回归确认方向及碰撞预告。

[确认前](ghosts-before-confirm.png)／[确认后](ghosts-after-confirm.png)。两图来自当前实际 GPU 渲染；本次未修改素材或原始动作，未验证 Windows。


## 黄色方向箭头显示时机后续修订

`PushPreviewOverlay.update_preview(prediction, preview_destinations)` 将黄色箭头与黄色虚影共同限制在确认前预演；取消、无效格不显示。确认后保留内部数据用于既有碰撞标记，绘制阶段不再画黄色箭头；命中刷新也不会恢复。扩展 staff_effects_push_test.gd 在同一实际GPU帧隐藏／显示箭头节点作像素对照，确认前有箭头差异、确认后差异为零，并在24种攻击组合逐步检查不恢复。
