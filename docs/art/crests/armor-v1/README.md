# 重甲纹章：朴素黑银装甲（待作者审阅）

2026-11-28，作者指定动画／游戏装甲方向，选择《英雄联盟》荆棘之甲作为参考，要求更朴素，并认可去除尖刺与复杂装饰后的黑银胸甲中间稿。采用宽肩、厚胸甲、三段腹甲及暗红背景，沿用已确认圆盘结构。

- `reference-thornmail.png`：Riot 官方装备参考，来源 https://www.leagueoflegends.com/pt-br/news/game-updates/notas-da-atualizacao-10-23/ 。游戏美术，未确认开放复用许可；仅作造型参考。
- `reference-pixel.png`：作者认可的内置 image_gen 简化造型稿；保留黑银金属与暗红背景，去除尖刺、花纹和金色装饰。
- `author_armor.gd`：Pixelorama 原生脚本整理成 48×48 的有限实色像素，按部件分层并保存；并非鼠标逐点手绘。
- `crest_armor_color.pxo`：13 层可编辑原件；`crest_armor_color.png`：透明合成图；`crest_armor_review.png`：12 倍最近邻预览。
- `check_layers.py`、`layer-review.png`、`validation.json`、`layer-audit.json`：存盘回读与全图层检查记录。

图层为圆盘底色、高光阴影、暗红背景纹样，内衬与腰侧、三段腹甲、胸甲、双肩甲和领口各自的底色及明暗。背景纹样只有一种实色，不保留空明暗层。底端八个补齐像素仅归圆盘阴影；肩甲深色轮廓归肩甲。

验证包括全部图层非空、轮廓外杂点、图案与圆盘边框交叠、明暗与对应底色的范围关系、底端暗边归属、PXO 合成与 PNG 一致，及全图层联系表目视检查。Python 只用于校验和联系表展示。

本版是可编辑样稿，等待作者审阅圆盘内的实际像素效果。未制作专用法线，未接入正式游戏资源、提交或发布。
