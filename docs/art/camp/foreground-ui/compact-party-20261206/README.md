# 紧凑战备与角色入营 · 2026-12-06

按作者新反馈把装备框继续收窄：宽 152，武器槽高 146、纹章槽高 84；整册从 1020×440 收到 900×400。攻击力、生命、移动力各占一行。悬停卡宽度基准从 270 收至 250，名称靠上，属性也竖排，保留原字体和 110×95 攻击实录。800×600 下仍同时显示当前装备与候选属性。

左页原来只引用 `forge-rune-papers-front.png`，漏掉锻造的 `forge-rune-papers-back.png`。现在按原锻造的同矩形、背纸在下前纸在上的顺序复用两层，保留原稿露出的侧边与下缘，没有新画纸张。

第一关正式结算回营只有艾琳，营地精灵／德鲁伊隐藏，单人战备隐藏整条头像栏。第二关仍保留原来第二波出土后两位援军的对白和手动部署。未入营援军以本次战斗快照传入原部署系统，第二关正式结算后才加入营地；中途返回清除临时快照，不提前入队。援军的纹章经验与遗失结算继续沿用本场记录。

作者后续明确存档留到最后调整。本轮没有清空或迁移已有存档，没有改变初始库存、余额、图纸与符文，也未把旧试玩档改成新进度。

## 当前画面

![第一关回营：单人，无头像栏](02-first-return-prep.png)
![第二关回营：精灵](04-second-return-ranger_2.png)
![第二关回营：德鲁伊](04-second-return-ranger_3.png)
![800×600 查看法杖](08-compare-800x600.png)

三人截图来自正式营地连续完成前两关后的状态；为隔离欠税，测试余额设为 100，并用采集器损毁触发实际失败结算。第二关实际经历两人援军出场、分别部署与传送。截图中的经验 1 是共享击杀入账边界样例，测试直接设置计数；不是赠送经验规则。击杀本身沿用已有专项覆盖。

## 验证范围

macOS / Godot 4.7.2 Compatibility / Apple M5。独立 GPU SubViewport 加载正式场景，跨帧输入验证界面。

```sh
CAMP_CAPTURE_DIR=/tmp/watchkeepers-prep-compact-verified godot --max-fps 60 --path game --script ../tests/battle_prep_layout_test.gd
CAMP_CAPTURE_DIR=/tmp/watchkeepers-camp-progression godot --max-fps 60 --path game --script ../tests/camp_party_progression_test.gd
SUPPORT_CAMP_ONLY=1 godot --max-fps 60 --path game --script ../tests/battle/second_wave_support_test.gd
```

`layout.log` 覆盖三种尺寸、单人隐藏标签、三人切换、原叠纸接入、竖排属性、拖错槽、换装确认和取消、经验刷新、候选视频解码、锻造跳转与返回。`progression.log` 覆盖第一关回营、第二关取消与重开、战中援军和三人入营。`blocked-support.log` 覆盖单人营地出发、洞口被堵时不触发、移开后原第二波出土再触发援军。

整套 `second_wave_support_test.gd` 的编辑器部分另有「圆形齿轮命中范围」断言失败，属于并行修改的设置按钮，本轮没有修改该控件。专项使用明确的 `SUPPORT_CAMP_ONLY=1` 运行营地支援路径，没有删除完整回归的断言。未宣称整项目、完整标题存档流程或 Windows 已通过。`source-hashes.json` 记录这批画面对应的源文件。
