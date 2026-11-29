# Runes 3D 发光符石试样

- 素材 ID 为 rune-gem-study，2D 刻印与 3D 石形组合。
- 石形作者为 Paul Wortmann，[原始页面](https://opengameart.org/content/runes-3d)，下载和核对日期 2026-11-29。
- 来源声明采用 CC0 1.0，允许免费商用、修改和再分发。原包要求再分发时保留 credits.txt，已保存于 art-library/sources/3d/runes/runes-3d/runes_3D/credits.txt。
- 原作者列出的来源为 Rubberduck 的 Handpainted Style Rocks、Prime_8 的 Molten Rock Like Thing、AntumDeluge 的 CC0 Rune Icons，原包声明均为 CC0。来源 AI 标记未知。
- 本次采用原模型 rune_6，63 个顶点、122 个三角面。保留形状和比例，居中、等比归一宽度为 2 个预览单位，原 Z-up 经 glTF 导出转换成 Godot Y-up。改用平面法线显示原晶面，并替换原材质。
- 刻印取 Emcee Flesher 的 Tiny Magic Glyphs 无辉光图集，CC0，原文件不改动；当前单元 (1, 0) 仅作材质样例，未分配玩法能力。
- 2026-11-29，作者初步认可紫水晶及海蓝宝材质试样。武器组合、悬浮距离、最终颜色和亮度待共同调试。
- 原包与提取内容在 art-library/sources/3d/runes/runes-3d/。工程和可重跑导出脚本在 art-work/3d/runes/glow-study/，制作软件 Blender 5.3.0。
- 预览在 game/runes/glow_study/preview.tscn，使用 Godot 4.7.2 Compatibility，已真实渲染四张图并检查两个角度。材质使用半透明外层与同一网格背面产生晶体内部层次，属于风格化透光表现。最终武器场景遮挡、性能与 Windows 渲染待验收。
- ready 成品尚未输出。Git 提交、推送及 Windows 拉取尚未执行。
- 第三方原件保留 CC0；新增 Shader 与导出适配由 Codex 编写，已在本记录注明。截图为 Godot 实际渲染。
- 正式游戏接入待后续武器制作。本次用途为独立材质审阅。

| 下载原件 | SHA-256 |
| --- | --- |
| runes_3d.zip | e3373ded8c1d5746ddc9e4f68d65786e255b0217ee0a6898bcfd3286e3a85727 |
| runes_3D/runes.blend | 0a7f6040fed6120a18d3fc97730b5b6569f080ea24f164985cc51be0f63a6761 |
| runes_3D/credits.txt | 44d082422bd08ced88c3c549dc22d85179e5fbd6fd150f19e9f3763fda748ede |

2026-11-29 后续已制作五个独立外观场景。刻印映射、颜色选择和检查见 [全套审阅记录](../../runes/catalog/README.md)。单枚预览和全套场景共享 rune_visual.gd。
