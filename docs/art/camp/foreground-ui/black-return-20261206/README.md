# 背包黑底与左上返回 · 2026-12-06

背包用不透明 `Color.BLACK` 覆盖营地。原右下角「返回营地」文字按钮移除，复用已有 `BookPopup.style_back`，在窗口左上 (16,16) 显示返回箭头。返回控件保持在黑色遮罩上方，点击调用原关闭入口；未确认的装备不会提交。

```sh
PREP_NAV_ONLY=1 CAMP_CAPTURE_DIR=/tmp/watchkeepers-prep-black-return-nav godot --fixed-fps 60 --path game --script ../tests/battle_prep_layout_test.gd
```

实际 GPU 检查 1280×720、1150×647、800×600：页面外像素纯黑，纸页仍可见，返回箭头实际渲染在黑底之上、缩放后保持左上位置，跨帧按下／松开返回营地。截图等待已有转场完成后采集。`verification.log`：`Battle prep navigation failures=0`。

另一次完整战备测试的初始武器悬停与视频三项未通过，记录在 `full-regression.log`；当时同机有另一项图形输入测试运行。本轮只以导航专项验证当前修改，不把它表述为完整战备回归通过。

![背包实际画面](01-overview.png)
