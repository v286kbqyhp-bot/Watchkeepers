# 德鲁伊：呼吸与发尾飘动审阅版

作者反馈上一版只有整体上下浮动，要求增加呼吸感与头发飘动，并从网上查找摆动算法。本版延续原始模型的悬浮姿势，不使用之前失败的全身绑定。

- 工程：`druid-breath-hair-review.blend`；旧的 `druid-hover-review.blend` 保留。
- `01 Druid - Hover idle`：30 fps，0–89 帧，3 秒循环。
- `02 Druid - Hover idle and move`：0–359 帧，待机、平移、待机、返回的审阅流程；与待机共享网格和呼吸／头发 Action，移动不会重置呼吸或头发相位。
- 胸腔轻微扩张，肩颈随吸气升高；颈部以上连同头发一起平移，保持头皮与发根关系。局部呼吸位移最高约 1.17 cm，肩颈竖直抬升 6 mm。
- 头皮、脸、耳朵附近的保护范围不参与头发摆动；外侧长发逐渐增加幅度。发尾相对原姿势的最大位移约 2.78 cm。
- 原始 Basis、材质、贴图不变；腰以下不增加形变。原有整体悬浮仍为上下 ±2.5 cm。

## 网上算法与来源

参考并改写 [pixiv three-vrm 的 VRMSpringBoneJoint.update](https://github.com/pixiv/three-vrm/blob/dev/packages/three-vrm-springbone/src/VRMSpringBoneJoint.ts)：阻尼 Verlet 预测、沿原方向的恢复项、外力、定长投影。源码与 MIT 许可保存在 `references/three-vrm-springbone/`，`SOURCE.json` 记录下载日期、URL 和内容 SHA-256。GitHub API 未取得提交号，因此记录的是下载内容哈希，不冒称固定上游提交。

适配代码在 `build_secondary_review.py`。两层虚拟弹簧分别控制长发主体与发尾的滞后，预运行 24 个周期消除启动瞬态，再把周期烘焙成 Blender Shape Keys 的关键帧。弹簧节点定长；蒙皮部分采用连续空间权重的宽范围形变，**不是逐根头发模拟，也不保证每一条网格边严格定长**。没有启用整网格布料模拟。

保留 pixiv Inc. 版权声明及 MIT 许可。此代码许可不改变德鲁伊模型原有 CC BY 4.0 署名要求；模型来源仍见 `art-library/sources/3d/characters/sylveraeth/ATTRIBUTION.md`。

## 编辑与复现

- `secondary_fields.py`：胸腔范围、头皮固定范围、发尾权重与形变场。
- `build_secondary_review.py`：保留原雕塑 Basis，生成 1 个呼吸与 6 个头发 Shape Keys；生成3秒循环。
- `verify_secondary_saved.py`：重新读取保存后的工程，验证90帧、循环接缝、固定范围、下肢和移动场景共享数据。
- `render_secondary_review.py`：6个全身角度、3个头部近景；正面斜视与侧面头部逐帧渲染。
- `package_secondary_review.py`：连续帧联系表与循环 GIF。
- `secondary-validation.json`、`secondary-saved-readback.json`：具体工程哈希与数值结果。

预览输出：`art-work/2d/characters/sylveraeth/breath-hair-review/`。

状态：保存后数值回读完成；已目视检查六个全身角度、三个头部近景，以及正面斜视／侧面头部的全部连续帧联系表，未见新增的明显结构变形、头皮外露或发根脱离。原模型已有的雕塑交叠保留。已打开 native Blender 播放并核实时间轴与呼吸值持续变化。证据见 `secondary-visual-review.json`、`druid-secondary-blender-handoff.json` 和窗口截图。2026-11-30 作者反馈“不错我们还有什么没做？”，当前悬浮循环、呼吸与头发飘动审阅通过；不代表正式游戏接入、发布或其他动作通过。
