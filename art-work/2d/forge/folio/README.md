# 锻造手册的 Pixelorama 原稿

用 Pixelorama 1.2.4 打开下列 PXO 可以分别编辑纸张、武器和控件。作者指定了纸页结构、像素风格与武器材质。绘制与导出使用 AI 辅助编写的 Pixelorama 原生脚本。[编辑器实拍](../../../../docs/art/forge/14-pixelorama.png)

| 原稿 | 原生尺寸 | 图层与用途 |
| --- | --- | --- |
| [封皮、散纸与页签](forge-workbook.pxo) | 472 × 300 | 六层。左边三张错位散纸，右边单封皮托一张配方页。顶签与侧签各有常态苔绿、选中土金两个同形单色格。 |
| [武器与功能图标](forge-illustrations.pxo) | 256 × 152 | 六层。四张 64 × 128 武器图解、四枚独立绘制的 16 × 16 武器签、五枚属性与货币图标、两枚符文相关图标，最上层是单像素外轮廓。 |
| [操作控件](forge-controls.pxo) | 384 × 360 | 四层分别保存单像素外沿、材质底色、导航符号和键盘焦点。每格 64 × 24，按原尺寸导出。常态与输入状态共用四个镜像切角，页内导航箭头互为镜像。 |

16 × 16 的移动图标来自战场的棕色短靴。锻造原稿功能图层、PNG 图集和游戏中的移动属性共用这张图。[源图](../../../../game/battle/art/ui/field/movement-boot.png) · [美术来源与许可](../../../../docs/art/battle/field-hud-20261205/README.md)

长弓与锤柄的暗部使用胡桃棕，锤头使用 RGB 三通道相等的灰阶。斜剑沿左下至右上的剑脊镜像，属性栏的攻击力与武器页签共用同一格。五种可装备符石由商店模型正面取帧，沿用原有的 8 × 8 刻印。[商店符石取帧脚本](../bake_rune_icons.gd) · [运行时 UV](../../../../game/forge/forge_book_skin.gd) · [刻印映射](../../../../docs/art/runes/catalog/README.md)

本版原稿的两种货币独立占用 16 × 16 原生格。硬币为带四像素方孔的铜币，粉尘为相接的青绿晶砂。2026-12-04 起钱包和价格栏采用选定的普通圆金币和青蓝晶体。控件切片四边各保留八像素，选框、返回与确认键的单像素直边可延展到奇数或偶数尺寸。[初版实机局部](../../../../docs/art/forge/22-controls.png) · [现用货币来源](../../../../game/art/currency/SOURCE.md)

## 导出与回读

把本目录的 `forge_book_author.gd`、`forge_sheet_author.gd` 与 `forge_sheet_author.tscn` 复制到 Pixelorama 1.2.4 源码工作副本根目录。以下命令从绘制脚本重建并覆盖上述三份原稿和对应 PNG。手工修改过的 PXO 可以直接在 Pixelorama 中保存和导出。上一版摊开双页单独保存在 `forge-folio.pxo`。

```sh
FORGE_BOOK_ROOT="/path/to/16days" godot --path "/path/to/Pixelorama-1.2.4" res://forge_sheet_author.tscn
```

脚本重新打开三份 PXO，逐层校验名称与 RGBA 像素，再对照合成图和 PNG。散纸另导出底纸与面纸两张 PNG，合并后逐像素等于原稿。游戏把可点的两组标签放在两张 PNG 之间。[原稿和导出的 SHA-256](workbook-readback.json) · [控件原稿校验](readback.json) · [实机与像素检查](../../../../docs/art/forge/README.md)
