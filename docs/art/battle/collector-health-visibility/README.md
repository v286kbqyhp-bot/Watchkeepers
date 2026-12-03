# 采集器生命显示条件

2026-12-01，Mac / Godot 4.7.2 Compatibility，1c822b9 未提交工作区。

- idle-hidden.png：两台采集器默认都不显示生命，石头也没有血条。
- hover-visible.png：鼠标命中第一台采集器上半部的实际不透明像素，仅显示它的生命。
- attack-preview-visible.png：指向其所在格的模型外地面，形成有效攻击预告时显示生命。

collector_health_visibility_test.gd通过生产刷新入口注入坐标和窗口可用状态，实际GPU检查红色生命条像素变化；并覆盖移出、取消、透明角、只在范围中、编辑暂停、可见／隐藏敌方意图、三态、血量变化、地形删除。结果failures=0。不移动系统鼠标，不等同人工鼠标或Windows验收。AI辅助显示逻辑，未新建美术资源。
