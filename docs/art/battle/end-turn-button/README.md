# 结束回合临时按钮（2026-12-01）

2026-12-03 后续确认覆盖下述旧时序：攻击结算后停住，复用原按钮显示“开始下一回合”；再次点击才移动并预告。当前实现和新验证见 `../enemy-turn-font-20261203/README.md`。

按作者要求，在底栏右端加入普通“结束回合”按钮，沿用当前Godot控件样式，不新增美术素材。正式战斗、编辑器和独立试玩共用；GM展开时底栏避让右侧面板，隐藏后按钮回到屏幕右下角。

按钮调用 `goblin_phase.end_turn()`：首次尚无预告时，地精移动并生成预告，保留玩家干预机会；后续先结算已锁定的攻击，再移动并生成下一轮预告，恢复活角色移动机会和攻后移动锁。基础地精仍为3格移动、四方向相邻单格攻击、无推动。按钮在移动、攻击、连续阶段推进或编辑模式中禁用；入口本身也检查，防止重复结算。空场景可以正常返回。

只串联已有基础地精行动，不新增完整回合的持续伤害、波次、采集进度或胜负规则。编辑器原分阶段按钮保留供调试。

验证：Mac / Godot4.7.2 Compatibility / 基于1c822b9f的未提交工作区。

- `godot --path game --script ../tests/battle/end_turn_button_test.gd`：真实GUI事件点击、首次预告、后续攻击命中时点、无推动、下一轮重置、连点防重、行走和编辑禁用、800×600侧栏避让、空场景，`End turn button failures=0`。
- `godot --headless --path game --script ../tests/battle/goblin_phase_test.gd`：地精原预告/推动后方向/命中/取消回归，`Goblin phase failures=0`。

截图 `battle-1280.png`、`editor-800.png`、`after-enemy-attack.png` 来自本轮运行，已目视核对按钮位置与侧栏避让。未Windows或人工鼠标验收，未提交推送。
