# 精灵濒死／倒地审阅 · 2026-11-30

当前工作目标：在原有精灵头、银甲短裙和已修复绑定上适配倒地动作。`elf-defeat-review.blend` 为本轮审阅入口；旧 `defeat-review.blend` 仅是未处理衣物的历史草稿。本轮六方向逐帧检查已完成，作者在 Blender 看过后明确认可，当前精灵濒死动作验收通过；尚未接入正式游戏。

## 动作与文件

- 动作来源：Quaternius Universal Animation Library 1 Standard 的 `Death01`，原包 CC0；使用原动作 0–72 帧，30 fps。
- 基线：`elf-wavy-bob-review.blend`。沿用已有精灵骨架、修复后的身体权重及 DarkNik 波浪短发，不重新建模或生成外观。
- 场景：`Elf - Defeat review`；Action：`Elf Defeat - fitted and settled`。审阅范围 0–96 帧；动作结束后保持倒地，衣服完成回落。预览循环回到站立只是播放范围回卷，不代表游戏自动复活。
- `elf-defeat-body-review.blend`：按精灵现有手臂与躯干校准方式重定向，替换旧草稿不适用的旋转基准。
- `elf-defeat-grounded.blend`：倒地收尾脚跟逐渐接地；双骨 IK 保持腿长，没有用骨骼缩放凑姿势。
- `elf-defeat-cloth-simulation.blend`：原衣物上衣／裙摆连通片，共 2,405 顶点，单独模拟；裤子和袖子仍为原绑定。上部固定，裙摆保留部分跟随约束，避免无约束模拟卷到腰部。
- `elf-defeat-review.blend`：将裙摆每帧结果存为 Shape Keys，能跨机器播放，不依赖本机物理缓存。原网格 Basis、UV 和材质保留。
- 灰色平面仅用于地面接触检查，不是新增游戏场景资产。此文件不包含法杖和游戏濒死状态逻辑。

## 重建与证据

使用 Blender 5.3.0，依次运行 `build_defeat_repair.py`、`settle_defeat_contacts.py`、`bake_defeat_cloth.py`。`--trial` 仅计算前 24 帧约束试验，输出另一个试稿文件。运行 `validate_defeat.py` 回读保存工程，核对原网格、骨长、骨骼缩放、逐帧顶点及最终姿势保持。

`render_defeat_audit.py -- elf-defeat-review.blend defeat-final <角度> full` 按独立进程渲染一个角度，角度为 front、back、left、right、front45、back45。每个角度记录工程 SHA-256 与帧号。`package_defeat_audit.py` 用 Pillow 生成联系表及连续预览，结果在 `art-work/2d/characters/elf-silver-armor/defeat-final/`。

实际打开交接使用 `play_defeat_review.py`，播放状态与截图写入 `elf-defeat-blender-handoff.json` 及同名截图。后台渲染不能替代 Blender 实机交接，技术检查不代表作者通过。

## 已知边界

原包缺失的 `Bag_Roughness.png` 与 `Cloth_Opacity.png` 继续保留材质标量默认值，没有用别的贴图伪装补齐。布料模拟未启用自碰撞，需按多角度结果记录实际残留；不宣称完全无穿模。Windows、Godot 与最终像素图集尚未验收。

人物、衣服、头发的独立来源与署名见 `ATTRIBUTION.md`。本轮复用选定的模型和动画；Codex 编写重定向、接地、布料烘焙与检查脚本，没有 AI 生成模型或贴图。没有修改其他角色或游戏运行时文件。

## 本轮检查结果

工程 SHA-256：`367ee9e59004348c47a9030dc22dd16089523ce7e6f3cf2d03156ac11d58d3b8`。六方向各 97 帧（共 582 帧），联系表及关键帧已目视核对，未发现明显反折、肢体拉长或躯干塌陷。数值回读：原网格坐标差为 0，骨长最大误差约 0.0000041 米，骨骼缩放误差为 0，96 到 120 帧的全角色顶点变化为 0。

最终保留原动作的略抬头姿势，后脑没有完全放松贴地；侧面头发最低点约离地 5.2 厘米。原腰部／甲片遮挡与少量交叠保留，不承诺全身零穿模；作者已看过本版并认可当前动作效果。详细记录见 `defeat-visual-review.json`。

## 作者验收

2026-11-30，作者在 Blender 播放后回复“通关了我看过了听不错的”，确认本版精灵濒死动作通过。验收绑定上述工程哈希，记录于 `defeat-visual-review.json`。未由此扩展其他动作、其他角色或发布授权。
