# 游击纹章：绿色帽兜射手与森林（待作者审阅）

2026-11-28，作者选择对话中第 ② 张绿色帽兜弓箭手作为参考，并指定类似的森林背景。人物采用三分之四正面、向右拉弓瞄准，绿色帽兜和披风、木长弓，背景为灰青绿雾气与竖直树干。圆盘结构沿用作者已确认模板，尺寸 48×48。

## 文件与制作

- `reference-forest-ranger.jpg`：作者选择的构图参考，来自 https://bowandknife.weebly.com/blog/the-kalkara ，转载页未提供明确复用许可，保留用于追溯参考，不作为正式游戏贴图。
- `reference-pixel.png`：OpenAI 内置 image_gen 依据参考生成的像素化中间稿。
- `crest_hit_and_run_color.pxo`：Pixelorama 1.2.4 原生可编辑样稿，16 层。
- `crest_hit_and_run_color.png`：透明合成图；`crest_hit_and_run_review.png`：12 倍最近邻审阅图。
- `author_hit_and_run.gd`：在 Pixelorama 原生环境整理像素网格、限制实色调色板、修整箭杆与弓弦、区分主体背景和明暗、保存 PXO 的脚本。未用 Pillow 绘制纹章，也不冒充鼠标逐点手绘。
- `check_layers.py`、`layer-review.png`、`validation.json`、`layer-audit.json`：存盘回读与全部图层检查。

图层包含圆盘底色、圆盘高光阴影、远树与雾、近处树干、树叶、射手人物、木长弓、弓弦、箭。人物的帽兜、衣服、皮革和肤色在人物底色层，人物明暗在对应叠加层；不补画被其他对象遮住的部分。底端八个补齐像素仅归圆盘阴影，所有背景与主体均避开边框。

已回读全部图层并核对无轮廓外杂点、无装饰与圆盘边框交叠、明暗不超出对应主体、PXO 与 PNG 合成一致。目视检查全图层联系表，修正人物脸部、握弓手、弓弦与箭头边界的错层像素。

外观等待作者人工审阅；未制作专用法线，未替换正式游戏资源、提交或发布。
