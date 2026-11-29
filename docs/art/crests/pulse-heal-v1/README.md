# 震荡纹章：绿色光球施法者（待作者审阅）

2026-11-28，作者选择展示的第③张风女技能图标参考，明确要求绿色光球，并认可绿色版本中间稿。保留中央悬浮施法人物、浅色飘发、法杖与环绕气流，光球为鲜绿与薄荷绿，背景为墨绿色。

- `reference-janna.png`：选定游戏美术参考，来源 https://x.com/Spideraxe30/status/1903178439848280074 。未确认开放复用许可，仅保存作参考追溯。
- `reference-pixel.png`：作者已认可的内置 image_gen 绿色光球中间稿。
- `author_pulse_heal.gd`：Pixelorama 原生环境中整理为 48×48 实色像素、语义分层并修整面部；并非鼠标逐点手绘。
- `crest_pulse_heal_color.pxo`：10 层可编辑原件；`crest_pulse_heal_color.png`：透明合成图；`crest_pulse_heal_review.png`：12 倍最近邻审阅图。
- `check_layers.py`、`layer-review.png`、`validation.json`、`layer-audit.json`：保存后回读和全图层检查。

图层包括圆盘底色、圆盘高光阴影、球面底色与明暗、外围气流底色与明暗、人物与飘发底色及明暗、法杖与光芒底色及明暗。握杖手归人物，杖顶白色亮心归法杖；最底端补齐的八个暗色像素仅归圆盘阴影。

检查全部图层非空、轮廓外杂点、图案与边框交叠、明暗范围、底边归属、PXO 合成与 PNG 一致，并目视检查全图层联系表。Python 仅用于数据校验与联系表排版。

本版实际像素效果仍待作者审阅，未制作专用法线，未替换正式资源、提交或发布。
