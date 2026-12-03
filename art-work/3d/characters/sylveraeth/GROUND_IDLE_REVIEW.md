# 德鲁伊落地站立待机审阅

**2026-12-01 更正：作者近景指出左膝、小腿明显鼓包与折扭。本版未通过，撤回此前结构正常的目视结论。技术统计不能证明关节外形正确。后续独立修复工程见 GROUND_IDLE_LEGS_FIXED_REVIEW.md。**

2026-12-01：内部复查完成，已打开 Blender 实播，等待作者视觉确认；未提交或接入游戏。

工程：`druid-ground-idle-review.blend`，SHA-256：`f2313676b8987789960fd7906cecf1752ee16515c03482339712cd999fe4d3bc`。
场景 `Druid - Ground standing idle`；固定站姿 Action `Druid Ground - planted standing pose`，呼吸与头发沿用 `Druid - breathing and spring hair loop`。30 FPS，0–89 帧，三秒循环。

## 适配

从 `druid-fall-body-trial.blend` 的身体绑定中间态独立派生，源 SHA-256 `f2c7c756eb76f8205692432026a02a5a461c42a26cf9ea13d8b3c8dc0ff4b617`。源中间态不是已批准的整套动画。原已通过悬浮、攻击、受击和倒地工程未覆盖。

移除整体悬浮位移，重新定位真实脚踝关节，以腿部 IK 固定支撑位置；按左右下肢的实际连通表面分配权重，修正脚掌弯折及左右脚互相拉扯。右侧 658、左侧 737 个顶点调整权重。披风下沿用独立 corrective shape key 修正 421 个顶点，避免落地后穿地；未新增布料模拟。

原始 Basis、拓扑与 UV 保持一致，165058 顶点、200513 面。保留雕塑原有的不对称腿形、头发及披风外形。

## 验证

`ground-idle-verification.json` 回读两轮循环共 181 帧：脚部漂移 0，周期网格误差 0，最低顶点高于地面约 1.52 毫米，脸部刚性拟合误差约 0.0022 毫米，无骨骼缩放。

目视检查六角度 42 张关键帧、8 张脚部与披风下沿近景，以及六角度各 0–89 帧的 540 张连续画面（18 张联系表）。未见先前草稿的脚掌尖刺、左右脚拉扯或明显脸部结构变形。证据位于 `../../../2d/characters/sylveraeth/ground-idle-review/`；其中 `draft/` 属于旧草稿，不用于本版验收。

已核对原生 Blender 窗口截图 `ground-idle-window-19.png`、实际文件 SHA、场景与播放区间。24 次采样均处于播放状态，中位数 29.0 FPS；原始记录为 `ground-idle-native-playback.json`。

披风仍为雕塑式外形，落地下沿有局部压缩，不代表布料物理效果或零自交。地面移动、站立攻击及地面受击／倒地尚待分别适配；悬浮动作通过不能代替地面动作验收。未做 Godot、Windows 或像素导出验证。

## 来源与修改声明

模型：SYLVERAETH // The Autumn Soulkeeper，作者 [6 / Atahan3D](https://sketchfab.com/Atahan3D)，[原始页面](https://sketchfab.com/3d-models/sylveraeth-the-autumn-soulkeeper-a5c21d098a46468381c8218df3e18ca8)，CC BY 4.0；素材登记标有 AI 来源。详见 `docs/art/library/records/sylveraeth.md`。

呼吸及头发沿用已确认版本；弹簧算法来源及 MIT 许可见 `BREATH_HAIR_REVIEW.md`。本轮 Codex 编写绑定适配、接地修形和验证脚本，未新生成替代模型或纹理。
