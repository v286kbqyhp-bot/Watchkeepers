# 缩短落脚停留的走路检查稿

作者明确更正：不是整体加速，而是缩短每次落脚后的停留。本版保持 30 fps、0–39 帧、整轮约 1.33 秒，只重新分配动作时间。

- 独立工程：`elf-walk-light.blend`，Action `Elf Walk Light Loop`。
- 原版：`elf-walk-loop.blend`，Action `Elf Walk Loop`，保留对比。
- 原动作第 17–25 帧附近为落脚、转移重心区间，原用时约 0.267 秒；新映射约 0.166 秒。另一只脚的对应阶段对称调整。腾出的时间分配给连续摆腿，整体周期不变。
- 时间映射始终递增，保留全部原关键姿势；没有冻结帧或倒放。41 个原关键时点与新对应时点的骨骼矩阵最大差为 0，跨轮循环误差低于 0.00001。
- 本轮没有修改网格、骨架或蒙皮。时序检查不代表此前角色整体视觉已经通过。

统一 Blender 审阅文件：`elf-motion-review.blend`。右上角 Scene 中，`01 Walk - shorter landing` 为本版走路，`02 Staff attack` 为悬浮法杖攻击。默认打开攻击，空格暂停／继续。

`retime_walk_light.py` 从原走路文件重建新时序；默认不导图，需离线渲染时添加 `-- --render-review`。`walk-light/front/` 中已有图片来自此前被作者更正的加速尝试，不能当作当前版预览。当前审阅以 Blender 工程为准。
