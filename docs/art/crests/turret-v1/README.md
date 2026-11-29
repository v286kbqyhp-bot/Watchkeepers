# 重炮纹章：烟灰呐喊肖像（待作者审阅）

2026-11-28，作者指定所附人物截图作为重炮纹章的视觉参考。保留短发、烟灰污迹、抬眼与张嘴大喊的表情、灰蓝衣领、浅蓝天空和少量左侧残墙，去除字幕与播放器标记。未新增火炮或文字。

- `reference-user.png`：作者提供的截图，素材来源与授权未注明，保留作参考追溯。
- `reference-pixel.png`：内置 image_gen 生成的像素化中间稿。
- `author_turret.gd`：Pixelorama 1.2.4 原生脚本，将中间稿整理为 48×48、有限实色调色板及语义分层；并非鼠标逐点手绘。
- `crest_turret_color.pxo`：8 层可编辑样稿；`crest_turret_color.png`：透明合成图；`crest_turret_review.png`：12 倍最近邻预览。
- `check_layers.py`、`layer-review.png`、`validation.json`、`layer-audit.json`：全部图层回读与检查。

图层分别为圆盘浅蓝底色、圆盘高光阴影、背景残墙底色与明暗、人物衣领底色与明暗、头部表情底色与明暗。底端补齐像素只归圆盘阴影；残墙的偏暖碎块按位置归背景，避免混入头部图层。检查包含轮廓外杂点、边框交叠、明暗归属、底边颜色与归属、PXO/PNG 合成一致，并目视核对全图层联系表。

生成提示词记录于 `imagegen-prompt.txt`。本版外观待作者逐枚审阅，未制作专用法线，未接入正式资源、提交或发布。
