# 战场 GM 检查稿

2026-11-30；main / `551e813` 的当前未提交工作区。Godot 4.7.2，macOS / Apple M5 / Compatibility。复用唯一 `game/battle/terrain_scene.tscn`，未复制战场。

## 使用

- F1 显示／隐藏 GM。单位页选择「放置」和模板后，点击空格放单位；「选择」点选单位，也可用场上单位列表；「删除」点击单位，或删除所选实例。
- 属性只修改所选实例。角色与地精提供生命、移动、类型、武器／攻击试览、攻击力与额外状态；投石地精另有技能冷却。采集器最大生命固定 1，无移动／武器，仍可删除。
- 下方独立武器下拉框已移入 GM。更换武器更新范围与说明，并恢复该武器试算攻击力；可再手动改攻击力。尚未制作切换武器外观或执行正式伤害／AI／回合／采集结算。
- 地形独立 Tab：普通、水、沙、草、石地（岩石）、地洞，草地可燃烧、沙地可带沙尘。「清除」恢复普通地面并清除燃烧、沙尘和岩石，保留同格单位。
- 收起面板保留当前工具，可编辑此前被面板遮住的棋盘区域；折叠标题显示工具名称。右键 / Esc 或 F1 隐藏退出编辑。输入框不触发战斗快捷键。
- 所有编辑只作用于运行副本，重启恢复默认地图；没有保存场景或 GM 编辑撤销功能。玩家原有移动撤回与重置行动保留。

## 素材与数据

精灵使用当前正式图集。三种地精继续复用原绿色方块，模板数值来自 `docs/design/地精设计文档.md` 并标为试算；不将已下载但未验收的地精新素材接入。初始地精也使用掠夺模板的移动力 3、剩余次数 1。

作者本轮明确选择采集器暂复用现有方块，未重新接入旧版采集器。`existing-collector-preview.png` 仅为从旧 `collector_working.pxo` 提取供选择的原预览，未被运行资源引用。此轮没有新增绘画、模型或 AI 图像资产。

## 验证

`godot --path game --script ../tests/battle/gm_editor_test.gd`：`GM editor failures=0`。Viewport 注入真实 GUI 鼠标事件，不移动系统光标。覆盖五模板、放置／删除按钮、独立属性、多个玩家切换、移动／撤回、武器范围与全单位阻挡、固定采集器、删除虚影缓存、全部地形、清除保留单位、空场恢复、输入隔离、折叠后编辑右侧棋盘，以及 1280×720 / 800×600 布局。原 Board Resource 与测试前一致。

相关回归：`push_preview_test.gd` 和 `hover_context_test.gd` 均零失败。`git diff --check` 通过，Impeccable layout 检查无报告；Godot 界面已截图目视核对。测试启动时 macOS 输入法组件偶有 IMKCFRunLoopWakeUpReliable 系统日志，未出现 GDScript 运行错误。未做 Windows 实测、正式发版或提交推送。

截图：`gm-units-initial.png`、`gm-collector.png`、`gm-slinger.png`、`gm-terrain-burning.png`、`gm-empty.png`、`gm-800x600.png`。外观交作者继续审阅。
