> 当前挥剑修正版为 `goblin-sword-structure-fixed-review.blend`，作者已确认通过；旧 `goblin-sword-review.blend` 被否决。倒地动作已通过的状态保持不变。

# 地精结构检查状态

2026-11-30：已通过的倒地交接工程为 `goblin-defeat-review.blend`。已完成六方向、每方向 97 帧的结构检查；未见此前严重拉扯、关节反折或身体塌陷。保留已记录的细微穿插容差，作者已于 2026-11-30 在 Blender 实机检查后确认“通过了”。

旧 `defeat-review.blend`、direction/swing trial 等仍是历史失败草稿，不应误用。详见 `GOBLIN_REPAIR.md`、`visual-review.json` 与 `delivery-validation.json`。


## 挥剑审阅

2026-11-30：当前 `goblin-sword-structure-fixed-review.blend` 作者已确认通过（“可以然后你去做别的角色”）。旧 `goblin-sword-review.blend` 因肩胸拉扯及护臂离体被否决，旧内部视觉结论已撤回。修正版重新校准上半身骨架、胸廓及手臂权重、轴向旋转和护臂绑定；六方向关键帧、连续近景及数值校验见 `SWORD_REVIEW.md`。倒地动作的原批准与原文件保留。

## 胸部与头部受击（2026-12-01）

`goblin-hit-review.blend` 从已通过挥剑修正版独立派生，复用 Quaternius `Hit_Chest` / `Hit_Head`。首版误用已经后仰的源首帧为基准，方向结论已撤回；当前改用源末帧恢复姿势为基准，6 帧进入后仰，再按源动作恢复。身体、腰布、剑的网格、UV、权重保留；固定原站位和握剑关系，腰布后侧原有少量穿插仍保留。修正版已获作者确认（“可可以下一个”，2026-12-01），核对证据与播放状态见 `HIT_REVIEW.md`、`hit-visual-review.json`。未接入游戏或提交。

## 持剑待机（2026-12-01）

新工程 `goblin-idle-review.blend` 复用同源 Quaternius `Sword_Idle`，30 fps、0–49 帧循环。保留通过版站姿与握剑关系，胸肩、头部和手部沿原动作轻微起伏。当前为待作者确认的独立审阅稿；检查与实际 Blender 交接见 `IDLE_REVIEW.md`、`idle-visual-review.json`。

## 地精持剑走路（2026-12-01）

作者要求补上移动动作。独立工程 `goblin-walk-review.blend` 复用 Quaternius `Walk_Loop`，30 FPS、0–39 帧循环。针对摆臂硬折校正旋转基准并平滑局部肩部皮肤权重，保留原模型、头脸、腿部绑定和原剑。六方向完整循环与材质关键帧已内部检查；原生播放与最终 SHA 见 `WALK_REVIEW.md`、`walk-visual-review.json`、`walk-native-playback.json`。当前待作者确认，未覆盖已通过动作，未接入游戏或提交。

## 作者确认 · 2026-12-01

作者在走路审阅交接后回复“可以”，当前地精持剑走路循环通过。工程 `goblin-walk-review.blend`，SHA256 `3369ce200ec1c0c7ddb6d6f14a98ddfca50f054f3485d70861875c99affd07ff`。本条覆盖此前待作者确认的状态；本次未提交、推送或接入游戏。


## 2026-12-03 游戏接入更新

作者要求把已有动作接入游戏，本轮像素图集与运行接入记录见 `docs/art/battle/action-coverage-20261203/README.md`、`source-receipt.json`。使用该记录中的精确源文件与SHA；原工程/Action未覆盖。已否定旧稿仍禁用，不将本轮接入授权倒写为历史视觉批准。Mac本轮验证见记录，未Windows验收、未提交推送。
