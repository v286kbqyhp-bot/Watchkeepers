# 精灵完整射箭审阅稿 · 2026-11-30

作者要求先完成精灵的拉弓射箭动作。本轮入口为 `elf-archery-complete-review.blend`，场景 `Elf - Complete archery`。旧稿 `elf-kevin-archery-review.blend` 与原始下载素材保留。

## 动作范围

30 fps，审阅循环 0–144 帧，145 帧为首尾一致参考。

| 帧 | 行为 |
|---|---|
| 0–24 | 箭已搭弦，拉弓进入瞄准 |
| 25–104 | 复用原版 Hold 呼吸起伏，两轮瞄准保持 |
| 105 | 最后一个满弓姿势 |
| 106 | 松手，手向后随动，弓弦推动箭回弹 |
| 107–110 | 箭离弦向瞄准方向飞出，弦轻微衰减回弹 |
| 111 起 | 箭已离开审阅画面，隐藏；人物继续原版释放动作 |
| 128–144 | 收弓，衔接回准备姿势 |

预览每次循环会重新装箭；本片是已搭箭后的攻击动作，未制作箭袋取箭表演、目标受击或命中特效。18 m/s 只用于 Blender 展示飞出过程，不是正式游戏武器速度配表。

## 复用与必要适配

- 身体沿用 Kevin Iglesias 女性 `BowShot01 Load / Hold / Release`，弓、箭与调色板均来自同一已下载原包。
- 原精灵、银甲、红色短卷发的网格、材质和蒙皮权重保持不变，腿部与躯干沿用原稿动作。原稿持弦点过后，使用保持骨长的双臂 IK 校正握弓与持弦接触；按精灵比例减弱释放首帧的手臂回抽，再衔接原动作。
- 满弓持弦点移动至侧发之外。收弓朝向参考原弓的携带方向，避开下巴与胸口。
- 原包的弓有弓臂、弓梢和弦扣骨骼，没有可见弓弦。作者明确授权“可以，用曲线补弓弦”，本轮新增一条直径 2.5 mm 的 Blender 三点曲线，连接原弓网格上的两端与弦扣。此授权仅用于补齐弓弦。
- 拉弦时保持约 1.27276 m 弦长，通过原弓臂骨骼的弯曲满足接触；满弓约 12.5°。弦没有通过拉长来追手。
- 箭杆经过握弓手上方与弓身侧面。106 帧仍由弦推动；107 帧后独立飞行，不再跟随手或弓。
- 没有修改旧工程、角色比例、原始模型或其他会话的 Godot 文件。

## 文件与复现

- `build_archery_complete.py`：从旧稿派生、适配双臂、导入原箭、补曲线弦与关键帧。
- `verify_archery_complete.py`：重新打开保存文件，核对角色网格／权重、骨长、弦与手及弓梢的接触、首尾接缝。
- `check_archery_contacts.py`：146 帧检查弦与箭杆中心线是否穿过脸、头发、胸甲；范围和局限须结合实际画面判断。
- `render_archery_complete.py`：六个全身角度与手部近景；前斜全身、手部近景逐帧渲染。
- `package_archery_complete.py`：联系表与循环 GIF。
- `play_archery_complete.py`：native Blender 播放与截图回执。

预览位于 `art-work/2d/characters/elf-silver-armor/archery-complete/`。`draft-*` 是过程图，不作最终证据；最终角度目录的 `receipt.json` 对应保存工程 SHA-256。

`archery-complete-readback.json` 保存数值验证结果；`archery-contact-collisions.json` 保存中心线碰撞检查，`archery-arrow-mesh-contact.json` 保存关键帧及释放子帧的箭网格与头部／弓身交叠检查。数值通过不等于视觉确认，也不宣称衣物全身零穿插。

状态：作者于 2026-11-30 确认本轮射箭审阅稿通过；未提交推送或正式游戏接入。六方向关键帧、前斜全身与手部连续帧已完成内部目视检查；native Blender 已打开并确认循环播放。记录见 `archery-complete-visual-review.json` 与 `archery-complete-blender-handoff.json`，作者已确认通过。

## 来源与 AI 辅助说明

Kevin 原包及许可证据：`art-library/sources/3d/animations/kevin-human-archer-free/`。精灵、衣甲与头发署名沿用本目录 `ATTRIBUTION.md`。Codex 编写接触适配、弓臂求解、关键帧联动、验证与预览脚本，并按本轮明确授权补齐曲线弓弦；没有生成新的角色、弓、箭或贴图。
