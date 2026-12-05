# macOS 试玩窗口放大

在 macOS 26.7.1、Godot 4.7.2 Compatibility 下，两次最大化浮动调试窗口时，录到第一关的棋盘、底栏和胜利卡片一起在左下角保留约 0.2～0.3 秒，随后一起铺满。录制的是系统窗口。同期从游戏视口直接读取的帧中，棋盘与卡片均居中。Godot 在 macOS 上先设置嵌入图层的位置，再向运行中的游戏发送新尺寸，这与录到的先后顺序一致。[最大化过程的两帧](macos-maximize.png) · [Godot 4.7.2 的 macOS 嵌入实现](https://github.com/godotengine/godot/blob/4.7.2-stable/platform/macos/editor/embedded_process_macos.mm#L58-L64)

按作者选择，本机项目在下次运行时将游戏嵌入主编辑器的「游戏」页。已从开着的编辑器读回两个选项，嵌入为开，浮动为关。这是 Godot 保存在本机的项目偏好。

- F5 路径从营地进入第一关，完成第 3/3 回合后，胜利卡片与调试工具栏同处主窗口。[「游戏」页内的胜利画面](docked-victory.jpg)
- F6 路径打开 `res://level_editor/level_editor.tscn`，运行当前场景，再按画面中的「试运行」。验证时战斗副本可见，主窗口显示「游戏」页，浮动调试窗口数量为零。
