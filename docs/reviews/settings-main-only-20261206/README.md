# 设置入口只在主界面 · 2026-12-06

作者纠正：二级确认弹窗不应添加设置。本轮删除覆盖存档、锻造操作、出售／赎回确认中的设置按钮，删除交易弹窗的设置转发信号及连接，并从键盘焦点循环中移除这些入口。保留各主界面和漫画的原齿轮。

Godot 4.7.2 Compatibility / macOS 实际 GPU 控件验证：

```sh
SETTINGS_CAPTURE_DIR=/tmp/watchkeepers-settings-main-only godot --max-fps 60 --path game --script ../tests/settings_icon_test.gd
```

`verification.log`：`Settings icon failures=0`。检查三类二级弹窗没有设置节点、取消仍关闭弹窗、赎回余额不足时焦点只停留在可用的取消按钮，以及各主界面设置仍可打开和返回。没有操作玩家存档或实际提交交易。

![锻造确认](04-forge-confirm.png)
![覆盖存档确认](08-overwrite.png)
![交易确认](10-trade-confirm.png)
