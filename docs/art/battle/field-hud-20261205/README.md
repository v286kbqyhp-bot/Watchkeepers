# 战斗界面 · 第一关实机

![从营地进入第一关，选中持杖的艾琳后展开脚边指令，1280×720 实机](first-level-command-size.png)

![第一关损毁一台采集器后的三段水晶条](harvest-three-segments.png)

![640×360 同一局面，净收入段收起数字，悬停展开明细](harvest-compact-hover.png)

画面取自 Godot 4.7.2 的营地出征。作者的《IMG_3344.psd》共八层。布局使用其中的「常驻显示」「单位显示」「地块显示」「鼠标放上去会显示的内容」和「有单位没有操作」五层。「遮挡之前的ui」用于辨认旧画面的位置。

## 数值与操作

- 1280×720 下，脚边圆钮的直径和圆形点击范围均为 50 像素，结束回合按钮为 170×55 像素。640×360 下，脚边圆钮直径为 40 像素。按住圆钮边缘、松开瞄准和点选相邻队友分别由圆钮边界与同窗试玩测试覆盖。
- 水晶条从左到右按本次采集缴纳的税款、净收入、未采集量分成黄、绿、灰三段。第一关两台完好时显示黄色 10、绿色 +20。损毁一台后显示黄色 10、绿色 +5、灰色 −15。每段按实际字宽决定是否显示数字，颜色和占比保持可见；移到任一段或水晶图标上可读全部明细。采集不足以抵税时，黄段只占本次采集抵扣的份额，明细列出应缴全额和带负号的净收支。
- 点击队员或敌人，左下资料板立即读取该单位。未选择时保留空纸面。同一地块连续悬停 0.75 秒后占用这个位置，移开后恢复当前选择。鞋子旁的数字是本轮剩余移动次数。
- 剑上的「攻击顺序」使用较小的方舟像素字。悬停时展示真实结算次序，并给棋盘上的敌人编号。三名角色的攻击圆钮都使用锻造炉原剑图标。悬停说明、瞄准范围和实际攻击随角色装备变化。
- 「重置本关卡 R」按原关卡和出征时的装备重建战场。编辑器试玩使用开场草稿副本。按 Z 或点击「撤回移动 Z」会撤回当前角色可撤销的那次移动。正式战果结算后可回营。

## 美术来源

- 《旗帜的传说》的战斗画面用于对照浅色圆钮、深色线条与战场背景的关系。[Stoic 战斗截图](https://commons.wikimedia.org/wiki/File:The_Banner_Saga_combat_screenshot.jpg)
- 《圣兽之王》的出击与移动画面用于观察常驻指令的位置，《战律》的地块截图用于观察图示和说明之间的层级。[ATLUS 战场介绍](https://unicorn-overlord.com/system/stage-battle/) · [Chucklefish 地块截图](https://wargroove.com/wp-content/themes/wargroove/content/screenshots/screenshot3.jpg)
- 剑与生命图标来自本作锻造手册，水晶来自《御前会议》的原图。16×16 移动皮靴为本版绘制，侧面轮廓参考 Lorc 的 Leather Boot，鞋跟收在靴筒后缘下方，鞋尖向右。[Lorc 图标与许可](https://game-icons.net/1x1/lorc/leather-boot.html)
- 设置、推进和未行动提示的常态、悬停、按住、禁用四态保存在分层源稿。移动皮靴的鞋身与鞋底各有一层。回合大字使用项目内的方舟 12 像素字形进行整数放大和加粗。[按钮分层 PSD](../../../../art-work/2d/ui/battle-field/field-badges.psd) · [导出脚本](../../../../art-work/2d/ui/battle-field/draw_badges.py)

## 复查

在仓库根目录用图形版 Godot 运行以下脚本。前两项覆盖营地、独立战斗、编辑器试玩与重新部署，第三项检查三个窗口尺寸下的资料切换与布局。

```sh
godot --fixed-fps 60 --path game --script ../tests/battle/level_round_objective_test.gd
godot --fixed-fps 60 --path game --script ../tests/battle/battle_turn_hud_test.gd
godot --fixed-fps 60 --path game --script ../tests/battle/unit_hover_tooltip_test.gd
```
