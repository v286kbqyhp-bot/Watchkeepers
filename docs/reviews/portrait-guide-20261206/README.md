# 第三条：左下角色资料与攻击演示入口

第一、二条已获作者认可；本条沿用同一纸面、金色框、红色直箭头和压灰层，仅高亮原左下头像。

> 角色资料
>
> 点击左下角头像，可查看生命值、攻击力和移动力。
>
> 也可以在这里观看攻击演示，了解当前角色的攻击方式。

点击屏幕任意位置结束本条，再由玩家自己点击头像，展开原资料与当前装备的攻击实录。不自动展开，不单独讲经验或各类武器。现有移动属性继续使用「移动力」。本条已获作者验收（回复「过」）。

## 来源与接入

- 入口和资料完全复用 `unit_hover_tooltip.gd` 的 `portrait_button`、属性区和原半身像；引导只读取实际控件的矩形。
- `battle_guide.gd` 新增 `portrait` 条目；缩放时调用原 `_place_dossiers()`，高亮与箭头跟随实际头像。已验收的前两条文案和布局不改。
- 读完后仍由原 `_toggle_unit_dossier()` 展开，`action_info_panel.gd`、`attack_preview.gd` 选择并播放原 `eirvanna-ground-staff.ogv`。
- 沿用直接挂到 Window 的审阅入口，不增加暂停后失效的输入转发容器。独立审阅不读写战役存档，正式首次触发与已读记录仍待后续接入。

## 当前检查结果

Godot 4.7.2，macOS，Compatibility 图形运行 `portrait_guide_test.gd`，结果 `Portrait guide failures=0`。

- 同一个暂停中的引导连续调整为 1280×720、800×600、640×360、1440×810，框选跟随头像，纸面与 HUD 使用同一倍率，文字和箭头完整可见。
- 窗口入口的点击可结束引导；点在头像上也只结束讲解，不穿透展开资料。下一次点击原头像能够展开，并显示真实生命、攻击力和移动力。
- 标准、紧凑窗口均检查了原攻击录像的实际路径、播放时间推进和帧像素变化。
- 16 次完整点击逐次响应，资料可以反复展开和收起；测试曾出现一次收起点击未响应，之后补齐与现有标题窗口测试一致的 `button_mask` 和 `global_position`，并加入点击计数与重复开合检查。没有修改原头像的操作逻辑。
- 纸外点击可以进入队列中的下一条；最后一条结束后恢复游戏，实际点击结束回合可进入下一轮或战果结算。

以上是 Window 事件入口的自动检查；实际审阅窗口使用同一入口并置于前台。完整清单见[逐条验收表](../tutorial-checklist-20261206.md)。

第四条的共用布局调整后已重新回归。原生窗口缩放的测试现等待尺寸和焦点连续稳定 700 毫秒，再执行点击和录像检查；结果仍为 `Portrait guide failures=0`。新记录见[第四条回归](../undo-guide-20261206/README.md)。

- [标准窗口引导](portrait-1280.png)
- [紧凑窗口引导](portrait-640.png)
- [放大窗口引导](portrait-1440.png)
- [点击后展开原资料与录像](dossier-1280.png)
- [紧凑窗口原资料与录像](dossier-640.png)

## 复现

```sh
PORTRAIT_GUIDE_CAPTURE_DIR="$PWD/docs/reviews/portrait-guide-20261206" godot --fixed-fps 60 --path game --script ../tests/battle/portrait_guide_test.gd
PORTRAIT_GUIDE_CAPTURE_DIR="$PWD/docs/reviews/portrait-guide-20261206" godot --path game --script ../tests/battle/portrait_guide_test.gd -- --review
```

源码与复用资源哈希见 `source-hashes.json`。未提交或发布。
