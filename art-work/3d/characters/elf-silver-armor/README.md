# 精灵头＋银甲白裙：首个 Blender 攻击样片

> 2026-11-30 挥剑胸甲腰部返修：当前入口 `elf-sword-lower-armor-review.blend`，见 [SWORD_WAIST_REVIEW.md](SWORD_WAIST_REVIEW.md)。原脸型和身体动作保留；仅处理腰部衣甲，待作者审阅。`elf-sword-armor-fixed-review.blend` 与 `elf-sword-waist-fixed-review.blend` 为失败试验，不得采用。

> 2026-11-30 持剑攻击审阅入口：`elf-sword-attack-review.blend`，说明见 [SWORD_ATTACK_REVIEW.md](SWORD_ATTACK_REVIEW.md)。复用 Quaternius 挥剑与库内 Fab 长剑，当前待作者确认。

> 2026-11-30 完整射箭审阅入口：`elf-archery-complete-review.blend`，说明见 [ARCHERY_COMPLETE_REVIEW.md](ARCHERY_COMPLETE_REVIEW.md)。沿用 Kevin 女性射箭与原包弓箭，补齐手部接触、弓臂弯曲、作者授权的曲线弓弦、放箭与收势；作者于 2026-11-30 确认通过。下方早期阶段记录不代表最新射箭状态。

> 2026-11-30 精灵 Idle 独立审阅入口：`elf-idle-review.blend`，说明见 [IDLE_REVIEW.md](IDLE_REVIEW.md)。复用已有 Quaternius 呼吸待机，2.5 秒循环，当前待作者视觉确认。

> 2026-11-30 濒死／倒地返修入口：`elf-defeat-review.blend`，说明见 [DEFEAT_REVIEW.md](DEFEAT_REVIEW.md)。本轮沿用已有绑定，修正动作适配、脚跟接地及原裙摆回落；作者已在 Blender 看过并认可，本版精灵濒死动作验收通过。下方旧阶段状态保留用于追溯。

> 当前发型试装：`elf-wavy-bob-review.blend`，作者选定的 -DarkNik- 红色侧分波浪短发，保留走路与法杖两个场景。调整后脑及刘海与头部的间距，耳朵允许露出；头部原网格、脸型及身体动作没有修改。发型仍待视觉确认；不是长卷发。来源与未完成的来源核对见素材目录 `ATTRIBUTION.md`。

> 上一版法杖审阅入口：`elf-motion-review-front-staff.blend`。Scene `01 Walk - shorter landing` 查看走路，`02 Staff attack` 查看人物与悬浮法杖攻击。法杖随伸手移到角色正前方，前倾，释放时回弹，再回原位；本轮不接特效。已在 Blender 打开并实际观察播放，仍待作者视觉确认。交接说明见 [BLENDER_HANDOFF.md](BLENDER_HANDOFF.md)。

> 当前节奏审阅：[轻快走路](WALK_LIGHT.md)，工程 `elf-walk-light.blend`。按作者最新更正保持原步频与 1.33 秒整体周期，只压缩落脚／转移重心阶段；未改变骨架、蒙皮和原关键姿势。当前仍需在 Blender 中检查实际效果，不代表此前腿部问题自动通过。

> 作者最新反馈：走路和施法都有严重腿部变形。此前呼吸循环只通过时序检查，腿部视觉未通过，旧预览不可作为可用角色。当前撤销 V4 为后续适配基线，正在修复共用绑定；保留旧文件用于追溯，不继续在旧腿部绑定上交付新动作。

> 当前动作入口：[施法呼吸循环](BREATHING_LOOP.md)。作者要求保留原施法待机的轻微呼吸并拆成独立 loop；`spell-breathing-loop.blend` 为 2.1 秒循环，`cast-breathing-preview.blend` 为等待两轮／4.2 秒后释放的样片。取代此前冻结姿势的时序；手指和肩部蒙皮问题仍待修，不代表角色整体通过。

> 最新检查：作者再次指出人物动作不自然。`hold-cast-v2.blend` 也未通过角色动作验收。`skin-review-v3.blend` 和 `hold-cast-v4.blend` 是绑定诊断文件：修正了胸甲内层衣服的权重跟随，以及权重供体换算漏掉骨长缩放的问题；手指骨骼位置和肩部权重仍有问题，不能作为已完成角色使用。当前暂停特效整合，保留已确认的伸手停顿与独立悬浮法杖方向。

> 2026-11-29 作者否定了下方 KayKit 首稿的人体动作。`elf-silver-attack.blend` 与对应旧 GIF 已作废，仅留作问题追溯。当前进行中的版本是 `hold-cast-v2.blend`：作者选定 Quaternius 原始施法动作，要求伸手停顿、法杖独立悬浮在前方、展示蓄能后释放。不要再把旧稿当成已认可成果。

2026-11-29，作者选定此组合并要求先用 Blender。当前是待人工审阅的适配稿，尚未进入 ready 或正式 Godot 场景。

以下为已否定首稿的历史说明：`elf-silver-attack.blend` 时间轴 0–23 帧、14 fps。它包含已绑定的角色、独立悬浮法杖和可编辑的动作源骨架。旧预览视频、GIF、逐帧图与背面／侧面检查图放在 `art-work/2d/characters/elf-silver-armor/`，不作为当前交付入口。

## 复用与改动

- 头：Scol3D 的 Female Elf Head，保留 Face、Hair、Eyes、EyeHair 四个原始部件、原发色与 UV。补回 FBX 未正确解析的贴图路径，并接回原包眉睫透明贴图。
- 衣服：Kaan Tezcan 的 Free Female Fantasy Armor 2，保留六个原始网格及原贴图。实际包含银甲、短裙摆、裤子、长靴、手套与腰包，不是长斗篷。
- 组合：衣服整体尺度 2；头尺度 1.1，Z 平移 1.552。这是头颈匹配的试装参数，未重画、生成或重建外观。
- 骨骼：复用 KayKit Rig_Medium 的骨骼命名和层级，按原衣服 A-pose 调整骨骼位置。零件分别绑定，柔性袖子使用连续权重，金属、腰带及腰包避免错误跟随手臂。固定脚底 IK 用于此原地施法样片。
- 身体动作：复用 KayKit `Idle_A`、`Ranged_Magic_Shoot`，做动作重定向、混合与时序匹配。原动作仍可编辑，没有采用原包人偶作为游戏角色。
- 武器：直接复用 `art-work/3d/weapons/root-crystal-staff/staff_anim.blend` 的模型及 24 帧动作；只调整组合里的整体尺度、位置和朝向，原武器工程未改动。攻击释放阶段 14–16 帧，不包含弹体、目标受击或伤害结算。
- 原始衣服法线文件标为 DirectX；材质节点翻转绿色通道后用于 Blender。原图不改写。

## 工程层级与重建

`assembly.blend` 是原件组合；`attack-retarget.blend` 是人物动作适配；`elf-silver-attack.blend` 是人物和武器合成样片。

在仓库根目录依次使用 Blender 的 `--background --factory-startup --disable-autoexec --python` 运行本目录中的 `build_preview.py`、`rig_preview.py`、`combine_attack.py`、`render_review.py`。工程贴图引用为仓库相对路径；需要同时取得 `art-library/sources/` 中对应原件。已嵌入的法杖贴图沿用原工程。

`attack-timing.json` 记录身体原动作采样与释放帧；`validation.json` 记录保存工程的 SHA-256、各帧取景与靴底高度、已连接贴图路径和权重检查。技术检查不能代替作者的外观与动作审阅。

## 明确未完成的部分

原衣服 FBX 引用了原包缺失的 `Bag_Roughness.png`、`Cloth_Opacity.png`，当前仅使用导入材质的标量默认值做预览；没有删除对应几何，不视为已还原这两个通道。后续须核对源站显示或补齐原件。

当前没有独立的裙摆／头发动力学；没有行走、受击、濒死等完整动作集；没有在棋盘像素尺度、Godot 光照或 Windows 上验收。第一版法杖只有现有挥动与回位，发射效果和命中反馈还未接入。人物比例、肩甲活动、手部姿态和攻击力度仍待作者目视确认。

署名与许可见 `ATTRIBUTION.md`。本轮没有修改游戏入口、地形或其他会话的工作文件。
