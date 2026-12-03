> 后续规则已更新：用户取消额外“开始下一回合”点击，改为本轮攻击结束后自动开始下一轮移动与预告。下文为较早实现记录，当前流程与验证以 [本轮修复](../world-depth-20261203/README.md) 为准；字体修复仍有效。

# 回合边界与 GM 中文显示修复

作者选择：怪物攻击后停住，下一轮开始才移动并预告，两个阶段明确分开。覆盖旧版结束回合一次连续执行攻击、移动、预告的行为。

- 结束回合只消费已有预告；结束后进入 `round_complete`，清除预告，保留攻击后的移动锁，棋盘输入暂停。
- 同一底栏按钮显示“开始下一回合”；点击才清除敌方移动锁，规划移动与攻击预告，恢复玩家行动。空场景和取消攻击也经过相同边界。开局部署后首次预告保持原流程。
- GM“敌方行动预告”共用 `start_next_round()`，直接调用旧 `plan()` 无法越过已结束的回合。攻击时移动次数归零，移动范围也读取该锁；被动推动不受主动移动锁限制。
- 原 GM 使用默认字体，其自身不含中文，依赖系统补字。显式给面板 Theme 的默认字体配置已有 Ark Pixel 12px 简体中文 fallback，保留默认拉丁字体、面板布局与控件样式；不新增字体资产。源字库及 OFL 已在 `game/camp/art/fonts/`。

验证环境：Mac / Godot 4.7.2 Compatibility，基于 `34dbee4f` 工作区，未提交推送。AI 辅助代码，无新增美术素材。

六项验证通过，详见 `results.json` 和同名日志：`goblin_phase_test.gd`、`end_turn_button_test.gd`、`goblin_priority_test.gd`、`inline_playtest_test.gd`、`deployment_opening_test.gd`、`gm_font_test.gd`。均从仓库根执行 `godot --path game --script ../tests/battle/<文件名>`；phase 与 priority 可加 `--headless`，其余需要实际图形窗口。

关键用例：打碎采集器后保持原位、移动范围锁定、直接重规划不能开始下一轮、明确开始后恢复移动追赶其他目标；实际 GUI 点击两次分别执行攻击和下一轮预告，检查伤害时点与连点防重；回合之间拒绝玩家攻击。部署和同窗口试玩保持通过。GM 测试逐字检查两颗按钮和状态说明的字体覆盖。

已目视核对本轮实际渲染 `gm-font-fixed.png`（中文完整）与 `round-complete.png`（攻击结束停留、下一回合按钮）。日志中的 IMKCFRunLoopWakeUpReliable 为 macOS 输入法关闭提示，无 Godot 脚本错误。未作 Windows 或人工鼠标验收，未扩展波次、采集、胜负和持续伤害规则。
