# 编辑后在当前窗口试玩（2026-12-01）

作者反馈“试运行只能小窗口，编辑后应直接开始玩”。旧实现固定新建1280×720 Window。本轮移除该窗口创建，保留独立运行数据，改为在当前宿主区域切换正式Battle场景。

操作：编辑后点GM“试运行”，立即用未保存草稿进入战斗，GM隐藏；底部“返回编辑”恢复原草稿。结束回合及地精移动、预告、命中沿用正式实现。无需先保存，无需额外窗口，不修改宿主全屏/最大化状态。试玩跟随当前窗口尺寸。

`level_editor.gd` 保存草稿子节点的显示和process_mode，试玩期间暂停其输入/动画及SubViewport渲染。运行副本仍由 `create_playtest()` 的LevelData快照构建。返回删除试玩副本，恢复原节点、编辑模式、画笔和实例数据，不把试玩伤害/位移/地形带回草稿；再次试玩从草稿重新开始。返回按钮由编辑入口加入试玩底栏，正式Battle不反向依赖编辑器；不另造World实现。行动动画期间暂禁切换，避免中途拆除结算对象。

验证：Mac / Godot4.7.2 Compatibility / 基于1c822b9f未提交工作区。

- `godot --path game --script ../tests/battle/inline_playtest_test.gd`，`Inline playtest failures=0`。使用实际GUI点击进入/返回，覆盖未保存地形、从编辑模式进入、地精两轮真实命中、GM快捷键隔离、草稿冻结、重复进入防护、1600×900缩放、800×600底栏、返回保留原节点和草稿、重复往返重置运行副本。
- `godot --path game --script ../tests/battle/level_pipeline_test.gd`，`Level pipeline failures=0`。更新原“另开窗口”断言为同窗口正式场景，保留读写、独立数据、空关卡和无效资源回归。

本轮实际画面：editing.png、playing.png、returned.png、playing-800.png；已目视核对试玩侧栏隐藏、底部返回按钮与返回编辑状态。测试注入Godot输入，不宣称人工鼠标或Windows验收。AI辅助代码与测试，沿用现有按钮样式，未新增美术。未提交/推送。
