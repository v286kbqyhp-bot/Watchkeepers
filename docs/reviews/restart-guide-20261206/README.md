# 第五条：重置本关

前四条已获作者验收。本条沿用相同纸面、红色直箭头、金色高亮框和压灰层，直接指向现有「重置 R」按钮。

> 重置本关
>
> 点击这里或按 R，重置本关。
>
> 角色、敌人和地形会恢复到开局状态，需要重新部署角色。

预览复用第四条的真实移动准备：原第一关完成部署、敌方预告和一次合法移动后展示。任意位置点击继续；读完后可直接试用 R 或按钮。没有更改 `PixelWorldView.restart_level()` 的原有行为。

## 验证范围

- 同一暂停中的引导连续缩放至 1280×720、800×600、640×360、1440×810，高亮跟随原按钮，纸面与 HUD 同倍率，正文与箭头完整可见。
- 阅读期间 R 不执行重置，点击按钮所在位置只关闭引导，不穿透。
- 正常恢复游戏后实际按 R，战斗控件与世界重新建立，回合归零、原阵容回到待部署，行动记录清空。
- 自动检查另加入受伤和岩石受损，重置后生命值和整张地形数据恢复；审阅模式只保留真实移动，不注入这两项测试数据。
- 重新部署后实际点击「传送」，原光束与敌方预告正常完成；紧凑窗口再用重置按钮验证一次，响应计数恰好一次。
- 纸外点击可进入下一条，读完队列恢复游戏。两次重置后重新部署、传送，仍可正常结束回合。

`restart_guide_test.gd` 覆盖上述流程，最终结果为 `Restart guide failures=0`。第四条准备与检查被拆为可复用方法，其完整回归结果为 `Undo guide failures=0`。本目录 `test.log`、`undo-regression.log` 与 `source-hashes.json` 保存对应日志和源码哈希。

- [标准窗口](restart-1280.png)
- [紧凑窗口](restart-640.png)
- [放大窗口](restart-1440.png)
- [按 R 后回到部署](after-R-deployment.png)
- [紧凑窗口按钮重置后的部署](after-button-deployment-640.png)

## 复现

```sh
RESTART_GUIDE_CAPTURE_DIR="$PWD/docs/reviews/restart-guide-20261206" godot --fixed-fps 60 --path game --script ../tests/battle/restart_guide_test.gd
RESTART_GUIDE_CAPTURE_DIR="$PWD/docs/reviews/restart-guide-20261206" godot --path game --script ../tests/battle/restart_guide_test.gd -- --review
```

独立预览不读写战役存档。首次自动触发与已读记录尚未连接。本条已获作者回复「过」，未提交或发布。
