# 两页漫画与对白声音

2026-12-05，游戏内资源从作者已经选定的分层稿导出，运行不依赖仓库外路径。

- 御前会议：`art-work/2d/comics/imperial-council-v2/components.json`、`validation.json`、`dialogue.json` 及其图层。保留原来的四格坐标、人物表情和动作。
- 洛萨特宅邸：`art-work/2d/comics/erin-house-v2/独立分格/` 与 `分层与检查.json`。使用宅邸背景与黑袍带队、艾琳骑马的已选版本；五格原坐标保留。
- 导出入口：`art-work/2d/comics/export_prologue.py`。对白从烘焙图层分离成同位置的像素文字；地点、身份、姓名、“出发”继续直接显示原图层。
- 原三种合成音：`art-library/ready/shared/audio/council-dialogue-blips/`；作者确认男爵、国王、希尔分别使用 01、02、03。
- 三种高音：`art-work/shared/audio/comic-bright-voices/render_previews.py`，作者选定艾琳 01，精灵 02，德鲁伊 03；后三种是合成拟声，不是真人朗读。未出场的精灵、德鲁伊仅保留资源与分配。
- 当前音节：`render_syllables.py` 基于上述六种角色音高方向原创生成 84 个短音节；每位 8 个快音、3 个重音、3 个句尾音。旧单音与稀疏试听只作对照，不用于当前播放。

## 制作方法参考

- 重轻：[原创教程｜如何制作动森的语音](https://www.bilibili.com/video/BV1Mf4y1S7Gs/)。核实标题、作者和简介；未取得可完整读取的视频逐字稿。
- 同作者的[动森语音制作说明](https://www.gcores.com/articles/122542)及[《蔚蓝》人声发生器教程说明](https://www.gcores.com/articles/104698)。
- 主要实现依据为原声音设计师 Kevin Regamey 的[公开说明](https://threadreaderapp.com/scrolly/1416483583053602816)：合成音的元音共振峰随时间变化；分为短音节、重音、句尾音；避免连续重复，文字结束后收尾。本文读取的是作者公开说明的归档，不能表述为已经观看完整视频。

仅参考方法，不复制教程、原游戏或作者的声音文件。此处的时长、频率、随机比例为本作试听参数，不声称是 Celeste 的原始数值。角色音高方向保持已选定分配，新的连续说话节奏待作者听感确认。

## 像素字体

游戏对白复用原稿的 Ark Pixel 12px + Fusion Pixel 12px fallback，均关闭系统字体兜底。主字体缺少“陛、既、然”；Fusion 提供这些字形。字体与许可证均保存在 `game/camp/art/fonts/`。`tests/comic_font_test.gd` 检查两页对白及静态说明的 163 个不同字符，并将五层御前会议对白的原生字形像素与原稿逐像素对照。

2026-12-05 阅读字号调整：`reading_bounds` 记录原对白框的内部空间；运行时重新换行、扩大字号，在最终窗口像素尺度直接绘字并对齐像素起点。图像保持原分层和像素风。字体使用灰度抗锯齿保护非原生字号的边缘，12px 原生字形仍与原稿逐像素一致。
