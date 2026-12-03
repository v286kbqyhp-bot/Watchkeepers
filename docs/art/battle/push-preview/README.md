# 移动、推动及碰撞预览检查稿

2026-11-30，基于 main / `551e813` 的当前工作区，未提交。Godot 4.7.2，macOS / Apple M5 / Compatibility。所有画面由 `tests/battle/push_preview_test.gd` 加载唯一 `terrain_scene.tscn` 后注入测试状态，未建立其他战场入口。

- `movement-real-character.png`：移动到沙地的真实精灵虚影，35% 不透明，朝向取路径最后一段。
- `direction-*.png`：四方向推动；绿色地精现阶段仍复用既有占位外观，其未来位置染黄并设为 40% 不透明。
- `collision-*.png`：同一方向的落点加入岩石，落点虚影立即隐藏，接触边出现 💥。
- `collision-unit.png`：法杖把相邻单位推向施法者所在格，显示单位碰撞。
- `staff-four-directions.png`：注入四个真实精灵呈现组件，检验四向向外推动和黄色角色图集。
- `four-arrows-ground.png`：同一战场上单独显示四个方向的箭头，便于核对无横杠箭头及等轴透视。
- `yellow-ghost-alpha.png`：透明背景 GPU 输出，检验 shader 没有吞掉 CanvasItem 的透明度，最大 alpha 约 0.4。

按作者 2026-11-30 后续修订，箭头取消前端横杠，尾端在受推单位当前格，尖端指向预计落点格；箭头属于地面层，会被站立单位正常遮挡。碰撞标记在两格接触边中心，位于单位之上，当前取系统 Emoji 字体。Mac 已显示正确图形，Windows 的 Segoe UI Emoji 回退未在本轮实测。

长剑／长弓与法杖按现有武器设计预览；战锤沿用单格试样，额外范围待确认。棋盘边缘显示受阻，不推导碰撞伤害。此轮仅完成预览，不新增实际位移、碰撞伤害或地洞死亡结算。

结果：`Push preview failures=0`。AI 辅助代码实现；箭头为本轮作者明确要求的原创 UI 图形，人物复用当前资源，💥 取系统字体。视觉仍交作者审阅。
