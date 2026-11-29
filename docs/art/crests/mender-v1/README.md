# 抚慰纹章：祈祷修女与蓝绿彩窗（待作者审阅）

2026-11-29，作者选定闭眼低头、双手合十的修女半身像，确认黑修服、米白头巾和蓝绿教堂彩窗的 image_gen 预览，并要求做完后继续下一枚。

- `reference-approved.png`：获准继续制作的内置 image_gen 预览。
- `author_mender.gd`：Pixelorama 1.2.4 原生 GDScript 制作；参考缩至 42×42、内嵌于 48×48 圆盘，使用有限实色调色板，非鼠标逐点手绘。
- `crest_mender_color.pxo`：16 层可编辑原件。
- `crest_mender_color.png`：透明合成图。
- `crest_mender_review.png`：12 倍最近邻预览。
- `check_layers.py`、`validation.json`、`layer-audit.json`、`layer-review.png`：回读校验与全图层联系表。

圆盘底色和边缘独立；石窗框、彩玻璃、窗格铅条、黑修服、米白头巾与袖口、面容、双手分别保存底色和明暗。浅色窗框脚部不混入袖口层；深色横窗格不混入黑修服。底端八像素仅归圆盘阴影。

已检查全部图层非空、轮廓外杂点、边框交叠、明暗范围、底端阴影归属、PXO 合成与 PNG 一致；全图层联系表及实际像素合成经过目视检查。Python 仅作读取校验和联系表排版。

小尺寸五官与手指经过简化，实际像素外观仍待作者审阅。未制作专用法线，未接入正式资源、提交或发布。
