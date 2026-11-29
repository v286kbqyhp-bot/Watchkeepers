# 疾影纹章：棕色皮靴与尾气（待作者审阅）

2026-11-28，作者选择极速靴参考方向，要求单只倾斜奔跑的鞋、后方尾气；删除羽毛与靴口绒毛，改变参考原有纹样。作者随后认可暖棕皮革、米黄鞋面、深棕鞋底及铜色扣的生成预览，并授权制作本枚纹章。

沿用已确认圆盘轮廓，48×48 像素，背景使用选定图的蓝色速度斜纹。共 8 个可编辑图层：圆盘底色、圆盘高光阴影、背景速度线底色与明暗、尾气底色与明暗、皮靴底色与明暗。底端八个补齐像素只归圆盘阴影；尾气青蓝暗边归尾气，避免按颜色误归背景纹样。

- `reference-swiftness.png`：参考来自 Riot Riftbound Boots of Swiftness 卡图；转载来源 https://animealley.ca/blogs/the-synergy-lab/irelia-blade-dancer-riftbound-deck-guide 。未获得作为游戏资产直接复用的许可，仅保存以追溯参考。
- `reference-pixel.png`：内置 image_gen 按作者修改意见生成的中间稿，作者确认配色后用于制作。
- `author_phantom.gd`：Pixelorama 1.2.4 原生环境整理像素网格、限制实色调色板、按语义分层并保存。不是鼠标逐点手绘。
- `crest_phantom_color.pxo`：可编辑原件；`crest_phantom_color.png`：透明合成图；`crest_phantom_review.png`：12 倍最近邻预览。
- `check_layers.py`、`layer-review.png`、`validation.json`、`layer-audit.json`：存盘回读与全部图层检查。Python 仅作数据校验和联系表排版，不绘制纹章。

检查范围：全部图层非空、轮廓外杂点、背景与主体不覆盖圆盘边框、明暗像素位于对应底色内、最底边暗色归属、PXO 合成与 PNG 一致，以及全部图层联系表目视核对。

本轮只提供可编辑样稿，外观仍待作者审阅；未制作专用法线、替换正式资源、提交或发布。
