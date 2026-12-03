# 德鲁伊轻量预览

独立工程 `druid-reduced-preview.blend`，原已通过工程完整保留。当前内部检查完成，等待作者查看轻量版，不代表新的视觉验收通过。

- 人物面数：2,005,134 → 200,513，减少约 90%；顶点 1,094,871 → 165,058。
- 工程大小：247,847,335 → 86,582,502 字节。
- 8 个 Shape Keys、呼吸与头发动作、原骨骼动作、三套悬浮武器及 UV 保留。减面在静态网格一次完成，不逐帧重新计算。
- 数值回读覆盖 181 帧：骨骼姿态与 Shape Key 数值和原稿一致，循环接缝为 0；包围盒最大差约 0.414 毫米。
- 目视检查：六角度、完整连续帧、脸与手及头发近景前后对照；未见明显新增结构失真。原稿抬臂附近披风局部拉伸仍保留，不宣称布料模拟。减面有损，不宣称任意放大细节完全一致。
- Blender 已实际打开轻量网格，分别播放法杖、剑、弓，最后返回法杖循环。贴图 Solid 视口关闭实时阴影和 cavity；此帧率不代表最终材质渲染速度。

实测帧率（每场景跳过前三条启动观察）：
- 01 Druid - Floating staff: 中位 30.00 FPS，观察范围 29.31–30.26 FPS。
- 02 Druid - Floating sword: 中位 29.99 FPS，观察范围 28.99–30.26 FPS。
- 03 Druid - Floating bow: 中位 29.99 FPS，观察范围 29.30–30.03 FPS。

检查数据：`reduced-preview-build.json`、`reduced-preview-readback.json`、`reduced-preview-native-playback.json`、`reduced-preview-visual-review.json`。图像在 `art-work/2d/characters/sylveraeth/reduced-preview/staff/`。

复现：运行 `build_reduced_preview.py`、`check_reduced_preview.py`；Blender 图形界面加载新工程并运行 `play_reduced_preview.py`。未提交、未替换游戏正式资产。
