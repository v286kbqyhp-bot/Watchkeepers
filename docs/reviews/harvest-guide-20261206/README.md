# 水晶收支引导 · 第一条审阅稿

作者要求先做一条、在真实游戏窗口验收，再制作下一条。水晶收支样式已获作者认可；随后作者发现原审阅窗口无法点击。此问题已复现并修复，详情见[窗口输入检查与第二条](../round-guide-20261206/README.md)。尚未连接自动首次触发或存档记忆。

- 原收支条与原明细浮框保留原色，并用已有金色描边框选；其余画面沿用援军对白的压灰算法。
- 说明纸面使用 `forge-rune-papers-front.png` 与 `ForgeBookSkin.workbook_style`，字体沿用共用书页字体及补字。
- 红色直箭头来自 `attack_interaction.gd::_draw_curve_ribbon`：原算法抽为 `attack_ribbon.gd`，原战场与引导共用轮廓、颜色、厚度和高光。
- 阅读期间暂停战场。左键在屏幕任意位置按下并松开后继续；「点击继续」只是提示文字。Enter／空格亦可继续。该次操作不穿透至棋盘和按钮，R、Z、Esc 不执行底层操作；完成或异常移除后恢复暂停状态与原焦点。

当前文案：

> 水晶收支
>
> 黄色是本关税收，绿色是净收入，灰色是未采集的水晶。
>
> 保护采集器，能带回更多水晶。
> 悬停这里可以查看收支明细。
>
> 点击继续

## 实机核对

Godot 4.7.2，macOS，Compatibility 渲染。`harvest_guide_test.gd` 检查 1280×720、800×600、640×360、2725×1533：目标区真实像素保持、其他区域压灰、纸面完整及不遮挡目标、红箭头、按下／松开、快捷键拦截、无点击穿透、退出后设置入口恢复。共用引导层重构后重新运行，结果 `Harvest guide failures=0`。这项测试直接向子视口注入输入，不能独立证明审阅窗口的鼠标转发；新增 `guide_window_input_test.gd` 从真实 Window 输入入口验证，修复前失败、修复后通过。

箭头回归的 1280×720、800×600 像素检查结果 `Enemy intent visibility failures=0`。原测试未解除项目逻辑画布拉伸，800 窗口采样坐标不匹配；现在显式使用实际窗口坐标。该旧脚本退出仍报告资源未释放，未在本轮扩展处理。

- [标准窗口](guide-1280.png)
- [紧凑窗口](guide-640.png)
- [高分辨率窗口](guide-2725.png)
- [前台审阅画面](review-1280.png)

## 复现

```sh
HARVEST_GUIDE_CAPTURE_DIR="$PWD/docs/reviews/harvest-guide-20261206" godot --fixed-fps 60 --path game --script ../tests/battle/harvest_guide_test.gd
ENEMY_INTENT_CAPTURE_DIR="$PWD/docs/reviews/harvest-guide-20261206/arrow-regression" godot --fixed-fps 60 --path game --script ../tests/battle/enemy_intent_visibility_test.gd
HARVEST_GUIDE_CAPTURE_DIR="$PWD/docs/reviews/harvest-guide-20261206" godot --path game --script ../tests/battle/harvest_guide_test.gd -- --review
```

审阅使用当前第一关数据的独立战斗实例，完成正常登场和首轮预告后停在引导画面，不读取或写入玩家战役存档。当前工作树基于 `b5789d00eaa338e44979af5b0a9fd33cf0275f18`，核对时源码与资源哈希见 `source-hashes.json`。视觉已获作者认可，点击修复后的连续审阅亦已通过；未提交发布。
