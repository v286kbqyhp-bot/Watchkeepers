# 第六条：宝箱

> 此页保留最初获“过”的历史版本。作者后续确认改为无需走过去、回合结束自动拾取；当前实现、引导及验证见[最新记录](../chest-auto-20261206/README.md)。下方停格拾取及撤回还原规则已被覆盖。

前五条已获作者回复「过」。本条沿用原纸面、金色框、红色直箭头和压灰层，框选地图中实际存在的原金边宝箱。

> 宝箱
>
> 移动到宝箱所在格并停下，即可拾取。
>
> 战斗结束后，打开宝箱领取额外奖励。

奖励时机按当前已接入规则核对：`battle_unit_roster.gd` 的 `walk_finished` 连接 `attack_interaction.gd` 的 `collect_chest()`，停格后拾取；`_show_battle_result()` 等待撤离结束，再调用原开箱页，最后进入战果。这里描述的是战斗结束，不是每回合结束；本次未修改拾取或结算规则。

## 实机检查

`tests/battle/chest_guide_test.gd` 在原第一关的独立副本中加入一只原宝箱，保留原地形、敌人、阵容、光束和回合流程。箱子位于角色可一次移动到达、且不被脚边圆钮挡住的格子。原关卡文件与战役存档不变。

- 同一个暂停中的引导连续缩放至 1280×720、800×600、640×360、1440×810。按原箱图透明边界计算框选，经过战场像素投影转换到屏幕坐标；高亮、箭头和纸面跟随窗口变化。
- 实际图像检查框内保留金色、框外压灰、红箭头存在；正文、继续提示和纸面完整留在窗口内。
- 从主 Window 注入按下、持续五帧、松开的鼠标事件。点击箱子位置只继续引导，不穿透移动或拾取；纸外点击进入下一条，读完队列恢复游戏。
- 640×360 窗口实际选人并移动至箱子，拾取后原箱体消失；Z 撤回后箱体和奖励记录恢复，再次移动可拾取。
- 已拾取的宝箱不会产生无目标的空引导，队列中的回合说明仍正常显示。
- 实际点击结束回合推进原战斗；撤离后点击原大宝箱，开盖结束显示实际奖励，再点击「进入结算」。

最终结果：`Chest guide failures=0`。`test.log` 与 `source-hashes.json` 保存当前验证日志和代码、资产哈希。

- [标准窗口](chest-1280.png)
- [紧凑窗口](chest-640.png)
- [放大窗口](chest-1440.png)
- [战斗结束等待开箱](after-battle-chest.png)
- [开箱后的原奖励书页](chest-rewards.png)

## 复现

```sh
CHEST_GUIDE_CAPTURE_DIR="$PWD/docs/reviews/chest-guide-20261206" godot --fixed-fps 60 --path game --script ../tests/battle/chest_guide_test.gd
CHEST_GUIDE_CAPTURE_DIR="$PWD/docs/reviews/chest-guide-20261206" godot --path game --script ../tests/battle/chest_guide_test.gd -- --review
```

本条已获作者回复「过」。后续完整触发与存档验证见总清单；未提交或发布。
