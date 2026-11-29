# 宝石法杖 · 像素风动态样稿评审说明

本目录保存基于作者手动调整原件（`art-work/3d/weapons/root-crystal-staff/staff.blend`）制作的**3D 转 2D 像素风动态样稿**的真实运行截图与方案记录。所有预览资源均为独立试验样稿，未替换任何正式战场、角色或玩法资源，原件 `staff.blend` 与 `user-adjusted.blend` 未被覆盖。

## 1. 技术方案选择与对比

| 方案 | 优点 | 局限 / 风险 | 结论 |
| --- | --- | --- | --- |
| **主方案：3D 离线烘焙多通道像素序列帧 + Godot 实时 2D Shader** | 完美适配固定视角的 2D 像素战棋；`GL Compatibility` 下零 SubViewport 与 3D 透射开销（对 4GB 显存极其友好）；可在烘焙阶段彻底清除 Megascans 照片高频噪点、稳固细杆轮廓并精准保留宝石切面与枯根前后遮挡；运行时由 2D Shader 实时驱动分切面能量、扫光与枯木反光。 | 动作视角固定（通过左右镜像或按需补方向扩展）。 | **已采用并实现** |
| **备选：低分辨率 SubViewport 渲染 3D + 像素化** | 支持连续 360° 自由转向与实时 3D 灯光。 | `GL Compatibility` 下 `KHR_materials_transmission` 透射支持受限；低分辨率旋转易出现像素闪烁与细杆断像素；多单位同屏时渲染目标与显存开销高于纯 2D 序列帧。 | 暂不作为主方案，留作后续若需自由 3D 转向时的备选 |
| **Ink Studio (`ink-studio`)** | Node.js 代码雕塑 / Gaussian Splat 风格化离线转像素工具。 | 不适合作为 Godot 运行时渲染框架；将已精调好的高锐度切面宝石 GLB 转为点云/Splat 容易削弱切面棱线清晰度。 | **不引入**，直接复用仓库现有的 Blender 5.3 + Godot 4.7.2 原生管线 |

## 2. 已实现内容 vs 待作者确认的建议项

### 已实现（可在预览中直接检验）
- **可编辑 3D 动作工程**：[staff_anim.blend](../../../../art-work/3d/weapons/root-crystal-staff/staff_anim.blend) 与一键离线烘焙脚本 [bake_pixel_staff.py](../../../../art-work/3d/weapons/root-crystal-staff/bake_pixel_staff.py)（基于 `staff.blend` 构建 `StaffRig` 与 `GemRig`，完整保留作者摆放矩阵，不覆盖原件）。
- **24 帧 3D 挥杖循环（14 FPS，单帧 128×128 像素，0 裁切）**：
  - 待机（00–03）→ 抬杖预备（04–07）→ 蓄力充能（08–13，宝石微浮并自转展示切面）→ 挥出爆发（14–16，大幅前倾透视变化）→ 惯性收回（17–23）。
- **像素风风格化与多通道数据图**：
  - [staff_albedo.png](../../../../art-work/2d/weapons/root-crystal-staff/staff_albedo.png)：木质经过掩码平滑去噪、细杆防断裂保护、9 阶暖枯木/灰褐像素调色板量化与 1px 深紫褐像素描边；宝石保留 7 阶平直切面色块与枯根真实 3D Holdout 遮挡。
  - [staff_data.png](../../../../art-work/2d/weapons/root-crystal-staff/staff_data.png)：`R`=宝石可见遮罩、`G`=切面明暗阶梯、`B`=棱线/内反射热点、`A`=枯木内侧距宝石受光权重。
  - [contact_sheet.png](../../../../art-work/2d/weapons/root-crystal-staff/contact_sheet.png)：24 帧 2x 逐帧联系表。
- **Godot 4.7.2 实时 2D Shader 与分层像素特效**：
  - [staff_pixel.gdshader](../../../../game/weapons/staff_pixel_preview/staff_pixel.gdshader)：按切面阶梯分级提亮（保留暗面深紫体积感）、像素对齐斜向切面扫光、释放短促闪光、枯木内壁 4 档像素化紫光反光。
  - [staff_fx_overlay.gd](../../../../game/weapons/staff_pixel_preview/staff_fx_overlay.gd)：背光层阶梯像素辉光与平滑二次贝塞尔像素月牙斩击弧光（不遮盖宝石切面），前景层蓄力聚能星屑与留心十字星芒。
- **独立交互预览场景**：[staff_preview.tscn](../../../../game/weapons/staff_pixel_preview/staff_preview.tscn)，同屏并排展示 `1x`（含 64×64 棋盘格参考框）、`2x`、`3x 实时 Shader + 特效` 与 `3x 纯烘焙对照`。

### 建议项（待作者评审后决定，未写入正式规则）
- 当前 `128×128` 画布规格（法杖立姿高约 87px）与 24 帧动作节奏仅供视觉评审，最终游戏内缩放比例、多朝向策略及战斗命中帧需结合角色身高与棋盘比例共同确认。
- 蓄力星屑与挥杖月牙光弧颜色/形态为法杖攻击反馈提案，待与后续符文悬浮位联调。

## 3. 运行与验证方式

### 打开轻量实时交互预览
在 Godot 编辑器打开 `res://weapons/staff_pixel_preview/staff_preview.tscn` 按 `F6`，或终端直接运行：
```sh
godot --path game res://weapons/staff_pixel_preview/staff_preview.tscn
```
- `Space`：暂停 / 继续
- `← / →`（或 `, / .`）：逐帧步进
- `E`：开关 Shader 与动态特效
- `1 / 2 / 3`：切换速度（1.0x / 0.5x / 0.25x）
- `B`：切换中性暗灰 / 森林暗地 / 浅灰对照底色
- `R`：重播循环

### 自动截图验收与重新烘焙
```sh
# 真实图形窗口截取 7 张多阶段对比图（预期 failures=0）
godot --path game --script ../tests/capture_staff_preview.gd

# 如修改动作或调色板，后台重新烘焙序列帧（不覆盖 staff.blend）
blender -b art-work/3d/weapons/root-crystal-staff/staff.blend --python art-work/3d/weapons/root-crystal-staff/bake_pixel_staff.py
```

## 4. 真实运行截图索引

- [01_idle.png](01_idle.png)：待机姿态四视图对照
- [02_raise.png](02_raise.png)：抬杖后仰预备与侧转立体透视
- [03_charge_peak.png](03_charge_peak.png)：蓄力峰值（分切面提亮 + 枯木内壁紫光反光 + 聚能星屑 vs 右侧纯烘焙）
- [04_cast_flash.png](04_cast_flash.png)：挥出爆发瞬间（流畅像素月牙弧光 + 宝石切面闪光）
- [05_recover.png](05_recover.png)：惯性收回过渡
- [06_light_bg_charge.png](06_light_bg_charge.png)：浅灰底色下轮廓与宝石深紫层次验证
- [07_fx_off_cast.png](07_fx_off_cast.png)：全局关闭特效的挥出帧对照
