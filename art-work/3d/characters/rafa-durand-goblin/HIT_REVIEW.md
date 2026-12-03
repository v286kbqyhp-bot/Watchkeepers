# 地精受击动作审阅 · 2026-12-01

当前工程：`goblin-hit-review.blend`。独立派生自作者已通过的 `goblin-sword-structure-fixed-review.blend`，保留旧工程。六角度、近景和连续帧内部检查已完成，作者已确认通过（“可可以下一个”），未接入 Godot、未提交或推送。

## 动作

- Scene：`Goblin - Chest and head hit review`。
- 主 Action：`Goblin Hit Review - Chest then Head`，30 fps，0–179 帧循环；180 帧用于循环端点核对。
- 胸部受击：24–30 帧进入向后受击姿势，30–40 帧复用 Quaternius 原始 0–10 帧恢复到准备姿势。
- 头部受击：99–105 帧进入受击姿势，105–118 帧复用原始 0–13 帧后仰与恢复。
- 另存独立可编辑 Action：`Goblin Hit_Chest - fitted`、`Goblin Hit_Head - fitted`。独立 Action 均第 0–6 帧进入受击姿势，分别在第 16、19 帧完成恢复。

使用已确认绑定和持剑准备姿势，通过原动作相对末帧（恢复站姿）的父骨骼局部旋转适配。保留原腿部与骨盆站位、手指握剑关系；保留完整受击动作时长，不通过缩小角色或整体减弱反应掩盖结构问题。本轮没有新增挂机表演。

## 后仰方向修正

作者指出“我记得不是向后倒吗？”后，核对发现原始 Hit_Chest/Hit_Head 第一帧已经在受击姿势，旧版误以首帧为站姿基准，抵消了后仰。旧版 SHA `ac3744da5efc595372b59eedfbe25c9536a2869347cd44dd068f5169a4955b6f` 的方向结论撤回，见 `hit-direction-rejected-review.json`。本版改用恢复后的末帧为基准，保留原恢复曲线，前置 6 帧进入受击姿势。角色朝 -Y，胸部受击头部向 +Y 后移约 0.109 米，头部受击约 0.060 米。当前为受击后恢复；原来已通过的倒地工程保持不变。

## 结构与局限

身体、腰布、剑的原始坐标、UV 与权重签名均与通过版相同。骨骼尺寸、头颅和下颌形状保留。相对准备姿势，受击过程中单边最大新增延伸约 2.62 厘米；这项数值不能代替肩胸和颈部目视检查。

背面腰布靠近腰带处有与原通过版相同的小块身体穿插，已比较本轮第 0 帧与受击帧，未将其掩盖或宣称零穿模。腰布使用原骨骼绑定，无新增布料物理或自碰撞模拟。

## 数值回读

完整 181 帧检查见 `hit-verification.json`：头颅／下颌刚性误差小于 0.000001 米；骨长误差约 0.00000116 米，缩放误差 0；下半身相对原站姿误差小于 0.000004 米，循环接缝小于 0.000001 米。脚底最低点误差小于 0.000001 米。

工程 SHA-256：`076f3ca0ce2d0200593fdee184aa0c3c97385d59702f2e4ba8322f646ac6959b`。
基线 SHA-256：`a2af68bbaeaa30ec7e1e4edb48ca930b4cfa09c12aa1fef15678f1c85390a7e6`。

检查图：`art-work/2d/characters/rafa-durand-goblin/hit-review/`，每组 receipt 绑定实际工程 SHA。Blender 打开脚本：`play_hit_review.py`，实际播放记录为 `hit-native-playback.json`。

## 来源与修改

- 模型：GOBLIN，rafa durand（@rafadurand），[原页面](https://sketchfab.com/3d-models/goblin-0dba67db8d59445a99ec4891f179cdeb)，[CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)。沿用既有绑定、原配剑、拆分腰布和贴图；本轮仅新增受击动作适配。
- 动作：Quaternius Universal Animation Library 1 Standard，`Hit_Chest` / `Hit_Head`，CC0。原包位于 `art-library/sources/3d/animations/quaternius-ual1-standard/`，保留原件与许可。
- Codex 辅助编写动作适配、检查和预览脚本；未生成新人物、武器或贴图。

## 本轮目视检查

已逐张查看六角度共 72 张关键姿势、前后斜角 18 张近景，以及前侧／左侧各 93 张连续帧（24–68、99–146）。肩胸轮廓、头颈、护臂与握剑未发现此前那种明显拉扯或离体；保留上文腰布穿插说明。范围和实际 SHA 见 `hit-visual-review.json`。

原生 Blender 已打开并播放本轮同 SHA 工程；24 次采样均为播放状态，采样中位数约 30.0 FPS。已核对窗口截图中的实际角色与动作；保留播放供作者检查，空格暂停／继续。
