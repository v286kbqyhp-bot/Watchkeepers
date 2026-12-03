# 施法呼吸循环

作者最新要求：伸手后的等待保留原动作的轻微呼吸，不再冻结一帧；做成独立 loop，并允许延长蓄能时间。

- `spell-breathing-loop.blend`：独立循环，当前打开即为伸手施法待机。
- `cast-breathing-preview.blend`：抬手 → 两轮呼吸待机 → 释放 → 收手的时序样片。
- Action `Elf Spell Breathing Loop`：复用 Quaternius UAL1 Standard 的 `Spell_Simple_Idle_Loop` 全段。原速 30 fps，一轮 63 帧／2.1 秒；第 63 帧与第 0 帧重合，播放范围为 0–62，避免重复停留末帧。
- 骨骼和人物整体高度曲线均添加 Cycles modifier。独立工程将结束帧改为 125，可播放两轮／4.2 秒；改为 314，可播放五轮／10.5 秒。也可在 NLA 使用原始 0–63 帧 Action 并设置 Repeat。不要把单帧姿势延长来代替此循环。
- 示例完整动作的 32–157 帧为两轮待机，第 158 帧开始释放。等待长度通过重复循环增加，不改变原动作速度，也未添加自制呼吸曲线。
- 法杖仍独立悬浮；独立循环工程中固定在前方，不绑手。身体检查渲染暂时隐藏法杖和特效。

输出位于 `art-work/2d/characters/elf-silver-armor/breathing-loop/`：`breathing-loop.gif` 为独立循环，`cast-two-loops.gif` 为完整时序；同目录保存 MP4、逐帧 PNG 和 `loop-validation.json`。

重建时使用 Blender 5.3，依次运行本目录的 `build_breathing_loop.py` 与 `render_breathing_loop.py`。前者从 `hold-cast-v4.blend` 复用已有模型、材质和蒙皮，仅重采样原动作、整理循环与延长独立法杖等待时间；后者导出无特效身体检查画面。源文件与新工程保持在同一目录，继续使用仓库相对贴图路径。

检查范围为循环时序：源动作首尾相同，目标骨骼端点差低于 0.00001；头部上下起伏约 0.01 场景单位，确认不是静止帧。两轮实例与独立循环逐帧对应。验收数值、当前工程 SHA-256、渲染取景记录保存在验证 JSON 中。此记录不代表手指和肩部蒙皮已经通过；这些 V4 已知问题仍保留，未正式接入 Godot，也未进行 Windows 验收。

动作来源为 Quaternius，CC0；头、服饰与法杖仍分别遵守 `ATTRIBUTION.md` 中的来源许可，不将组合工程统一标为 CC0。
