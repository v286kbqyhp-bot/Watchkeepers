# 第二条：回合说明与窗口点击修复

沿用已认可的水晶收支引导样式。回合牌和原回合浮框保持原色，纸面放在其左侧，原红色直箭头指向明细。

文案读取当前关卡总回合数：

> 这里显示当前回合和总回合数。
>
> 坚持到第 3 回合结束，即可获得胜利。

本条已获作者验收（回复「过」）；自动首次触发和存档记忆尚未接入。

## 点击修复

原审阅入口把战斗放在 `SubViewportContainer` 中。引导设置 `SceneTree.paused` 后，容器也停止转发输入，导致点击到不了子视口。原自动检查直接 `SubViewport.push_input`，绕过了这条出错路径。

审阅现在与正式游戏一样，直接使用主 Window；引导自身持续处理输入，战斗仍暂停。新增测试从 Window 输入入口送入有按住时长的鼠标事件，旧入口复现 `Guide window input failures=1`，修改后为 `0`。

「点击继续」只是提示，点击屏幕任意位置均继续。队列中的一次完整点击只推进一条；读完最后一条解除暂停，该次点击不传到底层按钮。

## 已检查

- `Guide window input failures=0`：纸外空白进入下一条，纸面正文结束引导；高亮区域、屏幕角落、结束回合按钮所在位置都可继续且不穿透。读完后再点结束回合，实际敌方行动并进入下一轮或战果结算。
- 同一条引导暂停期间连续调整真实窗口至 800×600、640×360、1440×810、1280×720：纸面完整，框选跟随原收支条和明细，纸面与 HUD 使用相同缩放倍率。
- `Battle guide sequence failures=0`：1280×720、800×600、640×360、2725×1533 的两条队列、按住／松开、重复松开不连跳、恢复战斗、回合文案和布局。
- `Harvest guide failures=0`：共用层重构后的第一条像素与交互回归。

以上为 GPU 画面与窗口事件路径自动检查；自动化工具按 Godot bundle ID 定位到了另一个编辑器进程，因此没有把该工具的原生鼠标操作记为通过。

- [回合标准画面](round-1280.png)
- [回合紧凑画面](round-640.png)
- [暂停期间缩小窗口](window-resize-640.png)
- [暂停期间放大窗口](window-resize-1440.png)
- [结束引导后继续游戏](window-game-resumed.png)

## 复现

```sh
godot --fixed-fps 60 --path game --script ../tests/battle/guide_window_input_test.gd
godot --fixed-fps 60 --path game --script ../tests/battle/battle_guide_sequence_test.gd
godot --path game --script ../tests/battle/battle_guide_sequence_test.gd -- --review --sequence
```

最后一条命令展示「水晶收支 → 回合 → 继续游戏」。省略 `--sequence` 可只审阅回合说明。独立实例不读写战役存档。
