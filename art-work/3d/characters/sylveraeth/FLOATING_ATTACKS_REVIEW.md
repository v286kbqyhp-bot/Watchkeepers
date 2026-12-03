# 德鲁伊：统一施法与三种悬浮武器

作者要求挥剑、拉弓、法杖共用一套施法手势，武器在空中独立攻击。当前工程为 `druid-floating-attacks-review.blend`，三个场景：

- `01 Druid - Floating staff`：法杖前移、前倾，释放后回弹归位。
- `02 Druid - Floating sword`：原 Claymore 悬浮挥砍；复用已选挥剑动作的旋转，围绕身前位置缩小原手持平移轨迹。
- `03 Druid - Floating bow`：原 Kevin 弓、箭与已授权的曲线弦；独立拉弦、放箭、收回。

人物、呼吸／头发 Shape Keys、悬浮 Action 和施法骨架在三个场景中共享同一数据。只在原雕塑右臂周围增加四骨绑定；施法方向来自已选 Quaternius `Spell_Simple` 左臂动作的镜像与比例适配。没有套用此前失败的全身德鲁伊绑定。原始网格 Basis、脸型和腿部保持原样；手指沿用原有张开姿势。

30 fps，0–179 帧为 6 秒展示循环，180 为首帧重复参考。0–14 原姿势悬浮，15–31 伸手，32–94 保持，95 发出攻击，111–139 收手，140 起恢复悬浮。进入保持和退出释放分别补短过渡，避免来源片段边界突然跳动。武器各自完成攻击和归位，共用第 95 帧的释放起点。箭出画面后隐藏，下一轮回到已搭箭状态；本轮不含取箭、命中或魔法特效。

披风紧邻手臂的区域通过连续权重随抬手带起，其余披风保持原雕塑。没有新增 Cloth 模拟，也不把这份预览描述为布料物理完成。原模型的雕塑式衣褶和已有交叠继续保留。

## 复用来源

- 人物和二级运动：已通过的 `druid-breath-hair-review.blend`。SYLVERAETH // The Autumn Soulkeeper，作者 6（@Atahan3D），CC BY 4.0；署名与原作品 AI 标记沿用 `art-library/sources/3d/characters/sylveraeth/ATTRIBUTION.md`。
- 手势：已下载 Quaternius Universal Animation Library，CC0；使用 `Spell_Simple_Enter / Idle_Loop / Shoot / Exit`。
- 法杖：`../elf-silver-armor/elf-motion-review-front-staff.blend` 中已选法杖与回弹动画。
- 剑：`../elf-silver-armor/elf-sword-lower-armor-review.blend` 中既有 Fab / Quixel Claymore，沿用原素材许可记录。
- 弓箭：`../elf-silver-armor/elf-archery-complete-review.blend` 中 Kevin Iglesias Human Archer Animations FREE 道具和原弓骨骼；许可证据位于 `art-library/sources/3d/animations/kevin-human-archer-free/`，不将其误记为 CC0。
- 曲线弓弦：复用作者已明确授权补齐的那条弦。
- 发尾算法：原工程的 pixiv three-vrm 适配及 MIT 声明不变，见 `BREATH_HAIR_REVIEW.md`。

`selected-weapon-motion.json` 记录来源工程 SHA-256、对象名和原始关键帧。贴图打包在新 Blender 工程内，Windows 可随工程取得。原始下载与已通过的源工程均未覆盖。本轮 Codex 编写绑定、动作适配、检查和预览脚本，没有生成新的角色、武器或贴图。

## 回读与预览

- `build_unified_cast.py`：从通过的悬浮稿派生共用施法手势。
- `sample_selected_weapons.py`、`build_floating_attacks.py`：采样现有武器，生成三个场景。
- `check_floating_attacks.py`、`floating-attacks-readback.json`：保存后回读、原网格校验、固定区域、骨长、循环接缝和弓弦连接。
- `render_floating_attacks.py`：六角度关键帧、右臂与头部近景、181 帧完整连续序列。连续序列使用 Workbench 检查运动和结构；角度和近景使用 Eevee 检查真实材质。
- `make_attack_sheets.py`：连续帧与角度联系表。
- `play_floating_attacks.py`：新 native Blender 窗口依次播放三个场景，再回到法杖场景；不保存界面改动。

预览：`art-work/2d/characters/sylveraeth/floating-attacks-review/`。每组 `receipt.json` 记录对应文件哈希，不能用旧稿图替新稿验收。当前数值回读已经完成；视觉检查与 Blender 播放状态以 `floating-attacks-visual-review.json` 和 `druid-attacks-blender-handoff.json` 的实际结果为准。等待作者视觉确认，尚未提交推送或接入 Godot。

实际交接：已在新 native Blender 窗口依次播放三个场景，各记录 20 次播放观察，帧数持续变化，窗口截图已查看；播放脚本最后回到法杖循环。对应工程 SHA-256：`34930b4e379e950903c3e64c23736bb5d9b83391d16b97c8fdbec180cb1f450b`。内部检查完成，作者尚未确认。

作者于 2026-11-30 回复“通过了”：当前统一施法与三种悬浮武器动作审阅通过。原工程 SHA-256：`34930b4e379e950903c3e64c23736bb5d9b83391d16b97c8fdbec180cb1f450b`。当前仅优化查看方式，未改已确认动作；不代表提交、发布或其他尚未通过动作获准。

预览性能补充：完整模型约 200 万面，后台骨骼／Shape Keys 求值中位数约 14 ms；原生轻量贴图模式实际帧求值仍约 12–15 fps，不能称作稳定 30 fps。另存 `druid-smooth-playback.blend`，使用已验看逐帧画面编码的三个 30 fps H.264 动作视频，400×400，用于流畅查看节奏。源模型、动画和正式渲染质量未改变；低分辨率缓存不替代高分辨率结构检查。视频文件位于 `art-work/2d/characters/sylveraeth/floating-attacks-review/druid-{staff,sword,bow}-30fps.mp4`。
