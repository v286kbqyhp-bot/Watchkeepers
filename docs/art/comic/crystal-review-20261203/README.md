# 《御前会议》水晶外形候选

2026-12-03。作者授权搜索 Fab 现成模型，转换像素风格供选择，也允许 image 生成外形候选。本轮只交外形预览，不修改 PSD、不接入正式漫画或游戏。

## 实际模型渲染

预览：`fab-crystal-pixel-comparison.png`。上排 A 为 W005 单柱紫水晶，下排 B 为 quartz_02 天然石英晶簇，各有三个方位。每张原生 128×128，最近邻放大三倍作联系表。透明底 PNG 为独立原帧；合成灰底和英文标签只用于审阅。

原模型、原贴图和原材质均保留；仅添加相机和中性棚灯。未添加青蓝着色、发光或透射效果。A 的原扫描材质偏灰紫，B 的碎小晶簇在像素尺寸下细节较杂；本轮是低分辨率 3D 渲染，不冒称 Pixelorama 手绘稿。

| ID | 作者与来源 | 原件 SHA-256 |
| --- | --- | --- |
| W005 | Quixel Megascans / [Amethyst Stone](https://www.fab.com/listings/86af11fc-7b49-4d0e-b278-b66bd1b3f0b8) | `9dc8874b30c10d71339ec6233eb08911c22d2eaa86e27611e9af488afc177e0a` |
| quartz_02 | Quixel Megascans / [Quartz Stone Hard 02](https://www.fab.com/listings/1e7f565f-ee01-4afa-a86e-67a909fe1395) | `3e4c5884a6dda012c8a7a908a1f2d7ec73e4a77cb8808769746184b960ba60a6` |

取得记录：`docs/art/weapons/assets.json` 记录两件已在用户 Fab 库中，许可为 Fab Standard License。2026-12-03 商品公开页显示 Free，但 License terms 字段未被公开文本解析器展开；本轮使用本地已取得原件，不声称重新核实了账号购买凭证。官方 [Standard License 摘要](https://www.fab.com/eula)允许商业项目使用、修改与项目内分发，不要求署名，不允许将素材独立转售或免费再分发；不属于 ShareAlike 许可。原包未新增或上传。

工程：`art-work/3d/props/comic-crystal-review-20261203/`，含两个独立 `.blend` 与 `render_candidates.py`。Blender 5.3.0 / Cycles 32 samples。原文件哈希与旧清单一致，六张图成功输出并目视核对；详细文件、方位及尺寸见 `render-manifest.json`。没有改动其他 Blender 实例。

AI 标记：两件原资产 Fab 页标注非 AI 生成；本轮渲染与联系表脚本由 AI 辅助编写。另行生成的青蓝晶体是独立 AI 概念稿，不是这两件模型的渲染，也不是已建立的 3D 模型或 Pixelorama 分层原件。

## 作者已经确定的漫画内容

- 第 4 处展示一块水晶。
- 第 5 处介绍：它可以驱动大型魔法机械，并且可以直接作为货币进行交易。
- 人名：哈克南良男爵。
- 作者看到青蓝晶体 AI 概念图后评价“这个水晶其实挺不错的”。后续沿用该外观方向；不将此评价扩大为漫画成稿验收、游戏替换或发布授权。Fab 两件扫描模型仅保留对照。

## 青蓝水晶概念稿 v1

`crystal-concept-v1.png` 为 imagegen 生成的外观参考，原始文件保留在 Codex generated_images。用户 2026-12-03 已正面认可本图，沿用尖顶、不规则大棱面、青蓝半透明材质与内部微光方向。图中三个视图为 AI 概念表达，未验证为几何一致的三视图；不可当作实际 3D 模型渲染。

尚未制作 Pixelorama 分层稿、未改 PSD、未替换游戏采集器晶体。第 4 处仅展示一块水晶，第 5 处保留作者明确用途文案。后续漫画外观仍需逐稿审阅。

概念图 SHA-256：`285ef5a55a445e039aeab93c70dd242de09d5b80d4259cd8eeb9db3904207ea1`。
