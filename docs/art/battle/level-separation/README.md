# 关卡／编辑工具／正式战斗分离检查

2026-11-30；Mac、Godot 4.7.2 stable、Compatibility；基于 main `551e813` 的未提交工作区。AI 辅助代码与文档整理，复用已确认素材，无新增美术，不代表 Windows 验收或正式玩法完成。

## 报错来源与处理

- 截图中的 battle_staff_preview.gd / elf_staff_actor.gd 已不在当前正式源码引用链；Godot 旧编辑会话和 filesystem_update4 中仍保留迁移前路径。重新导入并通过编辑器「重新加载当前项目」消除旧脚本解析状态，不重新引入废弃预览。
- 重载时发现第三方草地／云层材质保存了临时 ViewportTexture 路径（@SubViewport@...）。移除这两个无效静态绑定，原 GrassEffectManager2D / CloudOverlay2D 继续在运行时绑定视口；保留其他材质参数与 MIT 来源。
- 切换关卡触发 GrassEffectManager2D 的延迟匿名回调访问已释放对象。改成具名 deferred 调用与 WeakRef，退出树时断开 node_added；仍沿用原效果发现／镜像逻辑。
- 最后在用户的 Godot 编辑器重新加载后，输出面板目视为 0 错误、0 警告。编辑器内 F5 自动操作未取得运行画面，正式场景启动与画面验收以 CLI 加载及下面的 GPU 测试为依据，不将按键尝试记为成功。

## 当前入口与职责

- `game/levels/level_data.gd`：纯关卡定义与校验；`default_level.tres` 从原格子布局迁入，初始单位也在同一文件中。模板默认数值位于 `battle/units/unit_catalog.gd`，实例可覆盖字段。
- `game/battle/battle_scene.tscn`：F5 主场景，读取传入 level，生成独立 BoardState 和单位实例。无 GM、文件读写 UI 或编辑快捷键。
- `game/level_editor/level_editor.tscn`：F6 编辑入口，复用正式显示容器与 BattleWorld；原 GM 单位／地形双 Tab，增加打开、另存、独立试运行。试玩窗口关闭后草稿仍保留。
- `tests/`：测试入口，按职责选择 battle 或 level_editor。正式依赖不回指测试。移动／状态快捷键与 GM 控件相关测试才加载编辑入口；悬浮框、推动、动作反馈、水边等测试加载正式入口。
- 旧 terrain_scene.tscn、presentation/battle_unit_roster.gd 和 unit_stats_controller.gd 暂留薄兼容壳，避免正在打开的旧场景／脚本再次失效，不复制实现。default_board.tres 仅历史兼容，不再是正式关卡数据来源。

## 验证

- `level_pipeline_test.gd`：failures=0。定制地形与多单位／数值／武器读取，正式场景无编辑输入，输入资源不被运行污染，保存→读取→替换重载，错误打开保留草稿，试玩副本与独立 Window 打开／关闭，空关卡、非法关卡和重复占位拒绝。
- `gm_editor_test.gd`：failures=0。GUI 放置／删除与单位／地形 Tab、属性隔离、五种模板、采集器约束、编辑输入隔离、移动撤回与窗口尺寸。
- `push_preview_test.gd`：failures=0；`hover_context_test.gd`：failures=0；两者在正式 battle 入口验证，保留 GPU 截图。
- `terrain_structure_test.gd`：headless failures=0，验证改格、地形重建、燃烧恢复与场景重载隔离；这项不冒充本轮 GPU 截图。
- 正式依赖图见 `dependency-check.json`：70 个可达资源，缺失引用 0，编辑器／测试依赖 0。检查为静态 res:// 字面量遍历，动态路径由实际运行补充验证。
- `git diff --check` 通过。Godot 测试无 ERROR / SCRIPT ERROR；Mac 部分日志含输入法 IMKCFRunLoopWakeUpReliable 系统消息，非 GDScript 或资源错误。

## 画面

- battle-without-editor.png：定制测试关卡的正式战斗，无 GM。
- editor-with-level-files.png：同一关卡编辑窗口；保留原面板风格，顶行三项文件／试玩操作，长表单沿原滚动区显示。
- independent-playtest.png：独立副本的数据变化检查，故画面中角色生命被测试设为 0，不是实际伤害结算。

以上截图为当前关卡流水线 GPU 实测画面，已目视核对。新窗口结构未改角色美术、状态浮框和地形效果。正式伤害、敌方 AI、完整回合与采集收益仍未实现；关卡文件当前不新增这些规则。关卡编辑没有增加撤销／自动保存，打开另一关卡会替换当前草稿，需先另存。
