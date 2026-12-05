# 射箭地精持弓待机补接（2026-12-04）

此前 idle 使用持弓行走图集的第 0 帧，确实没有动态待机。现在复用 `goblin-idle-review.blend` 中的 `Goblin Sword Idle - breathing loop`，30fps、0～49 帧；以已有射箭工程的弓和弓弦替换原剑，跟随原左手。未修改原身体 Action、骨骼权重、衣物或模型造型。源文件与 SHA-256 见 `art-work/3d/characters/rafa-durand-goblin/archery/archer-idle-receipt.json`。

独立适配工程为同目录 `goblin-archer-idle-review.blend`，场景 `Archer carry - idle`；不会重写已有行走／受击／倒地图集工程。`prepare_goblin_archer_carry.py --idle` 重建适配，`goblin-archer-idle-20261204.json` 配置既有导出脚本。正式前后图集各 18 帧、10.8fps，保留既有 80px 画幅、镜像朝向和脚底锚点。只替换 clips.json 的 goblin_archer/idle，原射箭攻击保持不变。

已检查正、背、左、右、前斜、后斜六视角的九个阶段，联系表 `contact-sheet.jpg`。身体动作沿用已有版本；没有发现新增的肩胯塌陷或弓脱手，原素材细小衣物穿插不宣称全部消除。另开 Blender 实例实际打开本轮工程，材质视图连续播放，当前留在 0～49 帧循环；`native-handoff.json` 记录文件哈希、Action 和变化的播放帧，`native-source-0.png` 为原生窗口画面。属于接入审阅稿，作者最终外观确认待完成。

Godot GPU 验证 `godot --path game --script ../tests/battle/goblin_archer_idle_test.gd`：四朝向实际像素变化、循环回到起始帧、行走／射箭／受击后恢复待机、移动与黄色推动虚影保持静止，failures=0。测试初版将虚影落位到棋盘坐标却未同步测试镜头，造成空画面断言；修正测试镜头后通过，未因此改变运行时虚影行为。截图与日志在本目录。Mac 已验证，Windows 未验证；未提交或推送。AI 辅助适配与测试，没有新增原创动作或模型。
