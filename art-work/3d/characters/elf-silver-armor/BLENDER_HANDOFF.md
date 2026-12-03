# 当前：精灵受击动作审阅稿

已打开 `elf-hit-review.blend` 并播放 30 fps、0–172 帧循环，依次为待机、胸部受击、恢复、待机、头部受击、恢复。空格暂停／继续。原生播放采样及截图见 `hit-blender-handoff.json` 与 `hit-blender-window-*.png`。本轮仍为审阅稿；裙摆拉伸检查局限、来源、独立动作与重建方法见 `HIT_REVIEW.md`。

---

# 当前：Kevin 女性射箭审阅稿

已在新开的 Blender 5.3 窗口载入 `elf-kevin-archery-review.blend`，当前 Scene 为 `01 Elf - Kevin female archery`，Action 为 `Elf Kevin Female - Load Hold Release`。已切换全身相机材质视图、关闭骨骼叠加并播放，30 fps、0–144 帧循环。实机记录观察到 0 → 44 → 78 → 112 → 0 帧，播放状态持续为 true；两次原生窗口截图已目视检查，人物、服装、头发、弓及双腿可见。

空格暂停／继续。第二个 Scene `02 Kevin - original female` 为原作者女性模型对照。当前为作者待审阅版本；弓弦形变和箭矢轨迹未联动。身体网格／权重与基线一致，骨长和缩放检查通过，关键姿势未见此前严重扭腿和拉长；不将这些检查宣称为作者视觉认可。

工程与重建说明：`KEVIN_ARCHERY.md`；实机收据：`archery-blender-handoff.json`；截图：`archery-blender-window-3.png`、`archery-blender-window-5.png`。这次另开窗口，旧文件不覆盖。未提交推送。

---

# Blender 当前交接

当前入口为 `elf-wavy-bob-review.blend`。已在 Blender 5.3.0 重新载入额头修正版并实际播放 `02 Staff attack`，观察到前面第 100 帧、背面第 171 帧及返回正面第 97 帧。额头原来的独立露白斑已消失，后脑覆盖正常，耳朵保留外露。视口留在正面播放。角色头部网格和脸型未改；仅调整发片贴合。

新发型工程保留以下走路和施法场景。动作抽样姿势与原版最大差异为 0，贴图均可加载；额头、后脑、后上方以及走路／施法关键帧检查图在 `art-work/2d/characters/elf-silver-armor/wavy-bob/`。这次确认范围是头发穿模修正，不代表角色全身或正式资产已验收。头发随 Head 骨骼，没有独立动力学。重建与检查脚本：`fit_wavy_bob.py`、`validate_hair_clearance.py`。

## 上一版法杖记录

已在 Blender 实际打开 `elf-motion-review-front-staff.blend`，播放 `02 Staff attack`。已从窗口确认新工程标题、场景名、人物和悬浮法杖可见，并观察到时间轴与姿势从第 0 帧推进至第 167 帧。

右上角 Scene 切换：

- `01 Walk - shorter landing`：30 fps、0–39 帧，保持原整体步频，只缩短落脚停留。
- `02 Staff attack`：30 fps、0–202 帧，伸手时法杖移到角色正前方 → 前倾与呼吸等待 → 释放时回弹 → 收手时法杖回原位。法杖独立悬浮。

空格暂停／继续。两段动作、骨架和权重均保留可编辑。动作仍为检查稿。本轮按作者要求不接特效，撤掉上版宝石发光动画，保留原材质固定发光强度。角色动作与走路保留上版；不代表此前腿部问题已经通过整体验收。

法杖时序：15–31 帧移动至正前方（X=0）；31–40 帧前倾至 15°；158–164 帧回弹到直立；164–172 帧轻微回落至 5°；174–190 帧回到原停靠位置。前方位置与回弹幅度已根据侧面关键姿势留出手与杖头间距。

重建脚本：`adjust_staff_front_recoil.py`。检查输出：`../../../2d/characters/elf-silver-armor/staff-front-recoil/trajectory-validation.json`，记录身体抽样姿势差异、正前方横向偏差、首尾回位差异均为 0，并含当前文件 SHA-256。正面与侧面新关键姿势为 000、040、164、190；036 是早期试调图，不作为本版证据。旧 `blender-handoff.json` 仅对应上一版工程。

旧 GIF 不作为本轮时序与绑定的验收依据。
