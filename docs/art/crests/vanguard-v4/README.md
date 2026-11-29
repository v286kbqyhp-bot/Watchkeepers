# 先锋纹章 v4：正面骑枪冲锋（待作者审阅）

2026-11-27，作者否定 v3 后要求重做。本稿依据作者选定的正面冲锋图：银甲骑士、向左飘的红披风、右侧白马与迎面银白锥形骑枪。保留作者原圆盘的 48×48 轮廓及底边补齐像素。

制作方式：OpenAI 内置 image_gen 从已选图生成像素参考；在 Pixelorama 1.2.4 原生环境中统一像素网格、限制实色调色板、逐部件整理可见像素与明暗、修整眼缝并保存 Project / PixelLayer / PixelCel。不是逐点鼠标手绘，也不是将一张合成图藏在分层文件里。分层保留当前可见部分，未补画被其他部件遮挡的形体。

- `reference-knight-charge.png`：作者已选构图。
- `reference-pixel.png`：本轮生成的像素化中间参考，不是最终 48×48 纹章。
- `crest_vanguard_color.pxo`：可编辑原件，主体底色与明暗、圆盘、背景分别命名。
- `crest_vanguard_color.png`：透明合成稿。
- `crest_vanguard_review.png`：12 倍最近邻审阅图。
- `author_vanguard.gd`：运行于 Pixelorama 源码环境的制作脚本。
- `check_layers.py`、`layer-review.png`、`validation.json`、`layer-audit.json`：全部图层回读、联系表和检查记录。

检查包括：全部图层非空，透明轮廓外无像素，装饰与主体不覆盖圆盘边框，底边暗色专属于圆盘高光阴影层，主体明暗只落在各自底色内，PXO 合成与 PNG 一致。另目视核对全部图层联系表，修正头盔、骑枪、缰绳和护手遮挡边界的错层像素。

本稿等待作者评价具体造型；未制作本枚专用法线，未替换正式资源、提交或发布。
