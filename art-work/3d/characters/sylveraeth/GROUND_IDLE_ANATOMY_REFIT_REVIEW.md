# 德鲁伊地面待机：腿脚重新适配（待作者审核）

2026-12-01。作者再次提供 stance-fixed 侧面截图；上一版仍未通过。该截图不是验收同意。

当前展示文件：`druid-ground-idle-anatomy-refit-fast-review.blend`。SHA256：`739ed5da4570d195e3077d8e576d98550ad43d991cea6f20f48e6c9fc84880bd`。

此次修订：重新拟合左髋绑定位置和站姿髋部位置；双脚收回身体下方，减少悬浮姿态的屈膝；左右腿独立权重延伸至髋部过渡区，避免在大腿中段接回旧权重；脚踝使用局部 Corrective Smooth 校正，再转换成当前站姿专用的形态键。校正涉及 275 个顶点，最大源空间偏移约 0.01356 m；原 Basis、拓扑和 UV 保留。原呼吸与头发循环保留。

未烘焙文件 `druid-ground-idle-anatomy-refit-review.blend`（SHA256 `ec65677a0c0f0dc06228552a695935ff44f8581bbf2b77c0d753d0030550b280`）的六向近景、六向全身、八向腿部诊断和两视角各 90 帧连续画面已查看。七个时刻的完整网格比较显示烘焙前后最大差异约 0.00000098 m，故沿用其近景与连续画面证据；最终 fast 文件另外重新渲染六向全身，并在原生 Blender 播放和截图。两轮 181 帧检查无滑脚、循环周期一致、脸部未发生非刚性拉伸。骨骼检查与视觉审核分别记录，不能以骨骼长度不变替代实际皮肤形态验收。

地面阴影已在原生预览打开。实际预览仍有掉帧；不能宣称已流畅。旧窗口未关闭、未覆盖，不处理用户未保存改动。

证据：`art-work/2d/characters/sylveraeth/ground-idle-anatomy-refit-review/` 与 `ground-idle-anatomy-refit-fast-review/`；同目录的 bake、verification、native-playback 和 visual-review JSON。

作者尚未确认；未提交、未推送、未接入 Godot。此脚踝校正只适用于当前固定站姿；后续地面攻击或移动须另验，不自动视为通用修复。已通过的悬浮、攻击、反应及倒地文件保持原版本。


2026-12-01 作者指出仍为踮脚姿态，要求脚踝后移。本稿未通过，后续审阅见 GROUND_IDLE_HEEL_PLANTED_REVIEW.md。
