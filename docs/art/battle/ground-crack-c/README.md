# 路线 C 裂纹试样

作者授权采用放射主裂方案；Codex 编写 Shader 与烟尘绘制代码，无外部贴图。外观待审阅。五条固定随机种子的折线主干与三条短分支，短裂、停顿、展开扬尘、余尘散去、裂纹淡出；3.8 秒一轮。

参考方向：https://godotshaders.com/shader/ground-crack-shader-spreading-decal/ 的扩散控制，以及会话确认的路线 C。本实现使用分段放射线，不复制该参考的 Voronoi 源码。


路线 C 地裂试样：`game/battle/terrain/cracks/ground_crack_effect.gd` 是独立临时显示组件，含裂纹 Shader 和烟尘层。`BattleWorld.play_ground_crack(cell)` 触发；仅普通地面可试播，3.8 秒后消失，不修改 BoardState，不创建地精、不决定出怪规则。唯一战场入口里鼠标指向普通地面按 C 播放，再按 C 重播，无额外 world/preview。
