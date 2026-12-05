# 营地开局左下不可移动：旧石地缺少实体显示

2026-12-04，作者提供“营地锻造手册 · 长弓 (DEBUG)”窗口截图：第一回合白袍女位于 (1,1)，剩余移动次数为 1，却不能走到左下 (1,2)。此前检查到的是另一个 GM 窗口，不能用其中的“已攻击”状态解释本次问题。

## 原因与修复

`game/levels/default_level.tres` 的 (1,2) 使用旧 `surface="stone"`。移动、部署、射线及推动已经把它当作障碍，但 `BattleWorld._sync_rocks()` 只创建 `obstacle="rock"` 的实体，旧石地仅有平面地砖；`BoardState.terrain_kind()` 也未把旧编码接到可破坏地形。因此出现看似空地却不能走入、旧石地不能按石头受损的问题。

按主策划“石地不可通行、上方石头可破坏”和作者确认的石头 2 点耐久、无血条规则，旧石地现在复用同一 `rock_view.gd` 与现有石头素材，并接入同一耐久和伤害接口。保留旧 `surface` 编码供关卡兼容；被普通地面、水、石头或采集器笔刷替换时清除旧类型。打碎后恢复普通地面、移除石头实体并更新可达范围。未修改布局、部署移动次数或攻击锁，也未新增美术资产。

## 验证

Mac / Godot 4.7.2 Compatibility / Apple M5，基于 `1b861de4` 的共享未提交工作区；AI 辅助代码及测试修改。Windows 未验证，作者原运行进程未重启或替换。

- `godot --path game --script ../tests/battle/legacy_stone_visibility_test.gd`：`Legacy stone visibility failures=0`。真实营地按钮、部署 (1,1)、完成部署及地面点击使用按下等待 5 帧再松开；敌人正常行动，未冻结。确认仍有 1 次移动、没有攻击锁、所有旧石地有实体与 2 点耐久；通过正式地形伤害接口扣两次 1 点后，实际点击左下能移动进去。伤害阶段直接调用共享结算接口，未声称完整鼠标攻击动画已由本测试验证。
- `rock_scene_test.gd`：实体数量包含旧石地；移除／恢复和共享 Y 排序检查通过。
- `gm_editor_test.gd`：`GM editor failures=0`。
- `combat_resolution_test.gd`：`Combat resolution failures=0`。
- `terrain_structure_test.gd`：`Terrain structure failures=0`。

上述日志无 GDScript 报错。GM 日志包含系统输入法的 IMKCFRunLoopWakeUpReliable 消息，不是游戏脚本错误。

`visible-blocker.png` 展示与作者相同部署位置的可见阻挡；`after-break-move.png` 展示石头移除后白袍女进入该格，已目视核对。运行中的旧 Godot 进程不会自动重载脚本，需要重新运行游戏查看修复。
