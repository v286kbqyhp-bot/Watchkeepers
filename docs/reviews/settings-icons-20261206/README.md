> 后续作者否定二级弹窗里的设置入口。本目录保留当时记录，当前已移除覆盖存档、锻造及交易确认里的齿轮，见 [主界面入口修正](../settings-main-only-20261206/README.md)。

# 统一设置齿轮 · 2026-12-06

作者明确要求营地、锻造、商店、战斗与漫画等页面使用图标设置。文字入口来自 `BookPopup.settings_entry()` 创建的普通纸面 Button；现在工厂统一创建原 `FieldBadge.SETTINGS`，恢复既有圆形命中范围、`field-badges.png` 齿轮与 `round_icon.gdshader` 的居中处理，没有另画图标。保留悬停说明和无障碍名称「设置」。常规入口 44×44，战斗紧凑布局 40×40。

实际覆盖营地、战备、锻造、锻造确认、商店、交易确认、战斗、800×600 战斗、关卡编辑器、覆盖存档确认以及漫画播放，共 11 个状态。漫画打开设置暂停原漫画，返回后恢复，不跳过剧情。没有写入玩家存档，设置验收使用独立临时偏好路径。

```sh
SETTINGS_CAPTURE_DIR=/tmp/watchkeepers-settings-icons godot --max-fps 60 --path game --script ../tests/settings_icon_test.gd
```

macOS / Godot 4.7.2 Compatibility / Apple M5，独立 GPU Viewport 实际控件输入。`verification.log` 为 `Settings icon failures=0`。逐项检查共用组件、原材质、图标无文字、圆形命中与透明角落、实际点击打开和返回关闭。未以本专项结果声明整项目回归或 Windows 验收通过。

![漫画右上角齿轮](09-comic.png)
![锻造右上角齿轮](03-forge.png)
![战斗左上角齿轮](06-battle.png)

其余页面 PNG 与源文件哈希同目录保存。本轮只恢复设置图标，其他并行界面修改保持原状。
