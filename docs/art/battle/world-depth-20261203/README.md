# 世界遮挡、脚底预告与自动回合（2026-12-03）

## 遮挡修复

角色的身体原为 Z=2、附着光效最高 Z=4，绕过石头／采集器的 Z=0 排序，导致地精看起来走在石头上。另一个问题是行走开始就将单位根移到逻辑终点，实际脚底在 visual_root 偏移内，原排序却使用单位根。

现在单位根开启嵌套 Y 排序，把实际 visual_root 脚底纳入 BattleWorld.world_objects 的共同排序。身体、前后光效和水波使用同一 Z，内部前后由子节点顺序维护；水波仍位于身体后方。法杖飞行弹体保留原 Z=10。只修改显示组织，不改模型、图集、路径规则或角色原动作。

`world_depth_test.gd` 对精灵、德鲁伊、白袍女、基础地精和龙逐一比较“仅单位”“仅障碍”“二者同时”的真实 GPU 不透明像素；包含前后站位、逻辑终点已提交的绕石行走连续16次采样、推动始末和采集器。路径断言确认所有可达路径不穿过石头格。

## 脚底预告

AttackIntentOverlay 从 Z=6 调到 Z=-1：地面之上、身体和障碍之下。GPU 对比确认显示预告后身体不透明像素不变，空白地面出现预告像素。原红色弧形来源箭头完整保留，现有多敌共享目标、不同视口、取消和移动后方向测试通过。

- [实际场景与原弧形箭头](full-scene-arrows.png)
- [地精在石头后方](goblin_raider-behind-rock.png)／[前方](goblin_raider-front-rock.png)
- [脚底预告透明背景检查](intent-under-feet.png)

## 回合最新规则

本条覆盖本日早先手动“开始下一回合”的方案：玩家结束回合 → 地精执行锁定攻击 → 本轮结束 → 自动开始下一轮 → 地精移动并预告 → 玩家行动。内部 round_complete 仍保留，移动锁只在新回合刷新。按钮始终为“结束回合”（执行期间为“地精行动中…”），没有第二次点击。编辑器的预告／结算按钮仍可单步调试。

结束回合测试同时验证旧回合结束时移动锁仍在、玩家预算尚未恢复、新轮完成后解锁；玩家离开旧预告格时，地精先打空旧格，再自动走向新位置并产生新预告。整个过程只点一次结束回合，重复点击不能多推进。

[自动下一轮移动完成](automatic-next-round.png)

## 验证与限制

Mac / Apple M5 / Godot 4.7.2 Compatibility，7项测试均 failures=0：world_depth、end_turn_button、inline_playtest、goblin_phase、enemy_intent_visibility、shore_wading、staff_effects_push。日志、验证时 HEAD 和关键文件 SHA-256 见 results.json。所有视觉项使用实际 GPU，图形测试串行运行；未进行 Windows 或人工鼠标验收。共享工作树有其他对话提交，本记录用文件哈希标识实际受测版本。AI 辅助代码及测试，复用现有美术，无新增资产。

运行新增测试：`godot --path game --script ../tests/battle/world_depth_test.gd`。
