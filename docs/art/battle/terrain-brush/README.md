# 地形笔刷与可破坏地形实机检查

2026-12-01，Mac / Godot 4.7.2 Compatibility，基于已拉取的远端main 1c822b9及本机未提交修改。

## 实际操作

地形页按钮选择普通地面／水／沙／草／洞；鼠标旁显示同一缩略图，目标格菱形高亮，单击立即替换并保留笔刷。去掉先选格、下拉修改再应用的流程。选择地块不再反向重置笔刷，因此不会把准备绘制的地形换回该格旧值。成功消息说明坐标及地形，非法点击不修改数据。

石头和水晶采集器是可破坏地形，保存在cells；石头2点且不显示头顶血条，采集器1点。使用地形页选择／编辑工具查看和修改当前生命，三态外观也在地形页。石头、采集器与所有地表互斥；采集器替换水后该格不再是水，水笔刷也会直接移除采集器和其血条。旧叠层关卡加载时规范化，不修改原资源。单位页只列角色／地精。清空按钮清掉角色、两种可破坏地形、地表与状态；关卡文件不自动改写。

## 演示

editor-demo.gif由本轮Godot实际GPU截图合成：选水→高亮→点格替换→连续绘制第二格→切草→放置石头（无血条）→移除石头→画水→用采集器替换水→编辑损坏态→一键清空。使用Viewport鼠标事件进入正式GUI与编辑处理链；不移动作者的系统鼠标。不是手绘概念图，不代表人工鼠标或Windows验收。step-00.png至step-11.png是原始1280×720帧。

交互审阅入口：godot --path game --script ../tests/battle/editor_brush_review.gd。它实例化正式level_editor，只切到地形页，不复制world，不修改默认关卡文件。

## 验证

- terrain_replacement_test.gd：failures=0。64种有向替换、原地形状态清除、仅生命／外观编辑不替换类型、无效修改原子拒绝，以及旧叠层数据迁移与保存重载。

- terrain_brush_test.gd：failures=0。持续笔刷、实际GUI事件、目标高亮、鼠标缩略图、地形GPU变化、界面／地图外输入隔离、草地→石头、水→采集器→水的整格替换、石头两点无血条、生命即时编辑、三态保存、清空及空关卡试玩。
- gm_editor_test.gd：failures=0。角色放置、删除、属性、输入隔离、寻路、射线与推动预览回归，采集器已改查地形占位。
- level_pipeline_test.gd：failures=0。旧采集器单位迁移为地形、读写隔离、重载、无效数据、空场景。
- crystal_collector_test.gd：failures=0。Windows原素材三态、晶光呼吸、损坏裂口气流、显示／移除，实际像素检查发光60、非晶体变化0/465、泄气63。

## 来源和范围

采集器来自远端1c822b9，原图集、遮罩、Shader、Blender工程及来源许可均保留；本轮未修改美术或Blender。采集器来源许可见 game/battle/art/units/crystal_collector/SOURCE_LICENSE.md，保留其中“用户选定审阅素材、底层设计权利未商业清算”的状态，不擅自升级为已清权成品。石头沿用现有Stylized Station素材。地形按钮由render_editor_brush_icons.gd复用BattleWorld真实渲染，不新增绘制素材。AI辅助交互、分类适配和测试代码。正式伤害、自动碎石和采集收益结算仍未接入。

2026-12-01 互斥替换修订复验：terrain_replacement、terrain_brush、gm_editor、level_pipeline、collector_health_visibility 五项均 failures=0 / exit=0；已目视对照本轮 step-08 水格与 step-09 采集器替换结果，并用本轮12帧重建 editor-demo.gif。基于 main 1c822b9 未提交工作区，Mac / Godot 4.7.2 Compatibility；GUI事件为测试注入，Windows未复验。此前晶光／气流素材检查未在本轮重跑，本轮未改对应资源。
