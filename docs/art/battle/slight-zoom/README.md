# 战场轻微缩小

2026-11-30，作者要求稍微缩小：battle_zoom=0.9，在像素视口内部缩小世界投影 10%；屏幕 UI 字号保持，外层仍整数倍率、最近邻。未调整地图、模型、地形、后处理参数，也未更改用户其他进行中的修改。

Mac / Godot 4.7.2 Compatibility / main 551e813 未提交工作区：boundary_viewport_test 八种尺寸及恢复尺寸 failures=0、所有边界顶点 clipped_vertices=0；attack_power_hint_test GPU failures=0；gm_editor_test 检查缩放后的棋盘点击与放置。测试结果不代表任意位置的全部头顶 UI 自动避让已经实现。Windows 未复验。
