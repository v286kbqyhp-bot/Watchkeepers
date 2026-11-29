# 发光宝石符文试样

2026-11-29，作者初步认可紫水晶和海蓝宝效果。当前材质基础保留，待武器完成后联调。

Godot 编辑器打开 game/runes/glow_study/preview.tscn 后按 F6。终端运行 godot --path game res://runes/glow_study/preview.tscn。根节点 Inspector 参数在运行前可调，运行中可通过 Remote 修改。

| 参数 | 含义及当前值 |
| --- | --- |
| glow_color | 晶体与刻印颜色。紫水晶 RGB (0.63, 0.25, 1.0)，海蓝宝 (0.12, 0.77, 0.95) |
| glyph_energy | 刻印自发光倍率 0.7 |
| edge_energy | 边缘自发光倍率 0.4 |
| stone_energy | 晶体内部亮度倍率 0.25 |
| opacity | 外层不透明度 0.48，越低越能看见背面晶面 |
| glow_strength | 屏幕光晕倍率 0.7 |
| glow_radius | 光晕采样间距 3 个内部像素 |
| glyph_cell | 原图 8×8 单元坐标 (1, 0)，未分配给具体能力 |
| float_amplitude | 上下悬浮振幅 0.045 个模型单位，石体宽度归一为 2 |

来源和许可见 ../../library/records/rune-gem-study.md。Shader 为 Codex 编写。晶体使用半透明外层与原网格背面产生层次，Compatibility 下采用独立屏幕光晕。屏幕光晕属于预览组合的一部分，后续接入武器场景时需一并处理。

2026-11-29 使用 macOS Godot 4.7.2、OpenGL Compatibility 实测，导入和截图进程退出码均为 0，四张图片已检查。已观察 0°、25°的刻印贴附及晶面变化。Windows、正式武器遮挡和最终游戏尺寸待验收。

amethyst-0.png、amethyst-25.png、aquamarine-0.png、aquamarine-25.png 为当前试样。preview-0.png 和 preview-25.png 是先前暗哑石体版本的历史截图。
