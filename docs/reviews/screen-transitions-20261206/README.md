# 界面淡入淡出

2026-12-06，按作者要求加入最基础的黑色淡出／淡入，复用现有界面、漫画、美术与导航。

旧画面淡出 0.20 秒，完整黑屏交接，再用 0.25 秒淡入新界面。系统开启减少动画时缩短为 0.08／0.12 秒。转场保留旧界面最后一帧，切换逻辑及存档仍同步执行；挂在 Viewport 的 CanvasLayer 1100，整场景更换也不会删掉遮罩。期间屏蔽重复鼠标与键盘输入，结束恢复原输入状态。按实际绘制帧推进并限制单帧进度，避免首次编译或卡顿跳过淡入。

标题进入漫画使用共用淡入淡出，取景仍来自原 `opening_poster.gd::_pose(DURATION)`。漫画分格、书页、设置和确认弹窗的原有操作保留。

![三组实际连续帧](transition-frames.jpg)

- [主菜单 → 漫画](01-title-comic.gif)
- [营地 → 商店](06-camp-shop.gif)
- [营地 → 锻造](08-camp-forge.gif)

## 验证

Mac / Godot 4.7.2 / Compatibility / Apple M5。没有 Windows 验证。

`godot --fixed-fps 60 --path game --script ../tests/screen_fade_test.gd`

17 条路径：标题与漫画往返、继续到营地、战备往返、商店往返、锻造往返、出征与中途回营、设置确认返回标题、新游戏漫画及完成后进第一关、编辑器与同窗试玩往返、独立商店更换整个场景回标题。逐帧读取 GPU 图像，检查淡出与淡入存在多个真实亮度级、全黑覆盖四角、转场中的 Esc／Enter 不穿透、结束恢复输入。覆盖 1280×720、转场中调整至 800×600，以及 960×540 根窗口。核对导航不改装备、余额、进度、库存，中途回营不发战果，试玩不回写编辑草稿。

结果见 [results.json](results.json)，加载源码版本见 [source-sha256.json](source-sha256.json)。截图与 GIF 为实机帧；GIF 首尾增加停留以便查看。

其他回归：`title_screen_test.gd` 的主菜单、漫画、存档及设置流程 155 项通过；`settings_icon_test.gd` 设置入口检查通过；`inline_playtest_test.gd` 同窗试玩回归通过；`forge_scene_test.gd`、`shop_scene_test.gd` 的 headless 流程断言通过（锻造退出仍报告 ObjectDB／资源未释放警告，不作为视觉验收）。同窗试玩的等待辅助函数已适配转场；治疗说明检查按当前折叠规则先实际点击头像展开。

本轮未改经济与战斗规则，未清空用户存档，未提交或发布。
