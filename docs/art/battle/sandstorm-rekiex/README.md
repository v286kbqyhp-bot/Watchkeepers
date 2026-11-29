# REKIEX 沙尘适配审阅

作者已否定上一版自制颗粒尘柱；上一版代码与触发接线已撤回。本目录是作者选定 REKIEX 沙尘暴参考后的独立审阅记录。

来源和修改：见 game/battle/terrain/sand/SANDSTORM_LICENSE.md。
唯一入口 game/battle/terrain_scene.tscn。S 触发鼠标下沙格，移动样稿落到沙地也触发。默认不自动开启全图沙尘。
preview.gif 是真实 Godot Compatibility 渲染截图的裁切，演示单格渐入、邻格连接、测试蓝色占位物离开后尘雾继续保留。蓝色占位物只由测试注入。
测试通过：非沙格/越界拒绝、触发不重置、600秒后仍存在、上层遮挡、换地形后移除渲染。未接正式禁攻规则，待视觉审阅，未提交推送。
