# 精灵 Idle 独立循环 · 2026-11-30

审阅入口：`elf-idle-review.blend`。当前为待作者确认的独立待机动作，没有替换正式游戏图集或改动已通过的濒死工程。

- Scene：`Elf - Idle review`。
- Action：`Elf Idle - Quaternius breathing loop`。
- 30 fps，播放范围 0–74，共 75 帧，周期 2.5 秒；75 帧保留为首尾重合参考，不重复播放末端停顿。
- 复用 Quaternius Universal Animation Library 1 Standard 的 `Idle_Loop`（CC0），从 `elf-hit-review.blend` 中已有的 `Elf Idle_Loop` 独立整理；没有新增原创挂机表演。
- 现成重定向的原首尾顶点差最大约 3.6 毫米。仅对最后 15 帧施加平滑接缝修正，同时匹配起始姿势与下一帧步长；原始库与原有受击文件保持不变。
- 保持精灵身体、衣甲、头发的原网格和绑定权重。衣物继续使用已有骨骼跟随，本轮没有新增布料或头发动力学。

## 重建与验证

Blender 5.3.0 运行 `build_idle_review.py` 创建独立工程，`verify_idle_saved.py` 回读保存工程。检查数据分别在 `idle-validation.json` 与 `idle-saved-readback.json`。

回读确认所有身体、衣物及头发网格坐标／权重与基线一致；首尾及连续两轮同相位的实际顶点差为 0。最大骨长误差约 0.00000096 米，骨骼缩放误差为 0。技术检查不代替视觉确认。

六方向渲染使用 `render_idle_audit.py -- elf-idle-review.blend idle-review <角度> full`，每个角度独立进程。图像、逐帧联系表、GIF 与对应文件哈希收据在 `art-work/2d/characters/elf-silver-armor/idle-review/`。使用 `package_idle_audit.py` 整理预览。

`play_idle_review.py` 在原生 Blender 中播放当前文件，记录 Action、帧率、播放范围与截图；空格暂停／继续。

## 适用边界与来源

裙摆沿用原绑定，静止网格到动作姿势的个别边伸长最大约 9.3 厘米，须结合本轮大图核对轮廓；本轮未改变裙摆结构，也不宣称衣物无拉伸或全身零穿模。灰色地面仅为接触检查参考，不是游戏布景。未做 Godot、Windows 或最终像素验收。

角色、衣服和头发的来源与署名沿用 `ATTRIBUTION.md`；Quaternius 原包及 CC0 记录保存在 `art-library/sources/3d/animations/quaternius-ual1-standard/`。Codex 编写循环接缝与检查脚本，未生成新模型、贴图或动画表演。当前不涉及其他角色或提交推送。

## 本轮检查结果

工程 SHA-256：`f100526f6f62851008f6ffe2d3557408bf6abfdded35ae3ad30495574fb81e49`。六个方向各 75 帧，共 450 帧，逐帧联系表和大图已检查，未发现明显肢体反折、躯干塌陷、头皮外露或循环突跳。原生 Blender 交接另存 `elf-idle-blender-handoff.json`；当前待作者视觉确认。
