# 第四条：撤回行动

前面三条已获作者验收。本条沿用原纸面、金框与红色直箭头，高亮底部现有「撤回行动 Z」按钮。

> 撤回行动
>
> 点击这里或按 Z，撤回本回合最近一次移动、攻击或治疗。
>
> 可以连续撤回；结束回合后，本回合的行动将无法撤回。

审阅使用原第一关，先真实选人、点格移动并等行走结束，再显示本条。读完后可直接点击原按钮或按 Z，角色回到原位且恢复移动机会。点击屏幕任意位置继续；点在按钮所在位置也只结束引导，不穿透撤回。

## 实现与缩放修复

- `battle_guide.gd` 新增 `undo` 条目，直接绑定现有按钮矩形，没有新增操作按钮或改变撤回规则。
- `player_action_history.gd` 的整队共用记录包含移动、攻击和治疗；进入敌方行动时由原 `_on_enemy_phase_changed()` 清空。
- 实际缩小暂停中的窗口时发现，原角色血条和脚边操作圆钮未重排。引导现调用原资料、底栏和圆钮布局；血条原坐标公式抽为共用 `_place_status_row()`。暂停期间仅重排位置，不推进动画、状态或悬停。
- 独立预览不读取或写入战役存档；正式首次触发和已读记忆尚未接入。本条已获作者验收（回复「过」）。

## 验证

`Undo guide failures=0`，覆盖：

- 同一次暂停引导连续调整到 1280×720、800×600、640×360、1440×810，纸面、箭头、框选和原按钮正确跟随；血条与原操作圆钮继续跟随角色。
- 阅读期间 Z 不执行底层撤回；继续点击不穿透。读完后 Z、标准窗口按钮和紧凑窗口按钮均能实际还原移动，按钮点击逐次计数。
- 纸外点击进入下一条，读完队列恢复游戏。之后实际结束回合，并验证上一回合记录不可撤回。

原 `player_action_undo_test.gd` 结果 `Player action undo failures=0`：覆盖跨角色的移动、攻击、治疗、复活移除单位、恢复地形和回合边界。

共用布局调整后，第一条 `Harvest guide failures=0`、第二条 `Battle guide sequence failures=0`、第三条 `Portrait guide failures=0`，撤回规则再次运行亦为 `0`。第三条回归曾记录窗口失焦，原资料卡因此隐藏演示；检查脚本现沿用标题窗口测试的方式，等待尺寸与焦点连续稳定 700 毫秒后再操作。最终回归包括原录像帧变化及 16 次头像开合。

- [标准窗口](undo-1280.png)
- [紧凑窗口](undo-640.png)
- [放大窗口](undo-1440.png)
- [实际撤回后](after-undo-1280.png)

## 复现

```sh
UNDO_GUIDE_CAPTURE_DIR="$PWD/docs/reviews/undo-guide-20261206" godot --fixed-fps 60 --path game --script ../tests/battle/undo_guide_test.gd
godot --fixed-fps 60 --path game --script ../tests/battle/player_action_undo_test.gd
UNDO_GUIDE_CAPTURE_DIR="$PWD/docs/reviews/undo-guide-20261206" godot --path game --script ../tests/battle/undo_guide_test.gd -- --review
```

源码与素材记录见 `source-hashes.json`。未提交或发布。
